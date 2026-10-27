from fastapi import APIRouter, Depends, HTTPException, Query, status
from typing import Dict, Any, List, Optional
from uuid import UUID
from app.database import fetch_one, fetch_all, execute
from app.auth import get_current_user
from app.schemas.profile import ProfileUpdate, ProfileResponse
from app.schemas.provider import ProviderResponse

router = APIRouter(prefix="/profiles", tags=["Profiles & Providers"])


@router.get("/me", response_model=ProfileResponse)
async def get_my_profile(current_user: Dict[str, Any] = Depends(get_current_user)):
    """
    Retrieves the customer profile for the currently logged in user.
    """
    user_id = current_user["id"]
    profile = await fetch_one(
        """
        SELECT id, user_id, street_no, city, hometown, full_address, bio, avatar_url,
               city AS service_area, created_at, updated_at
        FROM user_profiles
        WHERE user_id = $1
        """,
        user_id,
    )
    if not profile:
        # Create default profile if none exists
        profile = await fetch_one(
            """
            INSERT INTO user_profiles (user_id, city, bio)
            VALUES ($1, 'Colombo', '')
            RETURNING id, user_id, street_no, city, hometown, full_address, bio, avatar_url,
                      city AS service_area, created_at, updated_at
            """,
            user_id,
        )

    return ProfileResponse(
        id=str(profile["id"]),
        user_id=str(profile["user_id"]),
        service_area=profile.get("service_area") or profile.get("city") or "Colombo",
        bio=profile.get("bio") or "",
        street_no=profile.get("street_no"),
        city=profile.get("city") or "Colombo",
        hometown=profile.get("hometown"),
        full_address=profile.get("full_address"),
        avatar_url=profile.get("avatar_url"),
        created_at=profile.get("created_at"),
        updated_at=profile.get("updated_at"),
    )


@router.put("/me", response_model=ProfileResponse)
async def update_my_profile(
    payload: ProfileUpdate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Updates the customer profile details (location, address, bio, avatar).
    """
    user_id = current_user["id"]
    target_city = payload.city or payload.service_area or "Colombo"
    target_bio = payload.bio or payload.full_address or ""

    profile = await fetch_one(
        """
        INSERT INTO user_profiles (
            user_id, street_no, city, hometown, full_address, bio, avatar_url, updated_at
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, CURRENT_TIMESTAMP)
        ON CONFLICT (user_id) DO UPDATE SET
            street_no = COALESCE($2, user_profiles.street_no),
            city = COALESCE($3, user_profiles.city),
            hometown = COALESCE($4, user_profiles.hometown),
            full_address = COALESCE($5, user_profiles.full_address),
            bio = COALESCE($6, user_profiles.bio),
            avatar_url = COALESCE($7, user_profiles.avatar_url),
            updated_at = CURRENT_TIMESTAMP
        RETURNING id, user_id, street_no, city, hometown, full_address, bio, avatar_url,
                  city AS service_area, created_at, updated_at
        """,
        user_id,
        payload.street_no,
        target_city,
        payload.hometown,
        payload.full_address,
        target_bio,
        payload.avatar_url,
    )

    return ProfileResponse(
        id=str(profile["id"]),
        user_id=str(profile["user_id"]),
        service_area=profile.get("service_area") or profile.get("city") or "Colombo",
        bio=profile.get("bio") or "",
        street_no=profile.get("street_no"),
        city=profile.get("city") or "Colombo",
        hometown=profile.get("hometown"),
        full_address=profile.get("full_address"),
        avatar_url=profile.get("avatar_url"),
        created_at=profile.get("created_at"),
        updated_at=profile.get("updated_at"),
    )


@router.get("/providers", response_model=List[ProviderResponse])
async def list_providers(
    search: Optional[str] = Query(None, description="Search by name, role, or skill"),
    category: Optional[str] = Query(None, description="Filter by service category"),
    city: Optional[str] = Query(None, description="Filter by location/city"),
):
    """
    Lists verified service providers with full search, category, and city filter support.
    Matches the schema expected by `peoples_page.dart` and `quick_booking_page.dart`.
    """
    conditions = ["is_available = TRUE"]
    params: List[Any] = []
    idx = 1

    if search and search.strip():
        term = f"%{search.strip().lower()}%"
        conditions.append(
            f"(LOWER(first_name || ' ' || last_name) LIKE ${idx} OR LOWER(headline) LIKE ${idx} OR LOWER(category) LIKE ${idx} OR LOWER(city) LIKE ${idx})"
        )
        params.append(term)
        idx += 1

    if category and category.strip() and category.strip().lower() != "all":
        conditions.append(f"LOWER(category) = LOWER(${idx})")
        params.append(category.strip())
        idx += 1

    if city and city.strip() and city.strip().lower() != "all":
        conditions.append(f"LOWER(city) = LOWER(${idx})")
        params.append(city.strip())
        idx += 1

    where_clause = " AND ".join(conditions)
    query = f"""
        SELECT id, first_name, last_name, headline, category, city,
               rating, review_count, years_of_experience, hourly_rate, bio, tags, is_available
        FROM provider_profiles
        WHERE {where_clause}
        ORDER BY rating DESC, review_count DESC
    """
    rows = await fetch_all(query, *params)

    results: List[ProviderResponse] = []
    for r in rows:
        results.append(
            ProviderResponse(
                profile_id=str(r["id"]),
                first_name=r["first_name"],
                last_name=r["last_name"],
                headline=r["headline"],
                category=r["category"],
                city=r.get("city") or "Colombo",
                rating=float(r.get("rating") or 5.0),
                review_count=int(r.get("review_count") or 0),
                years_of_experience=int(r.get("years_of_experience") or 3),
                hourly_rate=float(r.get("hourly_rate") or 3500.0),
                bio=r.get("bio"),
                is_available=r.get("is_available", True),
                tags=list(r.get("tags") or ["Verified", "Top Rated"]),
            )
        )
    return results


from app.schemas.profile import ProfileUpdate, ProfileResponse, ReviewCreate, ReviewResponse


@router.get("/providers/{provider_id}", response_model=ProviderResponse)
async def get_provider(provider_id: str):
    """
    Retrieves a single service provider by ID.
    """
    row = await fetch_one(
        """
        SELECT id, first_name, last_name, headline, category, city,
               rating, review_count, years_of_experience, hourly_rate, bio, tags, is_available
        FROM provider_profiles
        WHERE id = $1
        """,
        provider_id,
    )
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Service provider not found")

    return ProviderResponse(
        profile_id=str(row["id"]),
        first_name=row["first_name"],
        last_name=row["last_name"],
        headline=row["headline"],
        category=row["category"],
        city=row.get("city") or "Colombo",
        rating=float(row.get("rating") or 5.0),
        review_count=int(row.get("review_count") or 0),
        years_of_experience=int(row.get("years_of_experience") or 3),
        hourly_rate=float(row.get("hourly_rate") or 3500.0),
        bio=row.get("bio"),
        is_available=row.get("is_available", True),
        tags=list(row.get("tags") or ["Verified", "Top Rated"]),
    )


@router.post("/providers/{provider_id}/reviews", response_model=ReviewResponse, status_code=status.HTTP_201_CREATED)
async def submit_provider_review(
    provider_id: str,
    payload: ReviewCreate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Customer submits a rating (1.0 - 5.0) and feedback review for a service provider.
    Automatically recalculates the caregiver's average rating and review count.
    """
    # Verify provider exists
    prov = await fetch_one("SELECT id FROM provider_profiles WHERE id = $1", provider_id)
    if not prov:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Service provider not found.")

    cust_name = f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip()
    if not cust_name:
        cust_name = current_user.get("email", "").split("@")[0].capitalize()

    # Insert review
    rev = await fetch_one(
        """
        INSERT INTO provider_reviews (provider_profile_id, customer_id, customer_name, rating, comment)
        VALUES ($1, $2, $3, $4, $5)
        RETURNING id, provider_profile_id, customer_id, customer_name, rating, comment, created_at
        """,
        prov["id"],
        current_user["id"],
        cust_name,
        payload.rating,
        payload.comment,
    )

    # Recalculate average rating
    stats = await fetch_one(
        """
        SELECT AVG(rating)::numeric(3,2) as avg_rating, COUNT(*) as cnt
        FROM provider_reviews
        WHERE provider_profile_id = $1
        """,
        prov["id"],
    )
    if stats:
        await execute(
            """
            UPDATE provider_profiles
            SET rating = $1, review_count = $2
            WHERE id = $3
            """,
            float(stats["avg_rating"] or payload.rating),
            int(stats["cnt"] or 1),
            prov["id"],
        )

    return ReviewResponse(
        id=str(rev["id"]),
        provider_profile_id=str(rev["provider_profile_id"]),
        customer_id=str(rev["customer_id"]),
        customer_name=rev["customer_name"],
        rating=float(rev["rating"]),
        comment=rev.get("comment"),
        created_at=rev.get("created_at"),
    )


@router.get("/providers/{provider_id}/reviews", response_model=List[ReviewResponse])
async def list_provider_reviews(provider_id: str):
    """
    Lists all customer reviews and ratings for a specific caregiver/service provider.
    """
    rows = await fetch_all(
        """
        SELECT id, provider_profile_id, customer_id, customer_name, rating, comment, created_at
        FROM provider_reviews
        WHERE provider_profile_id = $1
        ORDER BY created_at DESC
        """,
        provider_id,
    )
    return [
        ReviewResponse(
            id=str(r["id"]),
            provider_profile_id=str(r["provider_profile_id"]),
            customer_id=str(r["customer_id"]),
            customer_name=r["customer_name"],
            rating=float(r["rating"]),
            comment=r.get("comment"),
            created_at=r.get("created_at"),
        )
        for r in rows
    ]

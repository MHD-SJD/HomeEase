import base64
import time
from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from typing import Dict, Any, List, Optional
from uuid import UUID
from app.database import fetch_one, fetch_all, execute
from app.auth import get_current_user, get_current_onboarding_user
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

    user_row = await fetch_one("SELECT avatar_url FROM users WHERE id = $1", user_id)
    avatar = profile.get("avatar_url") or (user_row.get("avatar_url") if user_row else None)

    raw_bio = (profile.get("bio") or "").strip()
    is_default_bio = raw_bio.lower() == "customer looking for trusted home services."
    resolved_full_address = (profile.get("full_address") or "").strip() or ("" if is_default_bio else raw_bio) or None
    resolved_city = (profile.get("city") or "").strip() or (profile.get("hometown") or "").strip() or ""

    return ProfileResponse(
        id=str(profile["id"]),
        user_id=str(profile["user_id"]),
        service_area=resolved_city or (resolved_full_address or ""),
        bio=raw_bio,
        street_no=profile.get("street_no"),
        city=resolved_city,
        hometown=profile.get("hometown"),
        full_address=resolved_full_address,
        avatar_url=avatar,
        created_at=profile.get("created_at"),
        updated_at=profile.get("updated_at"),
    )


@router.post("/me/avatar")
async def upload_my_avatar(
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_onboarding_user),
):
    """
    Uploads and stores the authenticated user's profile picture in PostgreSQL `profile_avatars`,
    and updates `avatar_url` on `users`, `user_profiles`, and `provider_profiles`.
    """
    raw_b64 = (payload.get("image_base64") or payload.get("imageBase64") or "").strip()
    if not raw_b64:
        raise HTTPException(status_code=400, detail="No image data provided.")

    if "," in raw_b64 and raw_b64.startswith("data:"):
        header, raw_b64 = raw_b64.split(",", 1)
        mime_type = header.split(";")[0].replace("data:", "").strip() or "image/jpeg"
    else:
        mime_type = (payload.get("mime_type") or payload.get("mimeType") or "image/jpeg").strip()

    if mime_type not in ("image/jpeg", "image/jpg", "image/png", "image/webp"):
        mime_type = "image/jpeg"

    try:
        image_bytes = base64.b64decode(raw_b64, validate=True)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid base64 image data.")

    if len(image_bytes) == 0:
        raise HTTPException(status_code=400, detail="Empty image file.")
    if len(image_bytes) > 5 * 1024 * 1024:
        raise HTTPException(status_code=413, detail="Profile image must be under 5 MB.")

    user_id = current_user["id"]
    await execute(
        """
        INSERT INTO profile_avatars (user_id, mime_type, image_data, updated_at)
        VALUES ($1, $2, $3, CURRENT_TIMESTAMP)
        ON CONFLICT (user_id) DO UPDATE SET
            mime_type = EXCLUDED.mime_type,
            image_data = EXCLUDED.image_data,
            updated_at = CURRENT_TIMESTAMP
        """,
        user_id,
        mime_type,
        image_bytes,
    )

    avatar_url = f"/api/v1/profiles/avatar/{user_id}?v={int(time.time())}"
    await execute("UPDATE users SET avatar_url = $1 WHERE id = $2", avatar_url, user_id)
    await execute(
        """
        INSERT INTO user_profiles (user_id, city, avatar_url, updated_at)
        VALUES ($1, 'Colombo', $2, CURRENT_TIMESTAMP)
        ON CONFLICT (user_id) DO UPDATE SET
            avatar_url = EXCLUDED.avatar_url,
            updated_at = CURRENT_TIMESTAMP
        """,
        user_id,
        avatar_url,
    )
    await execute(
        "UPDATE provider_profiles SET avatar_url = $1, updated_at = CURRENT_TIMESTAMP WHERE user_id = $2",
        avatar_url,
        user_id,
    )

    return {
        "success": True,
        "avatar_url": avatar_url,
        "avatarUrl": avatar_url,
    }


@router.get("/avatar/{user_id}")
async def get_user_avatar(user_id: str):
    """Streams the stored profile picture bytes directly from PostgreSQL."""
    row = await fetch_one(
        "SELECT mime_type, image_data FROM profile_avatars WHERE user_id::text = $1",
        user_id,
    )
    if not row or not row.get("image_data"):
        raise HTTPException(status_code=404, detail="Avatar not found.")
    return Response(
        content=bytes(row["image_data"]),
        media_type=row["mime_type"] or "image/jpeg",
        headers={"Cache-Control": "public, max-age=300"},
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
    target_city = (payload.city or payload.service_area or payload.hometown or "").strip() or None
    target_bio = (payload.bio or payload.full_address or "").strip() or None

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

    user_row = await fetch_one("SELECT avatar_url FROM users WHERE id = $1", user_id)
    avatar = profile.get("avatar_url") or (user_row.get("avatar_url") if user_row else None)

    raw_bio = (profile.get("bio") or "").strip()
    is_default_bio = raw_bio.lower() == "customer looking for trusted home services."
    resolved_full_address = (profile.get("full_address") or "").strip() or ("" if is_default_bio else raw_bio) or None
    resolved_city = (profile.get("city") or "").strip() or (profile.get("hometown") or "").strip() or ""

    return ProfileResponse(
        id=str(profile["id"]),
        user_id=str(profile["user_id"]),
        service_area=resolved_city or (resolved_full_address or ""),
        bio=raw_bio,
        street_no=profile.get("street_no"),
        city=resolved_city,
        hometown=profile.get("hometown"),
        full_address=resolved_full_address,
        avatar_url=avatar,
        created_at=profile.get("created_at"),
        updated_at=profile.get("updated_at"),
    )


@router.post("/me/avatar")
async def upload_my_avatar(
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_onboarding_user),
):
    """
    Uploads and stores the authenticated user's profile picture in PostgreSQL `profile_avatars`,
    and updates `avatar_url` on `users`, `user_profiles`, and `provider_profiles`.
    """
    raw_b64 = (payload.get("image_base64") or payload.get("imageBase64") or "").strip()
    if not raw_b64:
        raise HTTPException(status_code=400, detail="No image data provided.")

    if "," in raw_b64 and raw_b64.startswith("data:"):
        header, raw_b64 = raw_b64.split(",", 1)
        mime_type = header.split(";")[0].replace("data:", "").strip() or "image/jpeg"
    else:
        mime_type = (payload.get("mime_type") or payload.get("mimeType") or "image/jpeg").strip()

    if mime_type not in ("image/jpeg", "image/jpg", "image/png", "image/webp"):
        mime_type = "image/jpeg"

    try:
        image_bytes = base64.b64decode(raw_b64, validate=True)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid base64 image data.")

    if len(image_bytes) == 0:
        raise HTTPException(status_code=400, detail="Empty image file.")
    if len(image_bytes) > 5 * 1024 * 1024:
        raise HTTPException(status_code=413, detail="Profile image must be under 5 MB.")

    user_id = current_user["id"]
    await execute(
        """
        INSERT INTO profile_avatars (user_id, mime_type, image_data, updated_at)
        VALUES ($1, $2, $3, CURRENT_TIMESTAMP)
        ON CONFLICT (user_id) DO UPDATE SET
            mime_type = EXCLUDED.mime_type,
            image_data = EXCLUDED.image_data,
            updated_at = CURRENT_TIMESTAMP
        """,
        user_id,
        mime_type,
        image_bytes,
    )

    avatar_url = f"/api/v1/profiles/avatar/{user_id}?v={int(time.time())}"
    await execute("UPDATE users SET avatar_url = $1 WHERE id = $2", avatar_url, user_id)
    await execute(
        """
        INSERT INTO user_profiles (user_id, city, avatar_url, updated_at)
        VALUES ($1, 'Colombo', $2, CURRENT_TIMESTAMP)
        ON CONFLICT (user_id) DO UPDATE SET
            avatar_url = EXCLUDED.avatar_url,
            updated_at = CURRENT_TIMESTAMP
        """,
        user_id,
        avatar_url,
    )
    await execute(
        "UPDATE provider_profiles SET avatar_url = $1, updated_at = CURRENT_TIMESTAMP WHERE user_id = $2",
        avatar_url,
        user_id,
    )

    return {
        "success": True,
        "avatar_url": avatar_url,
        "avatarUrl": avatar_url,
    }


@router.get("/avatar/{user_id}")
async def get_user_avatar(user_id: str):
    """Streams the stored profile picture bytes directly from PostgreSQL."""
    row = await fetch_one(
        "SELECT mime_type, image_data FROM profile_avatars WHERE user_id::text = $1",
        user_id,
    )
    if not row or not row.get("image_data"):
        raise HTTPException(status_code=404, detail="Avatar not found.")
    return Response(
        content=bytes(row["image_data"]),
        media_type=row["mime_type"] or "image/jpeg",
        headers={"Cache-Control": "public, max-age=300"},
    )


def _extract_provider_extra(row: Dict[str, Any]) -> Dict[str, Any]:
    """Extract real qualifications, specializations, bio, and KYC skills from provider_profiles + kyc_details JSONB."""
    import json as _json
    kyc = row.get("kyc_details") or {}
    if isinstance(kyc, str):
        try:
            kyc = _json.loads(kyc)
        except Exception:
            kyc = {}
    if not isinstance(kyc, dict):
        kyc = {}
    skills_block = kyc.get("skills") if isinstance(kyc.get("skills"), dict) else {}
    personal_block = kyc.get("personal") if isinstance(kyc.get("personal"), dict) else {}

    qualifications = (row.get("qualifications") or "").strip() or str(skills_block.get("qualifications") or "").strip()
    specializations = (row.get("specializations") or "").strip() or str(skills_block.get("specializations") or "").strip()
    bio = (row.get("bio") or "").strip() or str(skills_block.get("serviceDescription") or personal_block.get("bio") or "").strip()
    raw_skills = skills_block.get("selectedCategories")
    kyc_skills = [str(s).strip() for s in raw_skills if str(s).strip()] if isinstance(raw_skills, list) else []

    ver_status = (row.get("verification_status") or "").strip()
    is_verified = ver_status.lower() == "verified"
    raw_tags = [str(t).strip() for t in (row.get("tags") or []) if str(t).strip()]
    tags = [t for t in raw_tags if t.lower() != "verified"]
    if is_verified:
        tags.insert(0, "Verified")

    return {
        "qualifications": qualifications or None,
        "specializations": specializations or None,
        "bio": bio or None,
        "kyc_skills": kyc_skills or None,
        "verification_status": ver_status or None,
        "district": (row.get("district") or "").strip() or None,
        "avatar_url": row.get("avatar_url"),
        "tags": tags,
    }


@router.get("/providers", response_model=List[ProviderResponse])
async def list_providers(
    search: Optional[str] = Query(None, description="Search by name, role, or skill"),
    category: Optional[str] = Query(None, description="Filter by service category"),
    city: Optional[str] = Query(None, description="Filter by location/city"),
    date: Optional[str] = Query(None, description="Check availability for scheduled date (YYYY-MM-DD)"),
    only_free: Optional[bool] = Query(False, description="Filter only service providers who are free on the selected date"),
):
    """
    Lists verified service providers with full search, category, and city filter support.
    Dynamically computes Free vs Busy status based on existing bookings for the specified date.
    """
    conditions = ["is_available = TRUE", "(verification_status IS NULL OR verification_status != 'Suspended')"]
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
        SELECT id, first_name, last_name, headline, category, city, district,
               COALESCE((SELECT ROUND(AVG(pr.rating)::numeric, 2) FROM provider_reviews pr WHERE pr.provider_profile_id = provider_profiles.id), 0.0) AS live_rating,
               (SELECT COUNT(*) FROM provider_reviews pr WHERE pr.provider_profile_id = provider_profiles.id) AS live_review_count,
               years_of_experience, hourly_rate, bio,
               qualifications, specializations, verification_status, avatar_url,
               kyc_details, tags, is_available
        FROM provider_profiles
        WHERE {where_clause}
        ORDER BY live_rating DESC, live_review_count DESC
    """
    rows = await fetch_all(query, *params)

    check_date = date.strip() if date and date.strip() else None

    results: List[ProviderResponse] = []
    for r in rows:
        prov_id = str(r["id"])
        full_name = f"{r['first_name']} {r['last_name']}".strip()
        is_busy = False
        busy_reason = None
        avail_status = "Free"

        if check_date:
            from datetime import datetime as dt_parser
            try:
                parsed_d = dt_parser.strptime(check_date, "%Y-%m-%d").date()
            except Exception:
                parsed_d = None

            if parsed_d:
                busy_row = await fetch_one(
                    """
                    SELECT id, service_title, status, scheduled_time
                    FROM bookings
                    WHERE (provider_profile_id::text = $1 OR caregiver_name = $2)
                      AND scheduled_date = $3
                      AND status IN ('Requested', 'Provider Quoted', 'Confirmed', 'In Progress')
                    LIMIT 1
                    """,
                    prov_id,
                    full_name,
                    parsed_d,
                )
            else:
                busy_row = None
            if busy_row:
                is_busy = True
                avail_status = "Busy"
                busy_reason = f"Booked on {check_date} ({busy_row['status']})"
        else:
            busy_row = await fetch_one(
                """
                SELECT id, service_title, status
                FROM bookings
                WHERE (provider_profile_id = $1 OR caregiver_name = $2)
                  AND (
                      (scheduled_date = CURRENT_DATE AND status IN ('Confirmed', 'In Progress'))
                      OR status = 'In Progress'
                  )
                LIMIT 1
                """,
                prov_id,
                full_name,
            )
            if busy_row:
                is_busy = True
                avail_status = "Busy"
                busy_reason = f"Active Job ({busy_row['status']})"

        # If only_free filter is requested, exclude busy providers for this date
        if only_free and is_busy:
            continue

        extra = _extract_provider_extra(r)
        results.append(
            ProviderResponse(
                profile_id=prov_id,
                first_name=r["first_name"],
                last_name=r["last_name"],
                headline=r["headline"],
                category=r["category"],
                city=r.get("city") or "",
                district=extra["district"],
                rating=float(r.get("live_rating") if r.get("live_rating") is not None else 0.0),
                review_count=int(r.get("live_review_count") or 0),
                years_of_experience=int(r.get("years_of_experience") if r.get("years_of_experience") is not None else 0),
                hourly_rate=float(r.get("hourly_rate") or 0.0),
                bio=extra["bio"],
                qualifications=extra["qualifications"],
                specializations=extra["specializations"],
                verification_status=extra["verification_status"],
                avatar_url=extra["avatar_url"],
                kyc_skills=extra["kyc_skills"],
                is_available=(not is_busy) if check_date else r.get("is_available", True),
                tags=extra["tags"],
                is_busy=is_busy,
                busy_reason=busy_reason,
                availability_status=avail_status,
            )
        )
    return results


from app.schemas.profile import ProfileUpdate, ProfileResponse, ReviewCreate, ReviewResponse


@router.get("/providers/{provider_id}", response_model=ProviderResponse)
async def get_provider(
    provider_id: str,
    date: Optional[str] = Query(None, description="Check availability for scheduled date (YYYY-MM-DD)"),
):
    """
    Retrieves a single service provider by ID, including dynamic date availability.
    """
    row = await fetch_one(
        """
        SELECT id, first_name, last_name, headline, category, city, district,
               COALESCE((SELECT ROUND(AVG(pr.rating)::numeric, 2) FROM provider_reviews pr WHERE pr.provider_profile_id = provider_profiles.id), 0.0) AS live_rating,
               (SELECT COUNT(*) FROM provider_reviews pr WHERE pr.provider_profile_id = provider_profiles.id) AS live_review_count,
               years_of_experience, hourly_rate, bio,
               qualifications, specializations, verification_status, avatar_url,
               kyc_details, tags, is_available
        FROM provider_profiles
        WHERE id = $1
        """,
        provider_id,
    )
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Service provider not found")

    prov_id = str(row["id"])
    full_name = f"{row['first_name']} {row['last_name']}".strip()
    check_date = date.strip() if date and date.strip() else None
    is_busy = False
    busy_reason = None
    avail_status = "Free"

    if check_date:
        from datetime import datetime as dt_parser
        try:
            parsed_d = dt_parser.strptime(check_date, "%Y-%m-%d").date()
        except Exception:
            parsed_d = None

        if parsed_d:
            busy_row = await fetch_one(
                """
                SELECT id, service_title, status, scheduled_time
                FROM bookings
                WHERE (provider_profile_id::text = $1 OR caregiver_name = $2)
                  AND scheduled_date = $3
                  AND status IN ('Requested', 'Provider Quoted', 'Confirmed', 'In Progress')
                LIMIT 1
                """,
                prov_id,
                full_name,
                parsed_d,
            )
        else:
            busy_row = None
        if busy_row:
            is_busy = True
            avail_status = "Busy"
            busy_reason = f"Booked on {check_date} ({busy_row['status']})"
    else:
        busy_row = await fetch_one(
            """
            SELECT id, service_title, status
            FROM bookings
            WHERE (provider_profile_id = $1 OR caregiver_name = $2)
              AND (
                  (scheduled_date = CURRENT_DATE AND status IN ('Confirmed', 'In Progress'))
                  OR status = 'In Progress'
              )
            LIMIT 1
            """,
            prov_id,
            full_name,
        )
        if busy_row:
            is_busy = True
            avail_status = "Busy"
            busy_reason = f"Active Job ({busy_row['status']})"

    extra = _extract_provider_extra(row)
    return ProviderResponse(
        profile_id=prov_id,
        first_name=row["first_name"],
        last_name=row["last_name"],
        headline=row["headline"],
        category=row["category"],
        city=row.get("city") or "",
        district=extra["district"],
        rating=float(row.get("live_rating") if row.get("live_rating") is not None else 0.0),
        review_count=int(row.get("live_review_count") or 0),
        years_of_experience=int(row.get("years_of_experience") if row.get("years_of_experience") is not None else 0),
        hourly_rate=float(row.get("hourly_rate") or 0.0),
        bio=extra["bio"],
        qualifications=extra["qualifications"],
        specializations=extra["specializations"],
        verification_status=extra["verification_status"],
        avatar_url=extra["avatar_url"],
        kyc_skills=extra["kyc_skills"],
        is_available=(not is_busy) if check_date else row.get("is_available", True),
        tags=extra["tags"],
        is_busy=is_busy,
        busy_reason=busy_reason,
        availability_status=avail_status,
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
        (payload.comment or "").strip(),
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


@router.get("/reviews/activities")
async def list_review_activities(
    limit: int = Query(50, ge=1, le=200),
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Returns completed service activities where the authenticated customer submitted
    a rating and feedback, along with the job performed and essential provider details.
    """
    rows = await fetch_all(
        """
        SELECT
            pr.id, pr.provider_profile_id, pr.customer_name, pr.rating, pr.comment,
            pr.created_at, pr.booking_id,
            pp.first_name AS prov_first, pp.last_name AS prov_last,
            pp.category AS prov_category, pp.headline AS prov_headline,
            pp.city AS prov_city, pp.rating AS prov_avg_rating,
            pp.review_count AS prov_review_count,
            pp.avatar_url AS pp_avatar_url, u.avatar_url AS u_avatar_url,
            b.service_title, b.category_name, b.scheduled_date
        FROM provider_reviews pr
        JOIN provider_profiles pp ON pp.id = pr.provider_profile_id
        LEFT JOIN users u ON u.id = pp.user_id
        LEFT JOIN bookings b ON b.id = pr.booking_id
        WHERE pr.customer_id = $1
        ORDER BY pr.created_at DESC
        LIMIT $2
        """,
        current_user["id"],
        limit,
    )
    return [
        {
            "id": str(r["id"]),
            "providerProfileId": str(r["provider_profile_id"]),
            "providerName": f"{r['prov_first']} {r['prov_last']}".strip(),
            "providerCategory": r["prov_category"] or "General Service",
            "providerCity": r["prov_city"] or "Colombo",
            "providerAvgRating": float(r["prov_avg_rating"] or 5.0),
            "providerReviewCount": int(r["prov_review_count"] or 0),
            "providerAvatar": r.get("pp_avatar_url") or r.get("u_avatar_url") or "",
            "jobTitle": r.get("service_title") or r.get("prov_headline") or r.get("prov_category") or "Home Service",
            "jobCategory": r.get("category_name") or r.get("prov_category") or "General",
            "jobDate": r["scheduled_date"].strftime("%Y-%m-%d") if r.get("scheduled_date") else (
                r["created_at"].strftime("%Y-%m-%d") if r.get("created_at") else ""
            ),
            "customerName": r["customer_name"] or "Customer",
            "rating": float(r["rating"]),
            "comment": r.get("comment") or "",
            "reviewedAt": r["created_at"].strftime("%Y-%m-%d %I:%M %p") if r.get("created_at") else "",
        }
        for r in rows
    ]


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


@router.get("/me/emergency-contacts")
async def get_my_emergency_contacts(current_user: Dict[str, Any] = Depends(get_current_user)):
    """Retrieves the customer's emergency contacts stored as JSONB in PostgreSQL."""
    import json
    row = await fetch_one(
        "SELECT emergency_contacts FROM user_profiles WHERE user_id = $1",
        current_user["id"],
    )
    if not row or not row.get("emergency_contacts"):
        return []
    raw = row["emergency_contacts"]
    if isinstance(raw, str):
        try:
            return json.loads(raw)
        except Exception:
            return []
    if isinstance(raw, list):
        return raw
    return []


@router.put("/me/emergency-contacts")
async def update_my_emergency_contacts(
    contacts: List[Dict[str, Any]],
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Persists the customer's emergency contacts list to PostgreSQL."""
    import json
    contacts_json = json.dumps(contacts)
    await execute(
        """
        INSERT INTO user_profiles (user_id, city, emergency_contacts, updated_at)
        VALUES ($1, 'Colombo', $2::jsonb, CURRENT_TIMESTAMP)
        ON CONFLICT (user_id) DO UPDATE SET
            emergency_contacts = $2::jsonb,
            updated_at = CURRENT_TIMESTAMP
        """,
        current_user["id"],
        contacts_json,
    )
    return contacts


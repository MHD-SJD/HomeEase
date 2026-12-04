with open("backend/app/routers/profiles.py", "r", encoding="utf-8") as f:
    content = f.read()

old_chunk = """@router.get("/providers", response_model=List[ProviderResponse])
async def list_providers(
    search: Optional[str] = Query(None, description="Search by name, role, or skill"),
    category: Optional[str] = Query(None, description="Filter by service category"),
    city: Optional[str] = Query(None, description="Filter by location/city"),
):
    \"\"\"
    Lists verified service providers with full search, category, and city filter support.
    Matches the schema expected by `peoples_page.dart` and `quick_booking_page.dart`.
    \"\"\"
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
    query = f\"\"\"
        SELECT id, first_name, last_name, headline, category, city,
               rating, review_count, years_of_experience, hourly_rate, bio, tags, is_available
        FROM provider_profiles
        WHERE {where_clause}
        ORDER BY rating DESC, review_count DESC
    \"\"\"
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
    \"\"\"
    Retrieves a single service provider by ID.
    \"\"\"
    row = await fetch_one(
        \"\"\"
        SELECT id, first_name, last_name, headline, category, city,
               rating, review_count, years_of_experience, hourly_rate, bio, tags, is_available
        FROM provider_profiles
        WHERE id = $1
        \"\"\",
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
    )"""

new_chunk = """@router.get("/providers", response_model=List[ProviderResponse])
async def list_providers(
    search: Optional[str] = Query(None, description="Search by name, role, or skill"),
    category: Optional[str] = Query(None, description="Filter by service category"),
    city: Optional[str] = Query(None, description="Filter by location/city"),
    date: Optional[str] = Query(None, description="Check availability for scheduled date (YYYY-MM-DD)"),
):
    \"\"\"
    Lists verified service providers with full search, category, and city filter support.
    Dynamically computes Free vs Busy status based on existing bookings for the specified date.
    \"\"\"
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
    query = f\"\"\"
        SELECT id, first_name, last_name, headline, category, city,
               rating, review_count, years_of_experience, hourly_rate, bio, tags, is_available
        FROM provider_profiles
        WHERE {where_clause}
        ORDER BY rating DESC, review_count DESC
    \"\"\"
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
            busy_row = await fetch_one(
                \"\"\"
                SELECT id, service_title, status, scheduled_time
                FROM bookings
                WHERE (provider_profile_id = $1 OR caregiver_name = $2)
                  AND scheduled_date = $3::date
                  AND status IN ('Requested', 'Confirmed', 'In Progress')
                LIMIT 1
                \"\"\",
                prov_id,
                full_name,
                check_date,
            )
            if busy_row:
                is_busy = True
                avail_status = "Busy"
                busy_reason = f"Booked on {check_date} ({busy_row['status']})"
        else:
            busy_row = await fetch_one(
                \"\"\"
                SELECT id, service_title, status
                FROM bookings
                WHERE (provider_profile_id = $1 OR caregiver_name = $2)
                  AND (
                      (scheduled_date = CURRENT_DATE AND status IN ('Confirmed', 'In Progress'))
                      OR status = 'In Progress'
                  )
                LIMIT 1
                \"\"\",
                prov_id,
                full_name,
            )
            if busy_row:
                is_busy = True
                avail_status = "Busy"
                busy_reason = f"Active Job ({busy_row['status']})"

        results.append(
            ProviderResponse(
                profile_id=prov_id,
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
                is_available=(not is_busy) if check_date else r.get("is_available", True),
                tags=list(r.get("tags") or ["Verified", "Top Rated"]),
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
    \"\"\"
    Retrieves a single service provider by ID, including dynamic date availability.
    \"\"\"
    row = await fetch_one(
        \"\"\"
        SELECT id, first_name, last_name, headline, category, city,
               rating, review_count, years_of_experience, hourly_rate, bio, tags, is_available
        FROM provider_profiles
        WHERE id = $1
        \"\"\",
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
        busy_row = await fetch_one(
            \"\"\"
            SELECT id, service_title, status, scheduled_time
            FROM bookings
            WHERE (provider_profile_id = $1 OR caregiver_name = $2)
              AND scheduled_date = $3::date
              AND status IN ('Requested', 'Confirmed', 'In Progress')
            LIMIT 1
            \"\"\",
            prov_id,
            full_name,
            check_date,
        )
        if busy_row:
            is_busy = True
            avail_status = "Busy"
            busy_reason = f"Booked on {check_date} ({busy_row['status']})"
    else:
        busy_row = await fetch_one(
            \"\"\"
            SELECT id, service_title, status
            FROM bookings
            WHERE (provider_profile_id = $1 OR caregiver_name = $2)
              AND (
                  (scheduled_date = CURRENT_DATE AND status IN ('Confirmed', 'In Progress'))
                  OR status = 'In Progress'
              )
            LIMIT 1
            \"\"\",
            prov_id,
            full_name,
        )
        if busy_row:
            is_busy = True
            avail_status = "Busy"
            busy_reason = f"Active Job ({busy_row['status']})"

    return ProviderResponse(
        profile_id=prov_id,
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
        is_available=(not is_busy) if check_date else row.get("is_available", True),
        tags=list(row.get("tags") or ["Verified", "Top Rated"]),
        is_busy=is_busy,
        busy_reason=busy_reason,
        availability_status=avail_status,
    )"""

normalized_content = content.replace("\r\n", "\n")
normalized_old = old_chunk.replace("\r\n", "\n")
assert normalized_old in normalized_content, "Target old_chunk not found"
new_content = normalized_content.replace(normalized_old, new_chunk.replace("\r\n", "\n"))

with open("backend/app/routers/profiles.py", "w", encoding="utf-8") as f:
    f.write(new_content)

print("Successfully updated profiles.py with dynamic availability!")


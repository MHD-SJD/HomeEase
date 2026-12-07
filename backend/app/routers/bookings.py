from fastapi import APIRouter, Depends, HTTPException, status
from typing import Dict, Any, List
from app.database import fetch_one, fetch_all, execute
from app.auth import get_current_user
from app.schemas.booking import (
    BookingCreate,
    BookingResponse,
    BookingReviewCreate,
    BookingStatusUpdate,
    BookingUpdate,
)
from fastapi import Query
from typing import Optional


router = APIRouter(prefix="/bookings", tags=["Bookings"])


@router.post("", response_model=BookingResponse, status_code=status.HTTP_201_CREATED)
async def create_booking(
    payload: BookingCreate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Creates a new caregiver/service booking request for the authenticated customer.
    Inserts into `bookings` and creates a notification.
    """
    user_id = current_user["id"]
    provider_uuid = None
    if payload.provider_profile_id and payload.provider_profile_id.strip():
        try:
            p = await fetch_one("SELECT id FROM provider_profiles WHERE id = $1", payload.provider_profile_id.strip())
            if p:
                provider_uuid = p["id"]
        except Exception:
            pass
    if provider_uuid is None and payload.caregiver_name and payload.caregiver_name.strip():
        try:
            p = await fetch_one(
                """
                SELECT id FROM provider_profiles
                WHERE LOWER(TRIM(first_name || ' ' || last_name)) = LOWER(TRIM($1))
                LIMIT 1
                """,
                payload.caregiver_name.strip(),
            )
            if p:
                provider_uuid = p["id"]
        except Exception:
            pass

    # Check if provider is already busy on the requested date
    if provider_uuid or payload.caregiver_name:
        busy_check = await fetch_one(
            """
            SELECT id, service_title, status FROM bookings
            WHERE (provider_profile_id = $1 OR caregiver_name = $2)
              AND scheduled_date = $3
              AND status IN ('Requested', 'Provider Quoted', 'Confirmed', 'In Progress')
            LIMIT 1
            """,
            provider_uuid,
            payload.caregiver_name.strip(),
            payload.scheduled_date,
        )
        if busy_check:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"{payload.caregiver_name} is already booked and busy on {payload.scheduled_date}. Please select another date or caregiver."
            )

    cust_row = await fetch_one(
        "SELECT first_name, last_name, phone FROM users WHERE id = $1",
        user_id,
    )
    cust_name = (
        f"{cust_row['first_name'] or ''} {cust_row['last_name'] or ''}".strip()
        if cust_row
        else ""
    ) or f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip() or "Customer"
    cust_phone = (cust_row.get("phone") if cust_row else None) or current_user.get("phone") or ""

    booking = await fetch_one(
        """
        INSERT INTO bookings (
            customer_id, provider_profile_id, customer_name, customer_phone, caregiver_name,
            service_title, category_name, scheduled_date, scheduled_time, address_line, city, notes, amount, status
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, 0.00, 'Requested')
        RETURNING id, provider_profile_id, customer_name, customer_phone, caregiver_name,
                  service_title, category_name, scheduled_date, scheduled_time,
                  address_line, city, notes, amount, status, created_at
        """,
        user_id,
        provider_uuid,
        cust_name,
        cust_phone,
        payload.caregiver_name.strip(),
        payload.service_title.strip(),
        payload.category_name or "General Care",
        payload.scheduled_date,
        payload.scheduled_time or "08:00 AM - 10:00 AM",
        payload.address_line or "Colombo, Sri Lanka",
        payload.city or "Colombo",
        payload.notes,
    )

    # Send confirmation notification to customer inbox
    await execute(
        """
        INSERT INTO notifications (user_id, title, body, type, reference_id)
        VALUES ($1, $2, $3, $4, $5)
        """,
        user_id,
        f"Booking Requested - {payload.caregiver_name}",
        f"Your care session request for {payload.scheduled_date} ({payload.scheduled_time}) with {payload.caregiver_name} has been sent. The provider will confirm shortly.",
        "booking",
        str(booking["id"]),
    )

    return BookingResponse(
        id=str(booking["id"]),
        provider_profile_id=str(booking["provider_profile_id"]) if booking.get("provider_profile_id") else None,
        caregiver_name=booking["caregiver_name"],
        service_title=booking["service_title"],
        category=booking["category_name"],
        status=booking["status"],
        scheduled_date=str(booking["scheduled_date"]),
        scheduled_start_time=booking["scheduled_time"],
        address_line=booking.get("address_line"),
        city=booking.get("city"),
        notes=booking.get("notes"),
        amount=float(booking["amount"]) if booking.get("amount") is not None else None,
        created_at=booking.get("created_at"),
    )


@router.post("/{booking_id}/review")
async def submit_or_skip_booking_review(
    booking_id: str,
    payload: BookingReviewCreate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Allows a customer to optionally submit a rating (1-5) and feedback for a completed booking,
    or skip the review. Updates `bookings`, `provider_reviews`, and recalculates `provider_profiles.rating`.
    """
    user_id = current_user["id"]
    booking = await fetch_one(
        """
        SELECT id, customer_id, provider_profile_id, caregiver_name, status
        FROM bookings
        WHERE id::text = $1 AND (customer_id = $2 OR $3 = 'admin')
        """,
        booking_id,
        user_id,
        current_user.get("role", "customer"),
    )
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")

    if payload.skip:
        await execute(
            """
            UPDATE bookings
            SET review_skipped = TRUE, updated_at = CURRENT_TIMESTAMP
            WHERE id = $1
            """,
            booking["id"],
        )
        return {"success": True, "skipped": True, "booking_id": str(booking["id"])}

    if payload.rating is None or payload.rating < 1.0 or payload.rating > 5.0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Please select a rating between 1.0 and 5.0 stars.",
        )

    clean_comment = (payload.comment or "").strip()
    rating_val = round(float(payload.rating), 1)

    await execute(
        """
        UPDATE bookings
        SET customer_rating = $1,
            customer_feedback = $2,
            review_skipped = FALSE,
            updated_at = CURRENT_TIMESTAMP
        WHERE id = $3
        """,
        rating_val,
        clean_comment,
        booking["id"],
    )

    provider_profile_id = booking.get("provider_profile_id")
    if not provider_profile_id and booking.get("caregiver_name"):
        prov = await fetch_one(
            """
            SELECT id FROM provider_profiles
            WHERE LOWER(TRIM(first_name || ' ' || last_name)) = LOWER($1)
            LIMIT 1
            """,
            booking["caregiver_name"].strip(),
        )
        if prov:
            provider_profile_id = prov["id"]

    if provider_profile_id:
        cust_name = f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip()
        if not cust_name:
            cust_name = current_user.get("email", "Customer").split("@")[0].capitalize()

        await execute(
            """
            INSERT INTO provider_reviews (provider_profile_id, customer_id, customer_name, rating, comment, booking_id)
            VALUES ($1, $2, $3, $4, $5, $6)
            """,
            provider_profile_id,
            user_id,
            cust_name,
            rating_val,
            clean_comment,
            booking["id"],
        )

        stats = await fetch_one(
            """
            SELECT AVG(rating)::numeric(3,2) AS avg_rating, COUNT(*) AS cnt
            FROM provider_reviews
            WHERE provider_profile_id = $1
            """,
            provider_profile_id,
        )
        if stats:
            await execute(
                """
                UPDATE provider_profiles
                SET rating = $1, review_count = $2
                WHERE id = $3
                """,
                float(stats["avg_rating"] or rating_val),
                int(stats["cnt"] or 1),
                provider_profile_id,
            )

    return {
        "success": True,
        "skipped": False,
        "booking_id": str(booking["id"]),
        "rating": rating_val,
        "comment": clean_comment,
    }


@router.get("/me", response_model=List[BookingResponse])
async def list_my_bookings(
    status: Optional[str] = Query(None, description="Filter by status (e.g. Requested, Confirmed, Cancelled)"),
    date: Optional[str] = Query(None, description="Filter by scheduled date (YYYY-MM-DD)"),
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Retrieves all bookings made by the authenticated customer.
    Supports optional status and date filters. Matches the schema expected by `booking_service.dart`.
    """
    user_id = current_user["id"]
    conditions = ["customer_id = $1"]
    params: List[Any] = [user_id]
    idx = 2

    if status and status.strip():
        conditions.append(f"LOWER(status) = LOWER(${idx})")
        params.append(status.strip())
        idx += 1

    if date and date.strip():
        conditions.append(f"scheduled_date = ${idx}::date")
        params.append(date.strip())
        idx += 1

    where_clause = " AND ".join(conditions)
    rows = await fetch_all(
        f"""
        SELECT id, provider_profile_id, caregiver_name, service_title, category_name, scheduled_date, scheduled_time,
               address_line, city, notes, amount, status, customer_rating, customer_feedback, review_skipped, created_at
        FROM bookings
        WHERE {where_clause}
        ORDER BY scheduled_date DESC, created_at DESC
        """,
        *params,
    )

    return [
        BookingResponse(
            id=str(r["id"]),
            provider_profile_id=str(r["provider_profile_id"]) if r.get("provider_profile_id") else None,
            caregiver_name=r["caregiver_name"],
            service_title=r["service_title"],
            category=r["category_name"],
            status=r["status"],
            scheduled_date=str(r["scheduled_date"]),
            scheduled_start_time=r["scheduled_time"],
            address_line=r.get("address_line"),
            city=r.get("city"),
            notes=r.get("notes"),
            amount=float(r["amount"]) if r.get("amount") is not None else None,
            customer_rating=float(r["customer_rating"]) if r.get("customer_rating") is not None else None,
            customer_feedback=r.get("customer_feedback"),
            review_skipped=bool(r.get("review_skipped") or False),
            created_at=r.get("created_at"),
        )
        for r in rows
    ]


@router.get("/provider/booked-dates")
async def get_provider_booked_dates(
    provider_id: Optional[str] = Query(None),
    caregiver_name: Optional[str] = Query(None),
):
    """
    Returns distinct YYYY-MM-DD dates on which the given service provider already has an active booking.
    """
    provider_uuid = None
    if provider_id and provider_id.strip():
        try:
            p = await fetch_one("SELECT id FROM provider_profiles WHERE id = $1", provider_id.strip())
            if p:
                provider_uuid = p["id"]
        except Exception:
            pass
    name_clean = (caregiver_name or "").strip()
    if provider_uuid is None and name_clean:
        try:
            p = await fetch_one(
                """
                SELECT id FROM provider_profiles
                WHERE LOWER(TRIM(first_name || ' ' || last_name)) = LOWER(TRIM($1))
                LIMIT 1
                """,
                name_clean,
            )
            if p:
                provider_uuid = p["id"]
        except Exception:
            pass

    if provider_uuid is None and not name_clean:
        return {"booked_dates": []}

    rows = await fetch_all(
        """
        SELECT DISTINCT scheduled_date
        FROM bookings
        WHERE (
            ($1::uuid IS NOT NULL AND provider_profile_id = $1::uuid)
            OR ($2 <> '' AND LOWER(TRIM(COALESCE(caregiver_name, ''))) = LOWER(TRIM($2)))
        )
          AND status IN ('Requested', 'Provider Quoted', 'Confirmed', 'In Progress')
          AND scheduled_date >= (NOW() AT TIME ZONE 'Asia/Colombo')::date
        ORDER BY scheduled_date ASC
        """,
        provider_uuid,
        name_clean,
    )
    return {
        "booked_dates": [r["scheduled_date"].strftime("%Y-%m-%d") for r in rows if r.get("scheduled_date")]
    }


@router.get("/{booking_id}", response_model=BookingResponse)
async def get_booking_detail(
    booking_id: str,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Retrieves details of a specific booking for the customer.
    """
    user_id = current_user["id"]
    r = await fetch_one(
        """
        SELECT id, provider_profile_id, caregiver_name, service_title, category_name, scheduled_date, scheduled_time,
               address_line, city, notes, status, customer_rating, customer_feedback, review_skipped, created_at
        FROM bookings
        WHERE id = $1 AND customer_id = $2
        """,
        booking_id,
        user_id,
    )
    if not r:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")

    return BookingResponse(
        id=str(r["id"]),
        provider_profile_id=str(r["provider_profile_id"]) if r.get("provider_profile_id") else None,
        caregiver_name=r["caregiver_name"],
        service_title=r["service_title"],
        category=r["category_name"],
        status=r["status"],
        scheduled_date=str(r["scheduled_date"]),
        scheduled_start_time=r["scheduled_time"],
        address_line=r.get("address_line"),
        city=r.get("city"),
        notes=r.get("notes"),
        customer_rating=float(r["customer_rating"]) if r.get("customer_rating") is not None else None,
        customer_feedback=r.get("customer_feedback"),
        review_skipped=bool(r.get("review_skipped") or False),
        created_at=r.get("created_at"),
    )


@router.put("/{booking_id}", response_model=BookingResponse)
async def update_or_reschedule_booking(
    booking_id: str,
    payload: BookingUpdate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Reschedules or updates booking appointment time, date, address, or special notes.
    """
    user_id = current_user["id"]
    r = await fetch_one(
        """
        UPDATE bookings
        SET scheduled_date = COALESCE($3, scheduled_date),
            scheduled_time = COALESCE($4, scheduled_time),
            address_line   = COALESCE($5, address_line),
            city           = COALESCE($6, city),
            notes          = COALESCE($7, notes),
            updated_at     = CURRENT_TIMESTAMP
        WHERE id = $1 AND customer_id = $2
        RETURNING id, caregiver_name, service_title, category_name, scheduled_date, scheduled_time,
                  address_line, city, notes, status, created_at
        """,
        booking_id,
        user_id,
        payload.scheduled_date,
        payload.scheduled_time,
        payload.address_line,
        payload.city,
        payload.notes,
    )
    if not r:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found or unauthorized.")

    return BookingResponse(
        id=str(r["id"]),
        caregiver_name=r["caregiver_name"],
        service_title=r["service_title"],
        category=r["category_name"],
        status=r["status"],
        scheduled_date=str(r["scheduled_date"]),
        scheduled_start_time=r["scheduled_time"],
        address_line=r.get("address_line"),
        city=r.get("city"),
        notes=r.get("notes"),
        created_at=r.get("created_at"),
    )


@router.delete("/{booking_id}")
async def delete_booking(
    booking_id: str,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Permanently deletes a cancelled booking from the customer's history.
    """
    user_id = current_user["id"]
    b = await fetch_one("SELECT status FROM bookings WHERE id = $1 AND customer_id = $2", booking_id, user_id)
    if not b:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")

    await execute("DELETE FROM bookings WHERE id = $1 AND customer_id = $2", booking_id, user_id)
    return {"message": "Booking deleted successfully.", "booking_id": booking_id}


@router.post("/{booking_id}/confirm", response_model=BookingResponse)
async def confirm_booking(
    booking_id: str,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Confirms a booking ('Requested' -> 'Confirmed').
    """
    user_id = current_user["id"]
    role = current_user.get("role", "customer")
    prev_booking = await fetch_one(
        """
        SELECT id, status, amount, provider_profile_id, caregiver_name
        FROM bookings
        WHERE id = $1 AND (customer_id = $2 OR $3 = 'admin')
        """,
        booking_id,
        user_id,
        role,
    )
    if not prev_booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found or unauthorized")

    booking = await fetch_one(
        """
        UPDATE bookings
        SET status = 'Confirmed', updated_at = CURRENT_TIMESTAMP
        WHERE id = $1 AND (customer_id = $2 OR $3 = 'admin')
        RETURNING id, provider_profile_id, caregiver_name, service_title, category_name, scheduled_date, scheduled_time,
                  address_line, city, notes, amount, status, created_at
        """,
        booking_id,
        user_id,
        role,
    )
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found or unauthorized")

    # Resolve provider profile for notification (wallet deduction happens upon job completion)
    booking_amount = float(booking.get("amount") or 0.0)
    prov_id = booking.get("provider_profile_id")
    if not prov_id and booking.get("caregiver_name"):
        prov_match = await fetch_one(
            """
            SELECT id FROM provider_profiles
            WHERE LOWER(TRIM(first_name || ' ' || last_name)) = LOWER(TRIM($1))
            LIMIT 1
            """,
            booking["caregiver_name"].strip(),
        )
        if prov_match:
            prov_id = prov_match["id"]

    # Notification to customer
    await execute(
        """
        INSERT INTO notifications (user_id, title, body, type)
        VALUES ($1, $2, $3, $4)
        """,
        user_id,
        f"Booking Confirmed - {booking['caregiver_name']}",
        f"Great news! Your booking with {booking['caregiver_name']} on {booking['scheduled_date']} is now officially Confirmed.",
        "booking",
    )

    # Notification to provider if linked
    if prov_id:
        prov_user = await fetch_one(
            "SELECT user_id FROM provider_profiles WHERE id = $1",
            prov_id,
        )
        if prov_user and prov_user.get("user_id"):
            await execute(
                """
                INSERT INTO notifications (user_id, title, body, type, reference_id)
                VALUES ($1, $2, $3, 'booking', $4)
                """,
                prov_user["user_id"],
                "Customer Approved Your Quote",
                f"Customer approved your booking on {booking['scheduled_date']} (LKR {booking_amount:,.2f}).",
                str(booking["id"]),
            )

    return BookingResponse(
        id=str(booking["id"]),
        provider_profile_id=str(booking["provider_profile_id"]) if booking.get("provider_profile_id") else None,
        caregiver_name=booking["caregiver_name"],
        service_title=booking["service_title"],
        category=booking["category_name"],
        status=booking["status"],
        scheduled_date=str(booking["scheduled_date"]),
        scheduled_start_time=booking["scheduled_time"],
        address_line=booking.get("address_line"),
        city=booking.get("city"),
        notes=booking.get("notes"),
        amount=float(booking["amount"]) if booking.get("amount") is not None else None,
        created_at=booking.get("created_at"),
    )


@router.post("/{booking_id}/review")
async def submit_or_skip_booking_review(
    booking_id: str,
    payload: BookingReviewCreate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Allows a customer to optionally submit a rating (1-5) and feedback for a completed booking,
    or skip the review. Updates `bookings`, `provider_reviews`, and recalculates `provider_profiles.rating`.
    """
    user_id = current_user["id"]
    booking = await fetch_one(
        """
        SELECT id, customer_id, provider_profile_id, caregiver_name, status
        FROM bookings
        WHERE id::text = $1 AND (customer_id = $2 OR $3 = 'admin')
        """,
        booking_id,
        user_id,
        current_user.get("role", "customer"),
    )
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")

    if payload.skip:
        await execute(
            """
            UPDATE bookings
            SET review_skipped = TRUE, updated_at = CURRENT_TIMESTAMP
            WHERE id = $1
            """,
            booking["id"],
        )
        return {"success": True, "skipped": True, "booking_id": str(booking["id"])}

    if payload.rating is None or payload.rating < 1.0 or payload.rating > 5.0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Please select a rating between 1.0 and 5.0 stars.",
        )

    clean_comment = (payload.comment or "").strip()
    rating_val = round(float(payload.rating), 1)

    await execute(
        """
        UPDATE bookings
        SET customer_rating = $1,
            customer_feedback = $2,
            review_skipped = FALSE,
            updated_at = CURRENT_TIMESTAMP
        WHERE id = $3
        """,
        rating_val,
        clean_comment,
        booking["id"],
    )

    provider_profile_id = booking.get("provider_profile_id")
    if not provider_profile_id and booking.get("caregiver_name"):
        prov = await fetch_one(
            """
            SELECT id FROM provider_profiles
            WHERE LOWER(TRIM(first_name || ' ' || last_name)) = LOWER($1)
            LIMIT 1
            """,
            booking["caregiver_name"].strip(),
        )
        if prov:
            provider_profile_id = prov["id"]

    if provider_profile_id:
        cust_name = f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip()
        if not cust_name:
            cust_name = current_user.get("email", "Customer").split("@")[0].capitalize()

        await execute(
            """
            INSERT INTO provider_reviews (provider_profile_id, customer_id, customer_name, rating, comment, booking_id)
            VALUES ($1, $2, $3, $4, $5, $6)
            """,
            provider_profile_id,
            user_id,
            cust_name,
            rating_val,
            clean_comment,
            booking["id"],
        )

        stats = await fetch_one(
            """
            SELECT AVG(rating)::numeric(3,2) AS avg_rating, COUNT(*) AS cnt
            FROM provider_reviews
            WHERE provider_profile_id = $1
            """,
            provider_profile_id,
        )
        if stats:
            await execute(
                """
                UPDATE provider_profiles
                SET rating = $1, review_count = $2
                WHERE id = $3
                """,
                float(stats["avg_rating"] or rating_val),
                int(stats["cnt"] or 1),
                provider_profile_id,
            )

    return {
        "success": True,
        "skipped": False,
        "booking_id": str(booking["id"]),
        "rating": rating_val,
        "comment": clean_comment,
    }


@router.post("/{booking_id}/cancel", response_model=BookingResponse)
async def cancel_booking(
    booking_id: str,
    payload: BookingStatusUpdate = BookingStatusUpdate(),
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Cancels a booking ('Requested'/'Confirmed' -> 'Cancelled').
    """
    user_id = current_user["id"]
    booking = await fetch_one(
        """
        UPDATE bookings
        SET status = 'Cancelled',
            notes = CASE WHEN $4 IS NOT NULL THEN COALESCE(notes, '') || ' [Cancelled: ' || $4 || ']' ELSE notes END,
            updated_at = CURRENT_TIMESTAMP
        WHERE id = $1 AND (customer_id = $2 OR $3 = 'admin')
        RETURNING id, provider_profile_id, caregiver_name, service_title, category_name, scheduled_date, scheduled_time,
                  address_line, city, notes, amount, status, created_at
        """,
        booking_id,
        user_id,
        current_user.get("role", "customer"),
        payload.reason,
    )
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found or unauthorized")

    # Notification
    await execute(
        """
        INSERT INTO notifications (user_id, title, body, type)
        VALUES ($1, $2, $3, $4)
        """,
        user_id,
        f"Booking Cancelled - {booking['caregiver_name']}",
        f"Your booking session with {booking['caregiver_name']} for {booking['scheduled_date']} has been cancelled.",
        "booking",
    )

    return BookingResponse(
        id=str(booking["id"]),
        provider_profile_id=str(booking["provider_profile_id"]) if booking.get("provider_profile_id") else None,
        caregiver_name=booking["caregiver_name"],
        service_title=booking["service_title"],
        category=booking["category_name"],
        status=booking["status"],
        scheduled_date=str(booking["scheduled_date"]),
        scheduled_start_time=booking["scheduled_time"],
        address_line=booking.get("address_line"),
        city=booking.get("city"),
        notes=booking.get("notes"),
        amount=float(booking["amount"]) if booking.get("amount") is not None else None,
        created_at=booking.get("created_at"),
    )


@router.post("/{booking_id}/review")
async def submit_or_skip_booking_review(
    booking_id: str,
    payload: BookingReviewCreate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Allows a customer to optionally submit a rating (1-5) and feedback for a completed booking,
    or skip the review. Updates `bookings`, `provider_reviews`, and recalculates `provider_profiles.rating`.
    """
    user_id = current_user["id"]
    booking = await fetch_one(
        """
        SELECT id, customer_id, provider_profile_id, caregiver_name, status
        FROM bookings
        WHERE id::text = $1 AND (customer_id = $2 OR $3 = 'admin')
        """,
        booking_id,
        user_id,
        current_user.get("role", "customer"),
    )
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")

    if payload.skip:
        await execute(
            """
            UPDATE bookings
            SET review_skipped = TRUE, updated_at = CURRENT_TIMESTAMP
            WHERE id = $1
            """,
            booking["id"],
        )
        return {"success": True, "skipped": True, "booking_id": str(booking["id"])}

    if payload.rating is None or payload.rating < 1.0 or payload.rating > 5.0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Please select a rating between 1.0 and 5.0 stars.",
        )

    clean_comment = (payload.comment or "").strip()
    rating_val = round(float(payload.rating), 1)

    await execute(
        """
        UPDATE bookings
        SET customer_rating = $1,
            customer_feedback = $2,
            review_skipped = FALSE,
            updated_at = CURRENT_TIMESTAMP
        WHERE id = $3
        """,
        rating_val,
        clean_comment,
        booking["id"],
    )

    provider_profile_id = booking.get("provider_profile_id")
    if not provider_profile_id and booking.get("caregiver_name"):
        prov = await fetch_one(
            """
            SELECT id FROM provider_profiles
            WHERE LOWER(TRIM(first_name || ' ' || last_name)) = LOWER($1)
            LIMIT 1
            """,
            booking["caregiver_name"].strip(),
        )
        if prov:
            provider_profile_id = prov["id"]

    if provider_profile_id:
        cust_name = f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip()
        if not cust_name:
            cust_name = current_user.get("email", "Customer").split("@")[0].capitalize()

        await execute(
            """
            INSERT INTO provider_reviews (provider_profile_id, customer_id, customer_name, rating, comment, booking_id)
            VALUES ($1, $2, $3, $4, $5, $6)
            """,
            provider_profile_id,
            user_id,
            cust_name,
            rating_val,
            clean_comment,
            booking["id"],
        )

        stats = await fetch_one(
            """
            SELECT AVG(rating)::numeric(3,2) AS avg_rating, COUNT(*) AS cnt
            FROM provider_reviews
            WHERE provider_profile_id = $1
            """,
            provider_profile_id,
        )
        if stats:
            await execute(
                """
                UPDATE provider_profiles
                SET rating = $1, review_count = $2
                WHERE id = $3
                """,
                float(stats["avg_rating"] or rating_val),
                int(stats["cnt"] or 1),
                provider_profile_id,
            )

    return {
        "success": True,
        "skipped": False,
        "booking_id": str(booking["id"]),
        "rating": rating_val,
        "comment": clean_comment,
    }


@router.post("/{booking_id}/complete", response_model=BookingResponse)
async def complete_booking(
    booking_id: str,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Marks a booking as 'Completed', freeing the service provider's availability for that date.
    """
    prev_row = await fetch_one(
        "SELECT id, status, quotation_id, provider_profile_id, caregiver_name, amount FROM bookings WHERE id::text = $1",
        booking_id,
    )
    if not prev_row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")

    booking = await fetch_one(
        """
        UPDATE bookings
        SET status = 'Completed', updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1
        RETURNING id, customer_id, provider_profile_id, quotation_id, caregiver_name, service_title, category_name,
                  scheduled_date, scheduled_time, address_line, city, notes, status, created_at, amount
        """,
        booking_id,
    )
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")

    amount = float(booking.get("amount") or 0.0)
    prov_id = booking.get("provider_profile_id")
    if not prov_id and booking.get("caregiver_name"):
        pm = await fetch_one(
            "SELECT id FROM provider_profiles WHERE LOWER(TRIM(first_name || ' ' || last_name)) = LOWER(TRIM($1)) LIMIT 1",
            booking["caregiver_name"].strip(),
        )
        if pm:
            prov_id = pm["id"]

    # For direct Personal / Quick bookings (quotation_id IS NULL), deduct agreed amount + 10% platform charge upon completion
    if prev_row.get("status") != "Completed" and booking.get("quotation_id") is None and prov_id and amount > 0:
        already_charged = await fetch_one(
            "SELECT id FROM wallet_transactions WHERE reference_id = $1 AND type = 'SERVICE_FEE' LIMIT 1",
            str(booking["id"]),
        )
        if not already_charged:
            platform_fee = round(amount * 0.10, 2)
            total_deduct = round(amount + platform_fee, 2)
            await execute(
                """
                UPDATE provider_profiles
                SET wallet_balance = wallet_balance - $1,
                    updated_at = CURRENT_TIMESTAMP
                WHERE id = $2
                """,
                total_deduct,
                prov_id,
            )
            await execute(
                """
                INSERT INTO wallet_transactions (provider_id, type, amount, description, reference_id, status)
                VALUES ($1, 'SERVICE_FEE', $2, $3, $4, 'Completed')
                """,
                str(prov_id),
                amount,
                f"Service amount (LKR {amount:,.2f}) deducted upon booking completion",
                str(booking["id"]),
            )
            await execute(
                """
                INSERT INTO wallet_transactions (provider_id, type, amount, description, reference_id, status)
                VALUES ($1, 'PLATFORM_FEE', $2, $3, $4, 'Completed')
                """,
                str(prov_id),
                platform_fee,
                f"Platform service charge (10% = LKR {platform_fee:,.2f}) deducted upon booking completion",
                str(booking["id"]),
            )

    if booking.get("customer_id"):
        await execute(
            """
            INSERT INTO notifications (user_id, title, body, type, reference_id)
            VALUES ($1, $2, $3, 'booking', $4)
            """,
            booking["customer_id"],
            f"Job Completed - {booking['caregiver_name']}",
            f"{booking['caregiver_name']} has completed the job '{booking['service_title']}' for {booking['scheduled_date']}.",
            str(booking["id"]),
        )

    return BookingResponse(
        id=str(booking["id"]),
        provider_profile_id=str(booking["provider_profile_id"]) if booking.get("provider_profile_id") else None,
        caregiver_name=booking["caregiver_name"],
        service_title=booking["service_title"],
        category=booking["category_name"],
        status=booking["status"],
        scheduled_date=str(booking["scheduled_date"]),
        scheduled_start_time=booking["scheduled_time"],
        address_line=booking.get("address_line"),
        city=booking.get("city"),
        notes=booking.get("notes"),
        created_at=booking.get("created_at"),
    )


@router.post("/{booking_id}/review")
async def submit_or_skip_booking_review(
    booking_id: str,
    payload: BookingReviewCreate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Allows a customer to optionally submit a rating (1-5) and feedback for a completed booking,
    or skip the review. Updates `bookings`, `provider_reviews`, and recalculates `provider_profiles.rating`.
    """
    user_id = current_user["id"]
    booking = await fetch_one(
        """
        SELECT id, customer_id, provider_profile_id, caregiver_name, status
        FROM bookings
        WHERE id::text = $1 AND (customer_id = $2 OR $3 = 'admin')
        """,
        booking_id,
        user_id,
        current_user.get("role", "customer"),
    )
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")

    if payload.skip:
        await execute(
            """
            UPDATE bookings
            SET review_skipped = TRUE, updated_at = CURRENT_TIMESTAMP
            WHERE id = $1
            """,
            booking["id"],
        )
        return {"success": True, "skipped": True, "booking_id": str(booking["id"])}

    if payload.rating is None or payload.rating < 1.0 or payload.rating > 5.0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Please select a rating between 1.0 and 5.0 stars.",
        )

    clean_comment = (payload.comment or "").strip()
    rating_val = round(float(payload.rating), 1)

    await execute(
        """
        UPDATE bookings
        SET customer_rating = $1,
            customer_feedback = $2,
            review_skipped = FALSE,
            updated_at = CURRENT_TIMESTAMP
        WHERE id = $3
        """,
        rating_val,
        clean_comment,
        booking["id"],
    )

    provider_profile_id = booking.get("provider_profile_id")
    if not provider_profile_id and booking.get("caregiver_name"):
        prov = await fetch_one(
            """
            SELECT id FROM provider_profiles
            WHERE LOWER(TRIM(first_name || ' ' || last_name)) = LOWER($1)
            LIMIT 1
            """,
            booking["caregiver_name"].strip(),
        )
        if prov:
            provider_profile_id = prov["id"]

    if provider_profile_id:
        cust_name = f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip()
        if not cust_name:
            cust_name = current_user.get("email", "Customer").split("@")[0].capitalize()

        await execute(
            """
            INSERT INTO provider_reviews (provider_profile_id, customer_id, customer_name, rating, comment, booking_id)
            VALUES ($1, $2, $3, $4, $5, $6)
            """,
            provider_profile_id,
            user_id,
            cust_name,
            rating_val,
            clean_comment,
            booking["id"],
        )

        stats = await fetch_one(
            """
            SELECT AVG(rating)::numeric(3,2) AS avg_rating, COUNT(*) AS cnt
            FROM provider_reviews
            WHERE provider_profile_id = $1
            """,
            provider_profile_id,
        )
        if stats:
            await execute(
                """
                UPDATE provider_profiles
                SET rating = $1, review_count = $2
                WHERE id = $3
                """,
                float(stats["avg_rating"] or rating_val),
                int(stats["cnt"] or 1),
                provider_profile_id,
            )

    return {
        "success": True,
        "skipped": False,
        "booking_id": str(booking["id"]),
        "rating": rating_val,
        "comment": clean_comment,
    }
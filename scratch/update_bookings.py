with open("backend/app/routers/bookings.py", "r", encoding="utf-8") as f:
    content = f.read()

# 1. Update create_booking to check for busy provider
old_create = """    user_id = current_user["id"]
    provider_uuid = None
    if payload.provider_profile_id and payload.provider_profile_id.strip():
        try:
            p = await fetch_one("SELECT id FROM provider_profiles WHERE id = $1", payload.provider_profile_id.strip())
            if p:
                provider_uuid = p["id"]
        except Exception:
            pass

    booking = await fetch_one("""

new_create = """    user_id = current_user["id"]
    provider_uuid = None
    if payload.provider_profile_id and payload.provider_profile_id.strip():
        try:
            p = await fetch_one("SELECT id FROM provider_profiles WHERE id = $1", payload.provider_profile_id.strip())
            if p:
                provider_uuid = p["id"]
        except Exception:
            pass

    # Check if provider is already busy on the requested date
    if provider_uuid or payload.caregiver_name:
        busy_check = await fetch_one(
            \"\"\"
            SELECT id, service_title, status FROM bookings
            WHERE (provider_profile_id = $1 OR caregiver_name = $2)
              AND scheduled_date = $3::date
              AND status IN ('Requested', 'Confirmed', 'In Progress')
            LIMIT 1
            \"\"\",
            provider_uuid,
            payload.caregiver_name.strip(),
            payload.scheduled_date,
        )
        if busy_check:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"{payload.caregiver_name} is already booked and busy on {payload.scheduled_date}. Please select another date or caregiver."
            )

    booking = await fetch_one("""

# 2. Add complete_booking
old_end = """    return BookingResponse(
        id=str(booking["id"]),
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
    )"""

complete_booking_chunk = """    return BookingResponse(
        id=str(booking["id"]),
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


@router.post("/{booking_id}/complete", response_model=BookingResponse)
async def complete_booking(
    booking_id: str,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    \"\"\"
    Marks a booking as 'Completed', freeing the service provider's availability for that date.
    \"\"\"
    booking = await fetch_one(
        \"\"\"
        UPDATE bookings
        SET status = 'Completed', updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1
        RETURNING id, customer_id, provider_profile_id, caregiver_name, service_title, category_name,
                  scheduled_date, scheduled_time, address_line, city, notes, status, created_at, amount
        \"\"\",
        booking_id,
    )
    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")

    if booking["provider_profile_id"] and booking.get("amount"):
        amount = float(booking["amount"] or 3500.0)
        await execute(
            \"\"\"
            UPDATE provider_profiles
            SET pending_payout = pending_payout + $1,
                lifetime_earnings = lifetime_earnings + $1
            WHERE id = $2
            \"\"\",
            amount,
            booking["provider_profile_id"],
        )

    if booking.get("customer_id"):
        await execute(
            \"\"\"
            INSERT INTO notifications (user_id, title, body, type, reference_id)
            VALUES ($1, $2, $3, 'booking', $4)
            \"\"\",
            booking["customer_id"],
            f"Job Completed - {booking['caregiver_name']}",
            f"{booking['caregiver_name']} has completed the job '{booking['service_title']}' for {booking['scheduled_date']}.",
            str(booking["id"]),
        )

    return BookingResponse(
        id=str(booking["id"]),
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
    )"""

normalized_content = content.replace("\r\n", "\n")
assert old_create.replace("\r\n", "\n") in normalized_content, "old_create not found"
normalized_content = normalized_content.replace(old_create.replace("\r\n", "\n"), new_create.replace("\r\n", "\n"))

# Replace the last occurrence of old_end
pos = normalized_content.rfind(old_end.replace("\r\n", "\n"))
assert pos != -1, "old_end not found"
normalized_content = normalized_content[:pos] + complete_booking_chunk.replace("\r\n", "\n")

with open("backend/app/routers/bookings.py", "w", encoding="utf-8") as f:
    f.write(normalized_content)

print("Successfully updated bookings.py with busy check & complete endpoint!")


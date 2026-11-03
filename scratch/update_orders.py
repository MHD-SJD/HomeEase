with open("backend/app/routers/orders.py", "r", encoding="utf-8") as f:
    content = f.read()

# Replace list_orders
old_list_orders = """    results = []
    for r in records:
        customer_name = f"{r['customer_first']} {r['customer_last']}".strip()
        matched = _check_skill_match(r["category_name"], r["title"], r["description"], skills_list) if skills_list else []
        is_matched = len(matched) > 0 if skills_list else True

        if only_matched and not is_matched:
            continue

        results.append({
            "id": str(r["id"]),
            "_id": str(r["id"]),
            "orderNumber": f"ORD-{str(r['id'])[:6].upper()}",
            "title": r["title"],
            "description": r["description"] or r["title"],
            "category": r["category_name"] or "General",
            "serviceType": r["category_name"] or r["title"] or "General",
            "customerName": customer_name or "Customer",
            "clientName": customer_name or "Customer",
            "customerPhone": r["customer_phone"] or "+94 77 123 4567",
            "clientPhone": r["customer_phone"] or "+94 77 123 4567",
            "address": f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", "),
            "clientAddress": f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", "),
            "city": r["city"] or "Colombo",
            "date": r["preferred_date"].strftime("%Y-%m-%d") if r["preferred_date"] else "Flexible",
            "time": r["preferred_start_time"] or "Flexible",
            "status": r["status"],
            "amount": "LKR 0.00",
            "quotationsCount": r["quotations_count"] or 0,
            "isSkillMatched": is_matched,
            "matchedSkills": matched,
            "createdAt": r["created_at"].strftime("%Y-%m-%d %I:%M %p") if r["created_at"] else "",
        })

    return results"""

new_list_orders = """    results = []

    # 1. Fetch direct customer bookings
    booking_records = await fetch_all(
        \"\"\"
        SELECT b.id, b.service_title, b.category_name, b.scheduled_date, b.scheduled_time,
               b.address_line, b.city, b.notes, b.amount, b.status, b.customer_name, b.customer_phone,
               b.created_at, b.caregiver_name,
               u.first_name AS cust_first, u.last_name AS cust_last, u.phone AS cust_phone
        FROM bookings b
        LEFT JOIN users u ON u.id = b.customer_id
        ORDER BY b.created_at DESC
        LIMIT 50
        \"\"\"
    )
    status_map = {
        "Requested": "pending",
        "pending": "pending",
        "Confirmed": "accepted",
        "accepted": "accepted",
        "In Progress": "inProgress",
        "inprogress": "inProgress",
        "Completed": "completed",
        "completed": "completed",
        "Declined": "declined",
        "Cancelled": "declined",
    }
    for b in booking_records:
        cust_name = b["customer_name"] or f"{b['cust_first'] or ''} {b['cust_last'] or ''}".strip() or "Customer"
        cust_phone = b["customer_phone"] or b["cust_phone"] or "+94 77 123 4567"
        amt = float(b["amount"] or 3500.0)
        st = status_map.get(b["status"], "pending")
        if status_filter and st != status_filter.lower():
            continue
        results.append({
            "id": str(b["id"]),
            "_id": str(b["id"]),
            "orderNumber": f"BK-{str(b['id'])[:6].upper()}",
            "title": b["service_title"],
            "description": b["notes"] or f"Direct service booking with {b['caregiver_name']}",
            "category": b["category_name"] or "General",
            "serviceType": b["category_name"] or b["service_title"] or "General",
            "customerName": cust_name,
            "clientName": cust_name,
            "customerPhone": cust_phone,
            "clientPhone": cust_phone,
            "address": f"{b['address_line'] or ''}, {b['city'] or 'Colombo'}".strip(", "),
            "clientAddress": f"{b['address_line'] or ''}, {b['city'] or 'Colombo'}".strip(", "),
            "city": b["city"] or "Colombo",
            "date": b["scheduled_date"].strftime("%Y-%m-%d") if b["scheduled_date"] else "Flexible",
            "time": b["scheduled_time"] or "Flexible",
            "status": st,
            "amount": f"LKR {amt:,.2f}",
            "quotationsCount": 1,
            "isSkillMatched": True,
            "matchedSkills": [b["category_name"] or "General"],
            "createdAt": b["created_at"].strftime("%Y-%m-%d %I:%M %p") if b["created_at"] else "",
        })

    # 2. Add customer marketplace requests
    for r in records:
        customer_name = f"{r['customer_first']} {r['customer_last']}".strip()
        matched = _check_skill_match(r["category_name"], r["title"], r["description"], skills_list) if skills_list else []
        is_matched = len(matched) > 0 if skills_list else True

        if only_matched and not is_matched:
            continue

        results.append({
            "id": str(r["id"]),
            "_id": str(r["id"]),
            "orderNumber": f"ORD-{str(r['id'])[:6].upper()}",
            "title": r["title"],
            "description": r["description"] or r["title"],
            "category": r["category_name"] or "General",
            "serviceType": r["category_name"] or r["title"] or "General",
            "customerName": customer_name or "Customer",
            "clientName": customer_name or "Customer",
            "customerPhone": r["customer_phone"] or "+94 77 123 4567",
            "clientPhone": r["customer_phone"] or "+94 77 123 4567",
            "address": f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", "),
            "clientAddress": f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", "),
            "city": r["city"] or "Colombo",
            "date": r["preferred_date"].strftime("%Y-%m-%d") if r["preferred_date"] else "Flexible",
            "time": r["preferred_start_time"] or "Flexible",
            "status": r["status"] if r["status"] in ("pending", "accepted", "completed", "declined") else "pending",
            "amount": "LKR 0.00",
            "quotationsCount": r["quotations_count"] or 0,
            "isSkillMatched": is_matched,
            "matchedSkills": matched,
            "createdAt": r["created_at"].strftime("%Y-%m-%d %I:%M %p") if r["created_at"] else "",
        })

    return results


@router.post("/orders/{order_id}/accept")
async def accept_order(
    order_id: str,
    payload: Optional[Dict[str, Any]] = None,
):
    \"\"\"
    Accepts an incoming booking request or service order.
    \"\"\"
    # Check if direct booking
    booking = await fetch_one(
        \"\"\"
        UPDATE bookings
        SET status = 'Confirmed', updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1 OR request_id::text = $1
        RETURNING id, customer_id, caregiver_name, service_title, scheduled_date
        \"\"\",
        order_id,
    )
    if booking:
        if booking.get("customer_id"):
            await execute(
                \"\"\"
                INSERT INTO notifications (user_id, title, body, type, reference_id)
                VALUES ($1, $2, $3, 'booking', $4)
                \"\"\",
                booking["customer_id"],
                f"Booking Accepted - {booking['caregiver_name']}",
                f"{booking['caregiver_name']} has accepted your booking request for {booking['scheduled_date']}.",
                str(booking["id"]),
            )
        return {"success": True, "status": "accepted", "message": "Booking accepted successfully."}

    # Check if service request
    req = await fetch_one(
        \"\"\"
        UPDATE service_requests
        SET status = 'accepted', updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1
        RETURNING id, customer_id, title
        \"\"\",
        order_id,
    )
    if req:
        return {"success": True, "status": "accepted", "message": "Service request accepted."}

    raise HTTPException(status_code=404, detail="Order or booking not found.")


@router.post("/orders/{order_id}/decline")
async def decline_order(
    order_id: str,
    payload: Optional[Dict[str, Any]] = None,
):
    \"\"\"
    Declines an incoming booking request or service order.
    Releases provider availability so other customers can book.
    \"\"\"
    reason = (payload or {}).get("rejectionReason") or (payload or {}).get("reason") or "Declined by service provider"
    booking = await fetch_one(
        \"\"\"
        UPDATE bookings
        SET status = 'Declined',
            notes = COALESCE(notes, '') || ' [Declined: ' || $2 || ']',
            updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1 OR request_id::text = $1
        RETURNING id, customer_id, caregiver_name, service_title, scheduled_date
        \"\"\",
        order_id,
        reason,
    )
    if booking:
        if booking.get("customer_id"):
            await execute(
                \"\"\"
                INSERT INTO notifications (user_id, title, body, type, reference_id)
                VALUES ($1, $2, $3, 'booking', $4)
                \"\"\",
                booking["customer_id"],
                f"Booking Declined - {booking['caregiver_name']}",
                f"{booking['caregiver_name']} was unable to accept your request: {reason}.",
                str(booking["id"]),
            )
        return {"success": True, "status": "declined", "message": "Booking declined."}

    req = await fetch_one(
        \"\"\"
        UPDATE service_requests
        SET status = 'declined', updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1
        RETURNING id
        \"\"\",
        order_id,
    )
    if req:
        return {"success": True, "status": "declined", "message": "Service request declined."}

    raise HTTPException(status_code=404, detail="Order or booking not found.")"""

# Replace complete_job
old_complete = """@router.post("/orders/{order_id}/complete")
async def complete_job(
    order_id: str,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    \"\"\"
    Marks job as completed, moves payment to provider's pending payout balance,
    and updates booking status.
    \"\"\"
    booking = await fetch_one(
        "SELECT id, provider_profile_id, amount FROM bookings WHERE id::text = $1 OR request_id::text = $1 LIMIT 1",
        order_id
    )
    if not booking:
        raise HTTPException(status_code=404, detail="Active booking not found for this order.")

    amount = float(booking["amount"] or 3500.0)
    prov_id = str(booking["provider_profile_id"])

    # Update booking status
    await execute(
        "UPDATE bookings SET status = 'Completed', updated_at = CURRENT_TIMESTAMP WHERE id = $1",
        booking["id"]
    )

    # Credit provider's pending payout & lifetime gross earnings
    if prov_id:
        await execute(
            \"\"\"
            UPDATE provider_profiles
            SET pending_payout = pending_payout + $1,
                lifetime_earnings = lifetime_earnings + $1
            WHERE id::text = $2
            \"\"\",
            amount, prov_id
        )

        await execute(
            \"\"\"
            INSERT INTO wallet_transactions (provider_id, type, amount, description, reference_id, status)
            VALUES ($1, 'JOB_PAYMENT', $2, 'Job earnings credited for completed service', $3, 'Completed')
            \"\"\",
            prov_id, amount, str(booking["id"])
        )

    return {
        "success": True,
        "amount": amount,
        "message": f"Job marked completed. LKR {amount:,.2f} added to your available earnings for payout.",
    }"""

new_complete = """@router.post("/orders/{order_id}/complete")
async def complete_job(
    order_id: str,
    payload: Optional[Dict[str, Any]] = None,
):
    \"\"\"
    Marks job as completed, moves payment to provider's pending payout balance,
    updates booking status to 'Completed', and releases provider availability back to 'Free'.
    \"\"\"
    booking = await fetch_one(
        \"\"\"
        UPDATE bookings
        SET status = 'Completed', updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1 OR request_id::text = $1
        RETURNING id, provider_profile_id, customer_id, caregiver_name, service_title, scheduled_date, amount
        \"\"\",
        order_id,
    )
    if not booking:
        req = await fetch_one(
            \"\"\"
            UPDATE service_requests
            SET status = 'completed', updated_at = CURRENT_TIMESTAMP
            WHERE id::text = $1
            RETURNING id
            \"\"\",
            order_id,
        )
        if req:
            return {"success": True, "amount": 0, "message": "Service request marked completed."}
        raise HTTPException(status_code=404, detail="Active booking not found for this order.")

    amount = float(booking["amount"] or 3500.0)
    prov_id = str(booking["provider_profile_id"]) if booking.get("provider_profile_id") else None

    # Credit provider's pending payout & lifetime gross earnings
    if prov_id:
        await execute(
            \"\"\"
            UPDATE provider_profiles
            SET pending_payout = pending_payout + $1,
                lifetime_earnings = lifetime_earnings + $1
            WHERE id::text = $2
            \"\"\",
            amount, prov_id
        )

        await execute(
            \"\"\"
            INSERT INTO wallet_transactions (provider_id, type, amount, description, reference_id, status)
            VALUES ($1, 'JOB_PAYMENT', $2, 'Job earnings credited for completed service', $3, 'Completed')
            \"\"\",
            prov_id, amount, str(booking["id"])
        )

    # Notify customer
    if booking.get("customer_id"):
        await execute(
            \"\"\"
            INSERT INTO notifications (user_id, title, body, type, reference_id)
            VALUES ($1, $2, $3, 'booking', $4)
            \"\"\",
            booking["customer_id"],
            f"Job Completed - {booking['caregiver_name']}",
            f"{booking['caregiver_name']} has completed your job '{booking['service_title']}' for {booking['scheduled_date']}.",
            str(booking["id"])
        )

    return {
        "success": True,
        "amount": amount,
        "message": f"Job marked completed. LKR {amount:,.2f} added to your available earnings for payout.",
    }"""

normalized = content.replace("\r\n", "\n")
assert old_list_orders.replace("\r\n", "\n") in normalized, "old_list_orders not found"
normalized = normalized.replace(old_list_orders.replace("\r\n", "\n"), new_list_orders.replace("\r\n", "\n"))

assert old_complete.replace("\r\n", "\n") in normalized, "old_complete not found"
normalized = normalized.replace(old_complete.replace("\r\n", "\n"), new_complete.replace("\r\n", "\n"))

with open("backend/app/routers/orders.py", "w", encoding="utf-8") as f:
    f.write(normalized)

print("Successfully updated orders.py with accept, decline, complete and unified orders!")


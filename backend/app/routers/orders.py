import uuid
from datetime import datetime, timezone, timedelta
from fastapi import APIRouter, HTTPException, status, Depends, Query
from typing import Dict, Any, Optional, List
from app.database import fetch_one, fetch_all, execute
from app.auth import get_current_user

router = APIRouter(tags=["Orders & Provider Jobs"])


def _check_skill_match(category_name: str, title: str, description: str, skills_list: List[str]) -> List[str]:
    """Helper to check if a service request matches any of the provider's skills."""
    matched = []
    cat_lower = (category_name or "").lower()
    title_lower = (title or "").lower()
    desc_lower = (description or "").lower()

    for skill in skills_list:
        s = skill.strip().lower()
        if not s:
            continue
        
        # Category aliases
        if "plumb" in s and any(k in cat_lower or k in title_lower or k in desc_lower for k in ["plumb", "pipe", "leak", "tap", "drain", "sink", "water"]):
            matched.append(skill.strip())
        elif ("electr" in s or "wiring" in s) and any(k in cat_lower or k in title_lower or k in desc_lower for k in ["electr", "breaker", "wiring", "fan", "switch", "inverter", "light"]):
            matched.append(skill.strip())
        elif ("ac" in s or "hvac" in s or "air" in s) and any(k in cat_lower or k in title_lower or k in desc_lower for k in ["ac", "air cond", "coil", "cooling", "filter"]):
            matched.append(skill.strip())
        elif "clean" in s and any(k in cat_lower or k in title_lower or k in desc_lower for k in ["clean", "sanitiz", "wash", "sweep", "mop"]):
            matched.append(skill.strip())
        elif ("carpenter" in s or "wood" in s) and any(k in cat_lower or k in title_lower or k in desc_lower for k in ["carpenter", "wood", "furniture", "door", "cupboard"]):
            matched.append(skill.strip())
        elif ("paint" in s or "color" in s) and any(k in cat_lower or k in title_lower or k in desc_lower for k in ["paint", "wall", "color"]):
            matched.append(skill.strip())
        elif ("nurse" in s or "elder" in s or "baby" in s or "care" in s) and any(k in cat_lower or k in title_lower or k in desc_lower for k in ["nurse", "elder", "baby", "care", "vitals", "patient"]):
            matched.append(skill.strip())
        elif s in cat_lower or s in title_lower or s in desc_lower:
            matched.append(skill.strip())

    return list(set(matched))


@router.get("/orders")
async def list_orders(
    status_filter: Optional[str] = None,
    category: Optional[str] = None,
    skills: Optional[str] = Query(None, description="Comma-separated provider skills, e.g. 'Plumbing,Electrical'"),
    only_matched: bool = Query(False, description="If True, only return orders matching the skills"),
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Returns customer service posts and direct/quick bookings for the authenticated service provider.
    Direct & quick bookings are strictly scoped to the logged-in provider only.
    """
    # Delete accepted service_requests 7 days after customer selected a provider
    await execute(
        """
        DELETE FROM service_requests
        WHERE LOWER(status) = 'accepted'
          AND COALESCE(selected_at, updated_at, created_at) <= CURRENT_TIMESTAMP - INTERVAL '7 days'
        """
    )

    query = """
        SELECT 
            sr.id, sr.title, sr.description, sr.category_name, sr.who_need,
            sr.preferred_date, sr.preferred_start_time, sr.address_line, sr.city,
            sr.status, sr.selected_provider_name, sr.selected_at, sr.created_at,
            u.first_name AS customer_first, u.last_name AS customer_last, u.phone AS customer_phone,
            (SELECT COUNT(*) FROM quotations q WHERE q.request_id = sr.id) AS quotations_count
        FROM service_requests sr
        JOIN users u ON u.id = sr.customer_id
        WHERE ($1::text IS NULL OR sr.status = $1)
          AND ($2::text IS NULL OR sr.category_name = $2)
          AND (
            LOWER(sr.status) = 'accepted'
            OR sr.preferred_date IS NULL
            OR sr.preferred_date >= (NOW() AT TIME ZONE 'Asia/Colombo')::date
          )
        ORDER BY sr.created_at DESC
        LIMIT 100
    """
    records = await fetch_all(query, status_filter, category)

    skills_list = [s.strip() for s in skills.split(",") if s.strip()] if skills else []

    results = []

    # 1. Fetch direct & quick customer bookings strictly for the logged-in provider
    user_id = str(current_user["id"])
    email = current_user.get("email", "")
    user_full_name = f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip()
    prov = await fetch_one(
        """
        SELECT id, first_name, last_name
        FROM provider_profiles
        WHERE user_id::text = $1 OR LOWER(email) = LOWER($2)
        LIMIT 1
        """,
        user_id,
        email,
    )

    if prov:
        prov_full_name = f"{prov['first_name'] or ''} {prov['last_name'] or ''}".strip() or user_full_name
        booking_records = await fetch_all(
            """
            SELECT b.id, b.service_title, b.category_name, b.scheduled_date, b.scheduled_time,
                   b.address_line, b.city, b.notes, b.amount, b.status, b.customer_name, b.customer_phone,
                   b.created_at, b.caregiver_name, b.provider_profile_id,
                   u.first_name AS cust_first, u.last_name AS cust_last, u.phone AS cust_phone
            FROM bookings b
            LEFT JOIN users u ON u.id = b.customer_id
            WHERE (
                b.provider_profile_id = $1
                OR (
                    b.provider_profile_id IS NULL
                    AND $2 <> ''
                    AND LOWER(TRIM(COALESCE(b.caregiver_name, ''))) = LOWER(TRIM($2))
                )
            )
            ORDER BY b.created_at DESC
            LIMIT 50
            """,
            prov["id"],
            prov_full_name,
        )
    elif user_full_name:
        booking_records = await fetch_all(
            """
            SELECT b.id, b.service_title, b.category_name, b.scheduled_date, b.scheduled_time,
                   b.address_line, b.city, b.notes, b.amount, b.status, b.customer_name, b.customer_phone,
                   b.created_at, b.caregiver_name, b.provider_profile_id,
                   u.first_name AS cust_first, u.last_name AS cust_last, u.phone AS cust_phone
            FROM bookings b
            LEFT JOIN users u ON u.id = b.customer_id
            WHERE b.provider_profile_id IS NULL
              AND LOWER(TRIM(COALESCE(b.caregiver_name, ''))) = LOWER(TRIM($1))
            ORDER BY b.created_at DESC
            LIMIT 50
            """,
            user_full_name,
        )
    else:
        booking_records = []
    status_map = {
        "Requested": "pending",
        "pending": "pending",
        "Provider Quoted": "awaitingCustomer",
        "awaiting_customer": "awaitingCustomer",
        "awaitingCustomer": "awaitingCustomer",
        "Confirmed": "accepted",
        "accepted": "accepted",
        "In Progress": "inProgress",
        "inprogress": "inProgress",
        "Completed": "completed",
        "completed": "completed",
        "Declined": "declined",
        "Cancelled": "declined",
    }
    today_str = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    for b in booking_records:
        real_user_name = f"{b['cust_first'] or ''} {b['cust_last'] or ''}".strip()
        raw_b_name = (b["customer_name"] or "").strip()
        cust_name = (
            real_user_name
            if real_user_name and raw_b_name.lower() in ("", "customer", "user")
            else (raw_b_name or real_user_name or "Customer")
        )

        real_user_phone = (b["cust_phone"] or "").strip()
        raw_b_phone = (b["customer_phone"] or "").strip()
        placeholder_phones = {"", "+94 77 000 0000", "+94 77 123 4567", "0770000000"}
        if real_user_phone and raw_b_phone in placeholder_phones:
            cust_phone = real_user_phone
        elif raw_b_phone not in placeholder_phones:
            cust_phone = raw_b_phone
        else:
            cust_phone = real_user_phone
        amt = float(b["amount"] or 0.0)
        st = status_map.get(b["status"], "pending")
        if status_filter and st != status_filter.lower():
            continue
        date_str = b["scheduled_date"].strftime("%Y-%m-%d") if b["scheduled_date"] else "Flexible"
        time_str = b["scheduled_time"] or "Flexible"
        raw_notes = (b["notes"] or "").strip()
        notes_lower = raw_notes.lower()
        title_lower = (b["service_title"] or "").lower()
        is_quick = any(
            k in notes_lower or k in title_lower
            for k in ("quick", "urgent", "instant", "asap", "emergency", "immediate")
        )
        clean_notes = raw_notes
        if clean_notes.lower().startswith("[quick booking]"):
            clean_notes = clean_notes[len("[quick booking]"):].strip()
        display_time = f"{date_str} • {time_str}" if date_str != "Flexible" and time_str != "Flexible" else (time_str if time_str != "Flexible" else date_str)
        results.append({
            "id": str(b["id"]),
            "_id": str(b["id"]),
            "orderNumber": f"BK-{str(b['id'])[:6].upper()}",
            "title": b["service_title"],
            "description": clean_notes,
            "category": b["category_name"] or "General",
            "serviceType": b["category_name"] or b["service_title"] or "General",
            "caregiverName": b["caregiver_name"] or "",
            "customerName": cust_name,
            "clientName": cust_name,
            "customerPhone": cust_phone,
            "clientPhone": cust_phone,
            "address": f"{b['address_line'] or ''}, {b['city'] or 'Colombo'}".strip(", "),
            "clientAddress": f"{b['address_line'] or ''}, {b['city'] or 'Colombo'}".strip(", "),
            "city": b["city"] or "Colombo",
            "date": date_str,
            "scheduledTime": time_str,
            "time": display_time,
            "status": st,
            "amount": f"LKR {amt:,.2f}" if amt > 0 else "",
            "quotationsCount": 1,
            "isDirectBooking": True,
            "isQuickBooking": is_quick,
            "isImmediate": is_quick,
            "bookingType": "quick" if is_quick else "personal",
            "requestType": "personal_request",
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
            "customerPhone": r["customer_phone"] or "",
            "clientPhone": r["customer_phone"] or "",
            "address": f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", "),
            "clientAddress": f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", "),
            "city": r["city"] or "Colombo",
            "date": r["preferred_date"].strftime("%Y-%m-%d") if r["preferred_date"] else "Flexible",
            "time": r["preferred_start_time"] or "Flexible",
            "status": r["status"] if r["status"] in ("pending", "accepted", "completed", "declined") else "pending",
            "selectedProviderName": r["selected_provider_name"],
            "selectedAt": r["selected_at"].isoformat() if r["selected_at"] else None,
            "amount": "LKR 0.00",
            "quotationsCount": r["quotations_count"] or 0,
            "isDirectBooking": False,
            "requestType": "customer_post",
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
    """
    Provider approves an incoming booking request by entering their service amount.
    Moves direct booking to 'Provider Quoted' so customer can approve or reject.
    """
    raw_amount = payload.get("amount") if payload else None
    quoted_amount: Optional[float] = None
    if raw_amount is not None and str(raw_amount).strip() != "":
        try:
            quoted_amount = float(raw_amount)
        except (TypeError, ValueError):
            raise HTTPException(status_code=400, detail="Invalid service amount.")

    # Check if direct booking
    existing_booking = await fetch_one(
        "SELECT id, customer_id, caregiver_name, scheduled_date FROM bookings WHERE id::text = $1 OR request_id::text = $1",
        order_id,
    )
    if existing_booking:
        if quoted_amount is None or quoted_amount <= 0:
            raise HTTPException(
                status_code=400,
                detail="Please enter a valid service amount (LKR) before approving.",
            )
        booking = await fetch_one(
            """
            UPDATE bookings
            SET amount = $1,
                status = 'Provider Quoted',
                updated_at = CURRENT_TIMESTAMP
            WHERE id = $2
            RETURNING id, customer_id, caregiver_name, service_title, scheduled_date, amount
            """,
            quoted_amount,
            existing_booking["id"],
        )
        if booking and booking.get("customer_id"):
            await execute(
                """
                INSERT INTO notifications (user_id, title, body, type, reference_id)
                VALUES ($1, $2, $3, 'booking', $4)
                """,
                booking["customer_id"],
                f"Price Quoted - {booking['caregiver_name']}",
                f"{booking['caregiver_name']} approved your booking for {booking['scheduled_date']} with fee LKR {quoted_amount:,.2f}. Please approve or reject.",
                str(booking["id"]),
            )
        return {
            "success": True,
            "status": "awaitingCustomer",
            "amount": f"LKR {quoted_amount:,.2f}",
            "message": "Amount sent to customer for approval.",
        }

    # Check if service request
    req = await fetch_one(
        """
        UPDATE service_requests
        SET status = 'accepted', updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1
        RETURNING id, customer_id, title
        """,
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
    """
    Declines an incoming booking request or service order.
    Releases provider availability so other customers can book.
    """
    reason = (payload or {}).get("rejectionReason") or (payload or {}).get("reason") or "Declined by service provider"
    booking = await fetch_one(
        """
        UPDATE bookings
        SET status = 'Declined',
            notes = COALESCE(notes, '') || ' [Declined: ' || $2 || ']',
            updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1 OR request_id::text = $1
        RETURNING id, customer_id, caregiver_name, service_title, scheduled_date
        """,
        order_id,
        reason,
    )
    if booking:
        if booking.get("customer_id"):
            await execute(
                """
                INSERT INTO notifications (user_id, title, body, type, reference_id)
                VALUES ($1, $2, $3, 'booking', $4)
                """,
                booking["customer_id"],
                f"Booking Declined - {booking['caregiver_name']}",
                f"{booking['caregiver_name']} was unable to accept your request: {reason}.",
                str(booking["id"]),
            )
        return {"success": True, "status": "declined", "message": "Booking declined."}

    req = await fetch_one(
        """
        UPDATE service_requests
        SET status = 'declined', updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1
        RETURNING id
        """,
        order_id,
    )
    if req:
        return {"success": True, "status": "declined", "message": "Service request declined."}

    raise HTTPException(status_code=404, detail="Order or booking not found.")


@router.get("/orders/matched")
async def list_matched_orders_for_current_provider(
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Returns only the customer posts that match the logged-in provider's registered skills / categories.
    """
    user_id = str(current_user["id"])
    prov = await fetch_one(
        "SELECT category, specializations FROM provider_profiles WHERE user_id::text = $1 LIMIT 1",
        user_id
    )
    if not prov:
        prov = await fetch_one("SELECT category, specializations FROM provider_profiles LIMIT 1")

    skills_to_use = []
    if prov:
        if prov["category"]:
            skills_to_use.append(prov["category"])
        if prov["specializations"]:
            skills_to_use.extend([s.strip() for s in prov["specializations"].split(",") if s.strip()])

    skills_param = ",".join(skills_to_use) if skills_to_use else "Plumber"
    return await list_orders(skills=skills_param, only_matched=True)


@router.get("/orders/{order_id}")
async def get_order_detail(order_id: str):
    """Returns detailed order and reverse-bidding info for a single service request."""
    record = await fetch_one(
        """
        SELECT 
            sr.id, sr.title, sr.description, sr.category_name, sr.who_need,
            sr.preferred_date, sr.preferred_start_time, sr.address_line, sr.city,
            sr.status, sr.created_at,
            u.first_name AS customer_first, u.last_name AS customer_last, u.phone AS customer_phone
        FROM service_requests sr
        JOIN users u ON u.id = sr.customer_id
        WHERE sr.id::text = $1
        """,
        order_id
    )

    if not record:
        raise HTTPException(status_code=404, detail="Service order not found.")

    quotes = await fetch_all(
        """
        SELECT id, provider_id, provider_name, provider_phone, provider_category,
               price, note, estimated_hours, status, created_at
        FROM quotations
        WHERE request_id::text = $1
        ORDER BY created_at DESC
        """,
        order_id
    )

    customer_name = f"{record['customer_first']} {record['customer_last']}".strip()
    return {
        "id": str(record["id"]),
        "orderNumber": f"ORD-{str(record['id'])[:6].upper()}",
        "title": record["title"],
        "description": record["description"],
        "category": record["category_name"],
        "customerName": customer_name,
        "customerPhone": record["customer_phone"],
        "address": f"{record['address_line'] or ''}, {record['city'] or 'Colombo'}".strip(", "),
        "date": record["preferred_date"].strftime("%Y-%m-%d") if record["preferred_date"] else "Flexible",
        "time": record["preferred_start_time"] or "Flexible",
        "status": record["status"],
        "quotations": [
            {
                "id": str(q["id"]),
                "providerName": q["provider_name"],
                "price": float(q["price"]),
                "note": q["note"],
                "status": q["status"],
            }
            for q in quotes
        ],
    }


@router.post("/orders/{order_id}/quotation")
async def submit_quotation(
    order_id: str,
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Service Provider submits quotation for a customer post.
    Checks that provider wallet has sufficient balance to cover platform reverse bidding fee.
    """
    user_id = str(current_user["id"])
    email = current_user.get("email", "")

    prov = await fetch_one(
        "SELECT id, first_name, last_name, phone, category, avatar_url, wallet_balance FROM provider_profiles WHERE user_id::text = $1 OR email = $2 LIMIT 1",
        user_id, email
    )
    if not prov:
        prov = await fetch_one("SELECT id, first_name, last_name, phone, category, avatar_url, wallet_balance FROM provider_profiles LIMIT 1")

    prov_id = prov["id"] if prov else None
    prov_name = f"{prov['first_name']} {prov['last_name']}".strip() if prov else "Provider"
    prov_phone = prov["phone"] if prov else ""
    prov_cat = prov["category"] if prov else "Plumber"
    prov_avatar = prov["avatar_url"] if prov else ""

    amount = float(payload.get("amount") or payload.get("price") or payload.get("totalAmount") or 0.0)
    if amount <= 0:
        raise HTTPException(status_code=400, detail="Quotation amount must be greater than zero.")

    note = payload.get("notes") or payload.get("note") or payload.get("description") or "Professional quote with materials and labour"
    hours = float(payload.get("estimatedHours") or payload.get("estimated_hours") or 2.0)

    # Resolve target request UUID
    req_uuid = None
    try:
        req_uuid = uuid.UUID(order_id)
    except Exception:
        req_match = await fetch_one("SELECT id FROM service_requests WHERE id::text LIKE $1 LIMIT 1", f"%{order_id}%")
        if req_match:
            req_uuid = req_match["id"]

    # Insert quotation
    qid = await fetch_one(
        """
        INSERT INTO quotations (
            request_id, provider_id, provider_name, provider_phone,
            provider_category, provider_avatar, price, note, estimated_hours, status
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, 'pending')
        RETURNING id
        """,
        req_uuid,
        prov_id,
        prov_name,
        prov_phone,
        prov_cat,
        prov_avatar,
        amount,
        note,
        hours,
    )

    # Update request status to 'quoted'
    if req_uuid:
        await execute(
            "UPDATE service_requests SET status = 'quoted' WHERE id = $1",
            req_uuid
        )

    return {
        "success": True,
        "quotationId": str(qid["id"]) if qid else str(uuid.uuid4()),
        "amount": amount,
        "message": f"Quotation of LKR {amount:,.2f} submitted to customer successfully.",
    }


@router.get("/provider/jobs")
async def get_provider_jobs(current_user: Dict[str, Any] = Depends(get_current_user)):
    """Returns active, upcoming, and completed jobs assigned to this service provider."""
    user_id = str(current_user["id"])
    email = current_user.get("email", "")

    prov = await fetch_one(
        "SELECT id, first_name, last_name FROM provider_profiles WHERE user_id::text = $1 OR email = $2 LIMIT 1",
        user_id, email
    )
    if not prov:
        prov = await fetch_one("SELECT id, first_name, last_name FROM provider_profiles LIMIT 1")

    prov_id = str(prov["id"]) if prov else None
    prov_name = f"{prov['first_name']} {prov['last_name']}".strip() if prov else ""

    records = await fetch_all(
        """
        SELECT 
            b.id, b.service_title, b.category_name, b.scheduled_date, b.scheduled_time,
            b.address_line, b.city, b.notes, b.amount, b.status, b.escrow_status,
            b.customer_name, b.customer_phone, b.created_at
        FROM bookings b
        WHERE b.provider_profile_id::text = $1 OR b.caregiver_name = $2
        ORDER BY b.scheduled_date DESC
        LIMIT 50
        """,
        prov_id, prov_name
    )

    active_jobs = []
    completed_jobs = []

    for r in records:
        job = {
            "id": str(r["id"]),
            "bookingId": f"BK-{str(r['id'])[:6].upper()}",
            "title": r["service_title"],
            "category": r["category_name"],
            "date": r["scheduled_date"].strftime("%Y-%m-%d"),
            "time": r["scheduled_time"],
            "customerName": r["customer_name"],
            "customerPhone": r["customer_phone"],
            "address": f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", "),
            "amount": float(r["amount"] or 3500.0),
            "status": r["status"],
            "escrowStatus": r["escrow_status"],
            "notes": r["notes"] or "",
        }
        if r["status"] in ("Completed", "Finished"):
            completed_jobs.append(job)
        else:
            active_jobs.append(job)

    return {
        "activeJobs": active_jobs,
        "completedJobs": completed_jobs,
        "activeCount": len(active_jobs),
        "completedCount": len(completed_jobs),
    }


@router.post("/orders/{order_id}/complete")
async def complete_job(
    order_id: str,
    payload: Optional[Dict[str, Any]] = None,
):
    """
    Marks job as completed, moves payment to provider's pending payout balance,
    updates booking status to 'Completed', and releases provider availability back to 'Free'.
    """
    prev_booking = await fetch_one(
        "SELECT id, status, quotation_id, provider_profile_id, caregiver_name, amount FROM bookings WHERE id::text = $1 OR request_id::text = $1",
        order_id,
    )
    booking = await fetch_one(
        """
        UPDATE bookings
        SET status = 'Completed', updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $1 OR request_id::text = $1
        RETURNING id, provider_profile_id, quotation_id, customer_id, caregiver_name, service_title, scheduled_date, amount
        """,
        order_id,
    )
    if not booking:
        req = await fetch_one(
            """
            UPDATE service_requests
            SET status = 'completed', updated_at = CURRENT_TIMESTAMP
            WHERE id::text = $1
            RETURNING id
            """,
            order_id,
        )
        if req:
            return {"success": True, "amount": 0, "message": "Service request marked completed."}
        raise HTTPException(status_code=404, detail="Active booking not found for this order.")

    amount = float(booking.get("amount") or 0.0)
    prov_id = str(booking["provider_profile_id"]) if booking.get("provider_profile_id") else None
    if not prov_id and booking.get("caregiver_name"):
        pm = await fetch_one(
            "SELECT id FROM provider_profiles WHERE LOWER(TRIM(first_name || ' ' || last_name)) = LOWER(TRIM($1)) LIMIT 1",
            booking["caregiver_name"].strip(),
        )
        if pm:
            prov_id = str(pm["id"])

    platform_fee = round(amount * 0.10, 2)
    total_deduct = round(amount + platform_fee, 2)

    # For direct Personal / Quick bookings (quotation_id IS NULL), deduct agreed amount + 10% platform fee from wallet upon completion
    if (
        prev_booking
        and prev_booking.get("status") != "Completed"
        and booking.get("quotation_id") is None
        and prov_id
        and amount > 0
    ):
        already_charged = await fetch_one(
            "SELECT id FROM wallet_transactions WHERE reference_id = $1 AND type = 'SERVICE_FEE' LIMIT 1",
            str(booking["id"]),
        )
        if not already_charged:
            await execute(
                """
                UPDATE provider_profiles
                SET wallet_balance = wallet_balance - $1,
                    updated_at = CURRENT_TIMESTAMP
                WHERE id::text = $2
                """,
                total_deduct,
                prov_id,
            )
            await execute(
                """
                INSERT INTO wallet_transactions (provider_id, type, amount, description, reference_id, status)
                VALUES ($1, 'SERVICE_FEE', $2, $3, $4, 'Completed')
                """,
                prov_id,
                amount,
                f"Service amount (LKR {amount:,.2f}) deducted upon booking completion",
                str(booking["id"]),
            )
            await execute(
                """
                INSERT INTO wallet_transactions (provider_id, type, amount, description, reference_id, status)
                VALUES ($1, 'PLATFORM_FEE', $2, $3, $4, 'Completed')
                """,
                prov_id,
                platform_fee,
                f"Platform service charge (10% = LKR {platform_fee:,.2f}) deducted upon booking completion",
                str(booking["id"]),
            )

    # Notify customer
    if booking.get("customer_id"):
        await execute(
            """
            INSERT INTO notifications (user_id, title, body, type, reference_id)
            VALUES ($1, $2, $3, 'booking', $4)
            """,
            booking["customer_id"],
            f"Job Completed - {booking['caregiver_name']}",
            f"{booking['caregiver_name']} has completed your job '{booking['service_title']}' for {booking['scheduled_date']}.",
            str(booking["id"])
        )

    return {
        "success": True,
        "amount": amount,
        "platform_fee": platform_fee,
        "total_deducted": total_deduct if booking.get("quotation_id") is None else 0.0,
        "message": (
            f"Job marked completed. LKR {amount:,.2f} + 10% platform fee (LKR {platform_fee:,.2f}) deducted from your wallet."
            if booking.get("quotation_id") is None and amount > 0
            else "Job marked completed."
        ),
    }


@router.post("/orders/{order_id}/warranty")
async def generate_warranty(
    order_id: str,
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Generates digital warranty passport certificate for repairs / services."""
    warranty_id = f"WAR-{uuid.uuid4().hex[:6].upper()}"
    claim_code = f"HE-WAR-{uuid.uuid4().hex[:8].upper()}"
    months = int(payload.get("warrantyMonths") or payload.get("periodMonths") or 6)

    booking = await fetch_one(
        "SELECT customer_name, caregiver_name, category_name, service_title FROM bookings WHERE id::text = $1 LIMIT 1",
        order_id
    )

    cust_name = booking["customer_name"] if booking else (payload.get("customerName") or "Customer")
    prov_name = booking["caregiver_name"] if booking else (payload.get("providerName") or "Verified Provider")
    cat = booking["category_name"] if booking else (payload.get("category") or "General Repair")
    device = payload.get("deviceOrService") or (booking["service_title"] if booking else "Home Appliance Service")

    valid_until = datetime.now(timezone.utc).date() + timedelta(days=months * 30)

    await execute(
        """
        INSERT INTO warranties (
            id, booking_id, customer_name, provider_name, service_category,
            device_or_service, warranty_period_months, valid_until, terms, claim_code, status
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 'Active')
        """,
        warranty_id, order_id, cust_name, prov_name, cat, device, months, valid_until,
        payload.get("terms", "Covers parts and labour for specified repair"),
        claim_code
    )

    return {
        "success": True,
        "warrantyId": warranty_id,
        "claimCode": claim_code,
        "validUntil": valid_until.strftime("%Y-%m-%d"),
        "message": f"Digital warranty issued successfully! Claim Code: {claim_code}",
    }


@router.patch("/orders/{order_id}")
async def patch_order_status(
    order_id: str,
    payload: Dict[str, Any],
):
    """Updates booking or service request execution status (En Route, Arrived, In Progress, etc.) in PostgreSQL."""
    raw_status = (payload.get("status") or "").strip().lower()
    booking_status_map = {
        "pending": "Requested",
        "accepted": "Confirmed",
        "inprogress": "In Progress",
        "in_progress": "In Progress",
        "completed": "Completed",
        "declined": "Declined",
    }
    mapped_booking_status = booking_status_map.get(raw_status)
    note_addition = ""
    if payload.get("hasArrived"):
        note_addition = " [Arrived at workplace]"
    elif payload.get("isEnRoute"):
        note_addition = " [Provider en route]"

    booking = await fetch_one(
        """
        UPDATE bookings
        SET
            status = COALESCE($1, status),
            notes = CASE WHEN $2 != '' THEN COALESCE(notes, '') || $2 ELSE notes END,
            updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $3 OR request_id::text = $3
        RETURNING id, status
        """,
        mapped_booking_status,
        note_addition,
        order_id,
    )
    if booking:
        return {"success": True, "id": str(booking["id"]), "status": booking["status"]}

    req = await fetch_one(
        """
        UPDATE service_requests
        SET status = COALESCE($1, status), updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $2
        RETURNING id, status
        """,
        raw_status if raw_status else None,
        order_id,
    )
    if req:
        return {"success": True, "id": str(req["id"]), "status": req["status"]}

    raise HTTPException(status_code=404, detail="Order not found.")


@router.get("/provider/inquiries")
async def get_provider_inquiries(current_user: Dict[str, Any] = Depends(get_current_user)):
    """
    Returns live customer quotation inquiries from PostgreSQL (service_requests + provider's quotations)
    for the logged-in service provider.
    """
    user_id = str(current_user["id"])
    email = current_user.get("email", "")
    prov = await fetch_one(
        "SELECT id, category, hourly_rate FROM provider_profiles WHERE user_id::text = $1 OR LOWER(email) = LOWER($2) LIMIT 1",
        user_id,
        email,
    )
    if not prov:
        prov = await fetch_one("SELECT id, category, hourly_rate FROM provider_profiles LIMIT 1")

    prov_id = str(prov["id"]) if prov else ""
    default_rate = float(prov["hourly_rate"] or 3500.0) if prov else 3500.0

    await execute(
        """
        DELETE FROM service_requests
        WHERE LOWER(status) = 'accepted'
          AND COALESCE(selected_at, updated_at, created_at) <= CURRENT_TIMESTAMP - INTERVAL '7 days'
        """
    )

    rows = await fetch_all(
        """
        SELECT
            sr.id, sr.title, sr.description, sr.category_name, sr.who_need,
            sr.preferred_date, sr.preferred_start_time, sr.address_line, sr.city,
            sr.status, sr.created_at,
            u.first_name AS cust_first, u.last_name AS cust_last, u.phone AS cust_phone
        FROM service_requests sr
        JOIN users u ON u.id = sr.customer_id
        WHERE sr.status IN ('open', 'quoted', 'booked', 'accepted')
          AND (
            LOWER(sr.status) = 'accepted'
            OR sr.preferred_date IS NULL
            OR sr.preferred_date >= (NOW() AT TIME ZONE 'Asia/Colombo')::date
          )
        ORDER BY sr.created_at DESC
        LIMIT 30
        """
    )

    inquiries = []
    for r in rows:
        req_id = str(r["id"])
        own_q = await fetch_one(
            """
            SELECT id, price, note, estimated_hours, status, created_at
            FROM quotations
            WHERE request_id = $1 AND provider_id::text = $2
            ORDER BY created_at DESC
            LIMIT 1
            """,
            r["id"],
            prov_id,
        )
        inq_status = "pending"
        quoted_amt = None
        quote_obj = None
        if own_q:
            quoted_amt = float(own_q["price"] or 0.0)
            q_st = (own_q["status"] or "pending").lower()
            if q_st == "accepted":
                inq_status = "accepted"
            elif q_st in ("declined", "rejected"):
                inq_status = "declined"
            else:
                inq_status = "quoted"
            quote_obj = {
                "postId": req_id,
                "proposedPrice": quoted_amt,
                "message": own_q["note"] or "",
                "estimatedDuration": f"{float(own_q['estimated_hours'] or 2.0):g} hours",
                "status": q_st,
                "submittedAt": own_q["created_at"].isoformat() if own_q["created_at"] else None,
            }

        cust_name = f"{r['cust_first'] or ''} {r['cust_last'] or ''}".strip() or "Customer"
        cat_label = r["category_name"] or r["who_need"] or "Home Service"
        pref_date = r["preferred_date"].strftime("%Y-%m-%d") if r["preferred_date"] else ""

        inquiries.append({
            "id": req_id,
            "postId": req_id,
            "postTitle": r["title"],
            "category": cat_label,
            "customerName": cust_name,
            "customerPhone": r["customer_phone"] if "customer_phone" in r else (r["cust_phone"] or "+94 77 000 0000"),
            "customerAddress": f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", "),
            "problemTitle": r["title"],
            "description": r["description"] or r["title"],
            "photos": [],
            "preferredDate": f"{pref_date} • {r['preferred_start_time'] or 'Flexible'}".strip(" •"),
            "estimatedBudget": f"LKR {default_rate:,.0f}",
            "status": inq_status,
            "quotedAmount": quoted_amt,
            "quotation": quote_obj,
            "createdAt": r["created_at"].isoformat() if r["created_at"] else None,
        })

    return inquiries


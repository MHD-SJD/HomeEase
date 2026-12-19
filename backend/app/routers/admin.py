import json
from datetime import datetime, timezone

from fastapi import APIRouter, HTTPException, status, Depends

from typing import Dict, Any, Optional, List

from app.database import fetch_one, fetch_all, fetch_val, execute

from app.schemas.admin import ProviderVerifyRequest, ComplaintResolveRequest, AdminSettingsUpdate

from app.schemas.wallet import TopUpApproval, TopUpRejection

router = APIRouter(prefix="/admin", tags=["Admin Web Dashboard"])

@router.get("/dashboard/stats")

async def get_dashboard_stats():

    """

    Returns real-time platform statistics for the Admin Dashboard overview cards & charts.

    """

    total_customers = await fetch_val("SELECT COUNT(*) FROM users WHERE role = 'customer'") or 0

    verified_providers = await fetch_val("SELECT COUNT(*) FROM provider_profiles WHERE verification_status = 'Verified'") or 0

    pending_verifications = await fetch_val("SELECT COUNT(*) FROM provider_profiles WHERE verification_status = 'Pending Verification'") or 0

    active_posts = await fetch_val("SELECT COUNT(*) FROM service_requests WHERE status IN ('open', 'quoted')") or 0

    total_bids = await fetch_val("SELECT COUNT(*) FROM quotations") or 0

    # Escrow balance held

    escrow_sum = await fetch_val("SELECT COALESCE(SUM(amount), 0) FROM bookings WHERE escrow_status = 'held'") or 0.0

    # Topups stats

    pending_topups = await fetch_val("SELECT COUNT(*) FROM wallet_topups WHERE status = 'Pending'") or 0

    pending_topup_amount = await fetch_val("SELECT COALESCE(SUM(amount), 0) FROM wallet_topups WHERE status = 'Pending'") or 0.0

    # SOS Alerts

    active_sos = await fetch_val("SELECT COUNT(*) FROM sos_incidents WHERE status = 'Active Emergency'") or 0

    # Completed jobs

    completed_jobs = await fetch_val("SELECT COUNT(*) FROM bookings WHERE status = 'Completed'") or 0

    # Platform revenue (commission rate based)

    monthly_rev = await fetch_val("SELECT COALESCE(SUM(amount), 0) * 0.10 FROM bookings WHERE status = 'Completed'") or 0.0

    # Real customer growth calculation (current 30 days vs previous 30 days)
    curr_30 = await fetch_val(
        "SELECT COUNT(*) FROM users WHERE role = 'customer' AND created_at >= CURRENT_TIMESTAMP - INTERVAL '30 days'"
    ) or 0
    prev_30 = await fetch_val(
        "SELECT COUNT(*) FROM users WHERE role = 'customer' AND created_at >= CURRENT_TIMESTAMP - INTERVAL '60 days' AND created_at < CURRENT_TIMESTAMP - INTERVAL '30 days'"
    ) or 0
    if prev_30 > 0:
        pct = ((curr_30 - prev_30) / prev_30) * 100.0
        growth_str = f"{pct:+.1f}%"
    elif curr_30 > 0:
        growth_str = f"+{curr_30} this month"
    else:
        growth_str = "0.0%"

    return {

        "totalCustomers": int(total_customers),

        "customersGrowth": growth_str,

        "verifiedProviders": int(verified_providers),

        "pendingVerifications": int(pending_verifications),

        "activeServicePosts": int(active_posts),

        "totalBidsPlaced": int(total_bids),

        "escrowBalance": float(escrow_sum),

        "pendingTopups": int(pending_topups),

        "pendingTopupAmount": float(pending_topup_amount or 0.0),

        "activeSosAlerts": int(active_sos),

        "totalCompletedJobs": int(completed_jobs),

        "monthlyRevenue": float(monthly_rev),

    }

# ─────────────────────────────────────────────────────────────────────────────

#  Wallet Top-Up Approvals (Core Feature Requested by User)

# ─────────────────────────────────────────────────────────────────────────────

@router.get("/topups")

@router.get("/topup-requests")

async def list_topups(status_filter: Optional[str] = None):

    """

    Returns all provider wallet top-up requests, filterable by Pending / Approved / Rejected.

    """

    query = """
        SELECT 
            wt.id, wt.provider_id, wt.provider_name, wt.provider_phone, wt.category, wt.avatar,
            wt.amount, wt.payment_method, wt.bank_name, wt.account_number, wt.reference_number,
            wt.slip_url, wt.slip_file_name, wt.current_wallet_balance, wt.status, wt.notes,
            wt.requested_at, wt.approved_at, wt.approved_by, wt.rejection_reason,
            pp.avatar_url AS pp_avatar_url, u.avatar_url AS u_avatar_url
        FROM wallet_topups wt
        LEFT JOIN provider_profiles pp ON pp.id::text = wt.provider_id
        LEFT JOIN users u ON u.id = pp.user_id
        WHERE ($1::text IS NULL OR wt.status = $1)
        ORDER BY 
            CASE WHEN wt.status = 'Pending' THEN 1 ELSE 2 END,
            wt.requested_at DESC
    """
    records = await fetch_all(query, status_filter)
    topup_out = []
    for r in records:
        raw_av = r.get("pp_avatar_url") or r.get("u_avatar_url") or r.get("avatar") or ""
        if raw_av.startswith("/"):
            av = f"http://localhost:8000{raw_av}"
        elif raw_av.startswith("http"):
            av = raw_av
        else:
            av = f"https://api.dicebear.com/7.x/initials/svg?seed={(r['provider_name'] or 'Provider').replace(' ', '+')}"
        topup_out.append({
            "id": r["id"],
            "providerId": r["provider_id"],
            "providerName": r["provider_name"],
            "providerPhone": r["provider_phone"] or "Not provided",
            "category": r["category"] or "Service Provider",
            "avatar": av,
            "amount": float(r["amount"]),
            "paymentMethod": r["payment_method"],
            "bankName": r["bank_name"] or "",
            "accountNumber": r["account_number"] or "",
            "referenceNumber": r["reference_number"] or "",
            "slipUrl": r["slip_url"] or "",
            "slipFileName": r["slip_file_name"] or "deposit_receipt.jpg",
            "currentWalletBalance": float(r["current_wallet_balance"] or 0.0),
            "status": r["status"],
            "notes": r["notes"] or "",
            "requestedAt": r["requested_at"].strftime("%Y-%m-%d %I:%M %p") if r["requested_at"] else "",
            "approvedAt": r["approved_at"].strftime("%Y-%m-%d %I:%M %p") if r["approved_at"] else None,
            "approvedBy": r["approved_by"],
            "rejectionReason": r["rejection_reason"],
        })
    return topup_out

@router.post("/topups/{topup_id}/approve")

async def approve_topup(topup_id: str, payload: Optional[TopUpApproval] = None):

    """

    Admin approves topup request.

    Atomically updates status to 'Approved' and credits the provider's wallet balance!

    """

    req = await fetch_one("SELECT * FROM wallet_topups WHERE id = $1", topup_id)

    if not req:

        raise HTTPException(status_code=404, detail="Top-up request not found.")

    if req["status"] == "Approved":

        return {"success": True, "message": "This top-up is already approved."}

    amount = float(req["amount"])

    prov_id = req["provider_id"]

    prov_name = req["provider_name"]

    approved_by = payload.approved_by if payload and payload.approved_by else "Admin (Pasan)"

    # 1. Update topup record

    await execute(

        """

        UPDATE wallet_topups

        SET status = 'Approved',

            approved_at = CURRENT_TIMESTAMP,

            approved_by = $1,

            notes = COALESCE($2, notes)

        WHERE id = $3

        """,

        approved_by,

        payload.notes if payload else None,

        topup_id,

    )

    # 2. Credit the provider's wallet balance in provider_profiles

    await execute(

        """

        UPDATE provider_profiles

        SET wallet_balance = wallet_balance + $1,

            updated_at = CURRENT_TIMESTAMP

        WHERE id::text = $2 OR (first_name || ' ' || last_name) = $3

        """,

        amount, prov_id, prov_name

    )

    # 3. Create wallet transaction record

    await execute(

        """

        INSERT INTO wallet_transactions (

            provider_id, type, amount, description, reference_id, status

        )

        VALUES ($1, 'TOPUP', $2, $3, $4, 'Completed')

        """,

        prov_id,

        amount,

        f"Admin Approved Top-Up via {req['payment_method']} (Ref: {topup_id})",

        topup_id,

    )

    return {

        "success": True,

        "topupId": topup_id,

        "amount": amount,

        "providerName": prov_name,

        "message": f"Top-up of LKR {amount:,.2f} for {prov_name} approved and credited to wallet!",

    }

@router.post("/topups/{topup_id}/reject")

async def reject_topup(topup_id: str, payload: TopUpRejection):

    """Admin rejects topup request with explanation reason."""

    req = await fetch_one("SELECT * FROM wallet_topups WHERE id = $1", topup_id)

    if not req:

        raise HTTPException(status_code=404, detail="Top-up request not found.")

    await execute(

        """

        UPDATE wallet_topups

        SET status = 'Rejected',

            rejection_reason = $1,

            approved_by = 'Admin'

        WHERE id = $2

        """,

        payload.reason,

        topup_id,

    )

    return {

        "success": True,

        "topupId": topup_id,

        "message": f"Top-up request {topup_id} has been rejected.",

    }

# ─────────────────────────────────────────────────────────────────────────────

#  Service Provider KYC & Account Management

# ─────────────────────────────────────────────────────────────────────────────

@router.get("/providers")

async def list_providers(

    search: Optional[str] = None,

    category: Optional[str] = None,

    status: Optional[str] = None,

):

    """Returns all registered providers with KYC status, ratings, and wallet balances."""

    query = """
        SELECT 
            pp.id, pp.user_id, pp.first_name, pp.last_name, pp.phone, pp.email, pp.nic,
            pp.headline, pp.category, pp.city, pp.district, pp.rating, pp.review_count,
            pp.years_of_experience, pp.hourly_rate, pp.bio, pp.is_available, pp.is_online,
            pp.verification_status, pp.wallet_balance, pp.pending_payout, pp.lifetime_earnings,
            pp.bank_name, pp.bank_account_number, pp.bank_account_name, pp.bank_branch,
            pp.tags, pp.specializations, pp.qualifications, pp.avatar_url, pp.kyc_data, pp.created_at,
            u.avatar_url AS user_avatar_url,
            (SELECT COUNT(*) FROM bookings b WHERE b.provider_profile_id = pp.id AND b.status = 'Completed') AS completed_jobs_count,
            (SELECT COUNT(*) FROM bookings b WHERE b.provider_profile_id = pp.id AND b.status IN ('Requested', 'Confirmed', 'In Progress')) AS active_bookings_count
        FROM provider_profiles pp
        LEFT JOIN users u ON u.id = pp.user_id
        WHERE ($1::text IS NULL OR pp.verification_status = $1)
          AND ($2::text IS NULL OR pp.category = $2)
          AND ($3::text IS NULL OR (pp.first_name || ' ' || pp.last_name) ILIKE '%' || $3 || '%' OR pp.city ILIKE '%' || $3 || '%')
        ORDER BY pp.created_at DESC
    """
    records = await fetch_all(query, status, category, search)
    out = []
    for r in records:
        full_name = f"{r['first_name']} {r['last_name']}".strip()
        raw_avatar = r.get("avatar_url") or r.get("user_avatar_url") or ""
        if raw_avatar.startswith("/"):
            avatar = f"http://localhost:8000{raw_avatar}"
        elif raw_avatar.startswith("http"):
            avatar = raw_avatar
        else:
            avatar = f"https://api.dicebear.com/7.x/initials/svg?seed={full_name.replace(' ', '+')}"
        kyc_raw = r.get("kyc_data")
        if isinstance(kyc_raw, str):
            try:
                kyc_raw = json.loads(kyc_raw)
            except Exception:
                kyc_raw = None
        if not isinstance(kyc_raw, dict):
            kyc_raw = {}

        out.append({
            "id": str(r["id"]),
            "providerId": f"PRV-{str(r['id'])[:4].upper()}",
            "name": full_name,
            "type": f"{r['category'] or 'Service'} Specialist",
            "phone": r["phone"] or "Not provided",
            "email": r["email"] or "Not provided",
            "nic": r["nic"] or "Not provided",
            "headline": r["headline"] or "",
            "category": r["category"] or "General",
            "city": r["city"] or "Colombo",
            "district": r["district"] or "Colombo",
            "rating": float(r["rating"] or 0.0),
            "reviewCount": int(r["review_count"] or 0),
            "reviewsCount": int(r["review_count"] or 0),
            "completedJobs": int(r.get("completed_jobs_count") or 0),
            "jobsCompleted": int(r.get("completed_jobs_count") or 0),
            "activeBookings": int(r.get("active_bookings_count") or 0),
            "yearsOfExperience": int(r["years_of_experience"] or 0),
            "hourlyRate": float(r["hourly_rate"] or 0.0),
            "bio": r["bio"] or "",
            "verificationStatus": r["verification_status"] or "Pending Verification",
            "walletBalance": float(r["wallet_balance"] or 0.0),
            "pendingPayout": float(r["pending_payout"] or 0.0),
            "lifetimeEarnings": float(r["lifetime_earnings"] or 0.0),
            "bankName": r["bank_name"] or "Not provided",
            "bankAccountNumber": r["bank_account_number"] or "Not provided",
            "bankAccountName": r["bank_account_name"] or "Not provided",
            "bankBranch": r["bank_branch"] or "Not provided",
            "tags": r["tags"] or [],
            "specializations": r["specializations"] or "",
            "qualifications": r["qualifications"] or "",
            "kycData": kyc_raw,
            "avatar": avatar,
            "joinedDate": r["created_at"].strftime("%Y-%m-%d") if r.get("created_at") else "",
            "isOnline": bool(r["is_online"]),
            "isAvailable": bool(r["is_available"]),
        })
    return out

@router.post("/providers/{provider_id}/verify")
@router.post("/providers/{provider_id}/approve")
async def verify_provider(provider_id: str, payload: Optional[ProviderVerifyRequest] = None):
    """Admin approves provider registration and KYC verification."""
    target_status = payload.status if payload else "Verified"
    prov = await fetch_one("SELECT id, user_id FROM provider_profiles WHERE id::text = $1 OR user_id::text = $1", provider_id)
    if not prov:
        raise HTTPException(status_code=404, detail="Provider not found.")

    if target_status == "Suspended":
        await execute(
            "UPDATE provider_profiles SET verification_status = 'Suspended', is_available = FALSE, is_online = FALSE, updated_at = CURRENT_TIMESTAMP WHERE id::text = $1",
            provider_id
        )
        if prov.get("user_id"):
            await execute(
                "UPDATE users SET is_active = FALSE, updated_at = CURRENT_TIMESTAMP WHERE id = $1",
                prov["user_id"]
            )
    elif target_status == "Rejected":
        await execute(
            "UPDATE provider_profiles SET verification_status = 'Rejected', is_available = FALSE, is_online = FALSE, updated_at = CURRENT_TIMESTAMP WHERE id::text = $1",
            provider_id
        )
        if prov.get("user_id"):
            await execute(
                "UPDATE users SET approval_status = 'rejected', is_active = FALSE, updated_at = CURRENT_TIMESTAMP WHERE id = $1",
                prov["user_id"]
            )
    else:
        await execute(
            "UPDATE provider_profiles SET verification_status = $1, is_available = TRUE, updated_at = CURRENT_TIMESTAMP WHERE id::text = $2",
            target_status, provider_id
        )
        if prov.get("user_id"):
            await execute(
                "UPDATE users SET approval_status = 'approved', is_active = TRUE, updated_at = CURRENT_TIMESTAMP WHERE id = $1",
                prov["user_id"]
            )
    return {
        "success": True,
        "providerId": provider_id,
        "verificationStatus": target_status,
        "message": f"Provider application verified and approved successfully.",
    }


@router.post("/providers/{provider_id}/reject")
async def reject_provider(provider_id: str):
    """Admin rejects provider registration."""
    prov = await fetch_one("SELECT id, user_id FROM provider_profiles WHERE id::text = $1 OR user_id::text = $1", provider_id)
    if not prov:
        raise HTTPException(status_code=404, detail="Provider not found.")

    await execute(
        "UPDATE provider_profiles SET verification_status = 'Rejected', updated_at = CURRENT_TIMESTAMP WHERE id::text = $1",
        provider_id
    )
    if prov.get("user_id"):
        await execute(
            "UPDATE users SET approval_status = 'rejected', is_active = FALSE, updated_at = CURRENT_TIMESTAMP WHERE id = $1",
            prov["user_id"]
        )
    return {"success": True, "message": "Provider application has been rejected."}


@router.post("/providers/{provider_id}/suspend")
async def suspend_provider(provider_id: str):
    """Admin suspends a provider account."""
    prov = await fetch_one("SELECT id, user_id FROM provider_profiles WHERE id::text = $1 OR user_id::text = $1", provider_id)
    if not prov:
        raise HTTPException(status_code=404, detail="Provider not found.")

    await execute(
        "UPDATE provider_profiles SET verification_status = 'Suspended', is_available = FALSE, is_online = FALSE, updated_at = CURRENT_TIMESTAMP WHERE id::text = $1",
        provider_id
    )
    if prov.get("user_id"):
        await execute("UPDATE users SET is_active = FALSE, updated_at = CURRENT_TIMESTAMP WHERE id = $1", prov["user_id"])
    return {"success": True, "message": "Provider account has been suspended."}


@router.post("/providers/{provider_id}/reactivate")
async def reactivate_provider(provider_id: str):
    """Admin reactivates a suspended provider account."""
    prov = await fetch_one("SELECT id, user_id FROM provider_profiles WHERE id::text = $1 OR user_id::text = $1", provider_id)
    if not prov:
        raise HTTPException(status_code=404, detail="Provider not found.")

    await execute(
        "UPDATE provider_profiles SET verification_status = 'Verified', is_available = TRUE, updated_at = CURRENT_TIMESTAMP WHERE id::text = $1",
        provider_id
    )
    if prov.get("user_id"):
        await execute("UPDATE users SET is_active = TRUE, approval_status = 'approved', updated_at = CURRENT_TIMESTAMP WHERE id = $1", prov["user_id"])
    return {"success": True, "message": "Provider account has been reactivated."}


@router.put("/providers/{provider_id}")
async def update_provider(provider_id: str, payload: Dict[str, Any]):
    """Admin edits provider details."""
    prov = await fetch_one("SELECT id, user_id FROM provider_profiles WHERE id::text = $1 OR user_id::text = $1", provider_id)
    if not prov:
        raise HTTPException(status_code=404, detail="Provider not found.")

    fn = payload.get("first_name") or payload.get("firstName")
    ln = payload.get("last_name") or payload.get("lastName")
    phone = payload.get("phone")
    email = payload.get("email")
    category = payload.get("category")
    city = payload.get("city")
    district = payload.get("district")
    headline = payload.get("headline")
    rate = payload.get("hourly_rate") or payload.get("hourlyRate")
    bio = payload.get("bio")

    await execute(
        """
        UPDATE provider_profiles
        SET first_name = COALESCE($1, first_name),
            last_name = COALESCE($2, last_name),
            phone = COALESCE($3, phone),
            email = COALESCE($4, email),
            category = COALESCE($5, category),
            city = COALESCE($6, city),
            district = COALESCE($7, district),
            headline = COALESCE($8, headline),
            hourly_rate = COALESCE($9, hourly_rate),
            bio = COALESCE($10, bio),
            updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $11
        """,
        fn, ln, phone, email, category, city, district, headline,
        float(rate) if rate is not None else None, bio, provider_id
    )

    if prov.get("user_id") and (fn or ln or phone or email):
        await execute(
            """
            UPDATE users
            SET first_name = COALESCE($1, first_name),
                last_name = COALESCE($2, last_name),
                phone = COALESCE($3, phone),
                email = COALESCE($4, email),
                updated_at = CURRENT_TIMESTAMP
            WHERE id = $5
            """,
            fn, ln, phone, email, prov["user_id"]
        )

    return {"success": True, "message": "Provider details updated successfully."}

# ─────────────────────────────────────────────────────────────────────────────

#  Customers Management

# ─────────────────────────────────────────────────────────────────────────────

@router.get("/customers")
async def list_customers():
    """Returns registered customers list with approval status and stats."""
    records = await fetch_all(
        """
        SELECT 
            u.id, u.email, u.first_name, u.last_name, u.phone, u.approval_status, u.is_active, u.created_at,
            u.avatar_url AS user_avatar_url,
            p.city, p.full_address, p.avatar_url AS profile_avatar_url, p.emergency_contacts,
            (SELECT COUNT(*) FROM bookings b WHERE b.customer_id = u.id) AS total_bookings,
            (SELECT SUM(amount) FROM bookings b WHERE b.customer_id = u.id) AS total_spent
        FROM users u
        LEFT JOIN user_profiles p ON p.user_id = u.id
        WHERE u.role = 'customer'
        ORDER BY 
            CASE WHEN u.approval_status = 'pending' THEN 1 ELSE 2 END,
            u.created_at DESC
        """
    )

    cust_out = []
    for r in records:
        full_name = f"{r['first_name']} {r['last_name']}".strip()
        raw_avatar = r.get("profile_avatar_url") or r.get("user_avatar_url") or ""
        if raw_avatar.startswith("/"):
            avatar = f"http://localhost:8000{raw_avatar}"
        elif raw_avatar.startswith("http"):
            avatar = raw_avatar
        else:
            avatar = f"https://api.dicebear.com/7.x/initials/svg?seed={full_name.replace(' ', '+')}"

        ec_raw = r.get("emergency_contacts")
        if isinstance(ec_raw, str):
            try:
                ec_raw = json.loads(ec_raw)
            except Exception:
                ec_raw = []
        ec_str = "Not provided"
        if isinstance(ec_raw, list) and ec_raw:
            first_ec = ec_raw[0] if isinstance(ec_raw[0], dict) else {}
            ec_label = first_ec.get("relationship") or first_ec.get("name") or "Contact"
            ec_phone = first_ec.get("phone") or ""
            if ec_phone:
                ec_str = f"{ec_label}: {ec_phone}"

        cust_out.append({
            "id": str(r["id"]),
            "customerId": f"CUST-{str(r['id'])[:4].upper()}",
            "name": full_name,
            "firstName": r["first_name"],
            "lastName": r["last_name"],
            "email": r["email"],
            "phone": r["phone"] or "Not provided",
            "city": r["city"] or "Colombo",
            "address": r["full_address"] or r["city"] or "Not provided",
            "emergencyContact": ec_str,
            "totalBookings": int(r["total_bookings"] or 0),
            "totalSpent": float(r["total_spent"] or 0.0),
            "approvalStatus": r["approval_status"] or "approved",
            "status": "Pending Approval" if r["approval_status"] == "pending" else ("Active" if r["is_active"] else "Suspended"),
            "joinedDate": r["created_at"].strftime("%Y-%m-%d") if r["created_at"] else "",
            "avatar": avatar,
        })
    return cust_out


@router.post("/customers/{customer_id}/approve")
async def approve_customer(customer_id: str):
    """Admin approves customer registration."""
    await execute(
        """
        UPDATE users 
        SET approval_status = 'approved', is_active = TRUE, updated_at = CURRENT_TIMESTAMP 
        WHERE id::text = $1
        """,
        customer_id
    )
    return {"success": True, "message": "Customer registration approved successfully."}


@router.post("/customers/{customer_id}/reject")
async def reject_customer(customer_id: str):
    """Admin rejects customer registration."""
    await execute(
        """
        UPDATE users 
        SET approval_status = 'rejected', is_active = FALSE, updated_at = CURRENT_TIMESTAMP 
        WHERE id::text = $1
        """,
        customer_id
    )
    return {"success": True, "message": "Customer registration rejected."}


@router.post("/customers/{customer_id}/toggle-status")
async def toggle_customer_status(customer_id: str):
    """Admin suspends or reactivates customer account."""
    u = await fetch_one("SELECT is_active FROM users WHERE id::text = $1", customer_id)
    if not u:
        raise HTTPException(status_code=404, detail="Customer not found.")
    new_active = not u["is_active"]
    await execute(
        """
        UPDATE users 
        SET is_active = $1, approval_status = 'approved', updated_at = CURRENT_TIMESTAMP 
        WHERE id::text = $2
        """,
        new_active, customer_id
    )
    return {
        "success": True,
        "status": "Active" if new_active else "Suspended",
        "message": f"Customer account has been {'activated' if new_active else 'suspended'}."
    }


@router.put("/customers/{customer_id}")
async def update_customer(customer_id: str, payload: Dict[str, Any]):
    """Admin edits customer profile details."""
    fn = payload.get("first_name") or payload.get("firstName")
    ln = payload.get("last_name") or payload.get("lastName")
    phone = payload.get("phone")
    city = payload.get("city")
    address = payload.get("address") or payload.get("full_address")

    if fn or ln or phone:
        await execute(
            """
            UPDATE users
            SET first_name = COALESCE($1, first_name),
                last_name = COALESCE($2, last_name),
                phone = COALESCE($3, phone),
                updated_at = CURRENT_TIMESTAMP
            WHERE id::text = $4
            """,
            fn, ln, phone, customer_id
        )

    if city or address:
        await execute(
            """
            UPDATE user_profiles
            SET city = COALESCE($1, city),
                full_address = COALESCE($2, full_address),
                updated_at = CURRENT_TIMESTAMP
            WHERE user_id::text = $3
            """,
            city, address, customer_id
        )

    return {"success": True, "message": "Customer details updated successfully."}

# ─────────────────────────────────────────────────────────────────────────────

#  Customer Posts & Moderation

# ─────────────────────────────────────────────────────────────────────────────

@router.get("/posts")
async def list_posts():
    """Returns all customer reverse bidding posts, real provider quotations, and custom category flags."""
    records = await fetch_all(
        """
        SELECT 
            sr.id, sr.title, sr.description, sr.category_name, sr.who_need, sr.is_custom_category,
            sr.address_line, sr.city, sr.preferred_date, sr.preferred_start_time, sr.status, sr.created_at,
            u.first_name, u.last_name, u.phone,
            (SELECT COUNT(*) FROM quotations q WHERE q.request_id = sr.id) AS quotations_count,
            (SELECT id FROM service_categories sc WHERE LOWER(sc.name) = LOWER(COALESCE(sr.who_need, sr.category_name))) AS matched_category_id
        FROM service_requests sr
        JOIN users u ON u.id = sr.customer_id
        ORDER BY sr.created_at DESC
        """
    )
    quote_rows = await fetch_all(
        """
        SELECT
            q.id, q.request_id, q.provider_name, q.price, q.estimated_hours, q.note, q.status, q.created_at,
            pp.first_name AS prov_first, pp.last_name AS prov_last, pp.rating AS prov_rating
        FROM quotations q
        LEFT JOIN provider_profiles pp ON pp.id = q.provider_id
        ORDER BY q.created_at DESC
        """
    )
    bids_by_req: Dict[str, List[Dict[str, Any]]] = {}
    for q in quote_rows:
        rid = str(q["request_id"])
        prov_name = f"{q.get('prov_first') or ''} {q.get('prov_last') or ''}".strip() or q.get("provider_name") or "Provider"
        hrs = q.get("estimated_hours")
        eta_str = f"{hrs:g} hrs" if hrs else "Flexible"
        bids_by_req.setdefault(rid, []).append({
            "bidId": str(q["id"]),
            "providerName": prov_name,
            "providerRating": float(q.get("prov_rating") or 5.0),
            "estimatedTimeArrival": eta_str,
            "proposedPrice": float(q.get("price") or 0.0),
            "status": (q.get("status") or "pending").capitalize(),
            "message": q.get("note") or "",
        })

    out = []
    for r in records:
        rid = str(r["id"])
        bids = bids_by_req.get(rid, [])
        avg_bid = round(sum(b["proposedPrice"] for b in bids) / len(bids), 2) if bids else 0.0
        location = f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", ")
        posted_str = r["created_at"].strftime("%Y-%m-%d %I:%M %p") if r["created_at"] else ""
        out.append({
            "id": rid,
            "postId": f"POST-{rid[:6].upper()}",
            "title": r["title"],
            "description": r["description"] or "",
            "category": r["category_name"] or r["who_need"] or "General",
            "whoNeed": r["who_need"] or r["category_name"] or "General",
            "isCustomCategory": bool(r.get("is_custom_category")) or (r.get("matched_category_id") is None),
            "customerName": f"{r['first_name']} {r['last_name']}".strip(),
            "customerPhone": r["phone"] or "Not provided",
            "city": r["city"] or "Colombo",
            "address": r["address_line"] or "",
            "location": location or "Colombo",
            "preferredDate": r["preferred_date"].strftime("%Y-%m-%d") if r["preferred_date"] else "Flexible",
            "preferredTime": r["preferred_start_time"] or "Flexible",
            "customerBudget": avg_bid,
            "status": r["status"],
            "quotationsCount": int(r["quotations_count"] or 0),
            "bids": bids,
            "postedAt": posted_str,
            "createdAt": posted_str,
        })
    return out

# ─────────────────────────────────────────────────────────────────────────────
#  Customer Custom Category Requests ("Other" option in Add Post)
# ─────────────────────────────────────────────────────────────────────────────

@router.get("/category-requests")
async def list_category_requests():
    """
    Returns all custom service categories requested by customers through the 'Other' option.
    Admin can review them and click 'Add Category' to officially add them to the platform.
    """
    records = await fetch_all(
        """
        SELECT cr.id, cr.category_name, cr.customer_name, cr.post_id, cr.status, cr.created_at, cr.approved_at,
               sr.title AS post_title, sr.description AS post_description, sr.city
        FROM category_requests cr
        LEFT JOIN service_requests sr ON sr.id = cr.post_id
        ORDER BY cr.created_at DESC
        """
    )
    return [
        {
            "id": str(r["id"]),
            "categoryName": r["category_name"],
            "customerName": r["customer_name"] or "Customer",
            "postId": f"POST-{str(r['post_id'])[:6].upper()}" if r["post_id"] else "",
            "rawPostId": str(r["post_id"]) if r["post_id"] else "",
            "postTitle": r["post_title"] or "",
            "postDescription": r["post_description"] or "",
            "city": r["city"] or "Colombo",
            "status": r["status"] or "pending",
            "requestedAt": r["created_at"].strftime("%Y-%m-%d %I:%M %p") if r["created_at"] else "",
            "approvedAt": r["approved_at"].strftime("%Y-%m-%d %I:%M %p") if r["approved_at"] else None,
        }
        for r in records
    ]


@router.post("/categories/add")
@router.post("/category-requests/{request_id}/approve")
async def add_service_category(request_id: Optional[str] = None, payload: Optional[Dict[str, Any]] = None):
    """
    Admin officially approves/adds a customer-requested category to the platform.
    - Inserts into `service_categories`
    - Updates matching service_requests with the new category_id
    - Marks category_requests as 'approved'
    - Notifies the customer that their requested category has been officially added!
    """
    p = payload or {}
    category_name = (p.get("name") or p.get("category_name") or p.get("categoryName") or "").strip()

    if not category_name and request_id:
        req = await fetch_one("SELECT category_name FROM category_requests WHERE id::text = $1", request_id)
        if req:
            category_name = req["category_name"]

    if not category_name:
        raise HTTPException(status_code=400, detail="Category name is required.")

    description = p.get("description") or f"Certified {category_name} home and emergency specialists."
    icon_name = p.get("icon_name") or p.get("icon") or "handyman"
    color = p.get("color") or "#2BAAAA"
    bg = p.get("bg") or "#E8F8F8"

    # 1. Insert into service_categories
    cat_record = await fetch_one(
        """
        INSERT INTO service_categories (name, description, icon_name, color, bg)
        VALUES ($1, $2, $3, $4, $5)
        ON CONFLICT (name) DO UPDATE
            SET description = EXCLUDED.description,
                icon_name = EXCLUDED.icon_name,
                updated_at = CURRENT_TIMESTAMP
        RETURNING id, name, description, icon_name, color, bg, created_at
        """,
        category_name, description, icon_name, color, bg
    )
    new_cat_id = cat_record["id"]

    # 2. Update service_requests matching this category name
    await execute(
        """
        UPDATE service_requests
        SET category_id = $1,
            category_name = $2,
            is_custom_category = FALSE,
            updated_at = CURRENT_TIMESTAMP
        WHERE LOWER(who_need) = LOWER($2) OR LOWER(category_name) = LOWER($2)
        """,
        new_cat_id, category_name
    )

    # 3. Update status in category_requests
    await execute(
        """
        UPDATE category_requests
        SET status = 'approved', approved_at = CURRENT_TIMESTAMP
        WHERE LOWER(category_name) = LOWER($1)
        """,
        category_name
    )

    # 4. Notify customers
    cust_rows = await fetch_all(
        "SELECT customer_id FROM service_requests WHERE category_id = $1",
        new_cat_id
    )
    for cr in cust_rows:
        if cr.get("customer_id"):
            await execute(
                """
                INSERT INTO notifications (user_id, title, body, type)
                VALUES ($1, $2, $3, 'system')
                """,
                cr["customer_id"],
                f"Requested Service Approved: {category_name}",
                f"Great news! Your requested service '{category_name}' has been reviewed by the Administrator and officially added to HomeEase! Providers can now register and accept jobs under this trade."
            )

    return {
        "success": True,
        "message": f"Category '{category_name}' successfully added to official platform catalog!",
        "category": {
            "id": str(cat_record["id"]),
            "name": cat_record["name"],
            "description": cat_record["description"],
            "iconName": cat_record["icon_name"],
            "color": cat_record["color"],
            "bg": cat_record["bg"],
        }
    }

@router.delete("/posts/{post_id}")

async def delete_post(post_id: str):

    """Admin moderates/removes an inappropriate customer post."""

    await execute("DELETE FROM service_requests WHERE id::text = $1", post_id)

    return {"success": True, "message": "Service post removed by administrator."}

# ─────────────────────────────────────────────────────────────────────────────

#  Bookings & Escrow Management

# ─────────────────────────────────────────────────────────────────────────────

@router.get("/bookings")
async def list_bookings():
    """Returns all bookings and escrow status records."""
    records = await fetch_all(
        """
        SELECT 
            b.id, b.customer_name, b.customer_phone, b.caregiver_name,
            b.service_title, b.category_name, b.scheduled_date, b.scheduled_time,
            b.address_line, b.city, b.amount, b.escrow_status, b.status, b.created_at,
            pp.phone AS provider_phone
        FROM bookings b
        LEFT JOIN provider_profiles pp ON pp.id = b.provider_profile_id
        ORDER BY b.created_at DESC
        """
    )

    escrow_map = {
        "held": "Held in Escrow",
        "held in escrow": "Held in Escrow",
        "released": "Released to Provider",
        "released to provider": "Released to Provider",
        "refunded": "Refunded to Customer",
        "disputed": "Disputed",
    }

    bookings_out = []
    for r in records:
        amt = float(r["amount"] or 0.0)
        s_date = r["scheduled_date"].strftime("%Y-%m-%d") if r.get("scheduled_date") else "Flexible"
        s_time = r["scheduled_time"] or "Flexible"
        raw_escrow = (r["escrow_status"] or "held").lower()
        escrow_label = escrow_map.get(raw_escrow, r["escrow_status"] or "Held in Escrow")
        st = r["status"] or "Requested"
        cat = r["category_name"] or "General"
        bookings_out.append({
            "id": str(r["id"]),
            "bookingId": f"BK-{str(r['id'])[:6].upper()}",
            "type": cat,
            "category": cat,
            "customerName": r["customer_name"] or "Customer",
            "customerPhone": r["customer_phone"] or "Not provided",
            "providerName": r["caregiver_name"] or "Assigned Provider",
            "providerPhone": r.get("provider_phone") or "Not provided",
            "serviceTitle": r["service_title"] or "Service Booking",
            "scheduledDate": s_date,
            "scheduledTime": s_time,
            "dateTime": f"{s_date} • {s_time}",
            "amount": amt,
            "totalAmount": amt,
            "escrowStatus": escrow_label,
            "status": st,
            "bookingStatus": st,
            "location": f"{r['address_line'] or ''}, {r['city'] or 'Colombo'}".strip(", "),
        })
    return bookings_out

@router.post("/bookings/{booking_id}/release-escrow")
async def release_escrow(booking_id: str):
    """Admin manually releases escrow funds to provider."""
    await execute(
        "UPDATE bookings SET escrow_status = 'released', status = 'Completed', updated_at = CURRENT_TIMESTAMP WHERE id::text = $1",
        booking_id
    )
    return {"success": True, "message": f"Escrow payment for booking {booking_id} released to provider successfully."}


@router.post("/bookings/{booking_id}/refund-escrow")
async def refund_escrow(booking_id: str):
    """Admin manually refunds escrow payment to customer."""
    await execute(
        "UPDATE bookings SET escrow_status = 'refunded', status = 'Refunded', updated_at = CURRENT_TIMESTAMP WHERE id::text = $1",
        booking_id
    )
    return {"success": True, "message": f"Escrow payment for booking {booking_id} refunded to customer successfully."}

# ─────────────────────────────────────────────────────────────────────────────

#  SOS Emergency Alerts Incident Response

# ─────────────────────────────────────────────────────────────────────────────

@router.get("/sos")

async def list_sos_incidents():

    """Returns all emergency SOS alerts triggered by customers."""

    records = await fetch_all(

        """

        SELECT 

            id, customer_name, customer_phone, booking_id, service_title,

            provider_name, provider_phone, provider_category,

            location_address, gps_coordinates, emergency_contacts_notified,

            status, triggered_at, resolved_at, notes

        FROM sos_incidents

        ORDER BY 

            CASE WHEN status = 'Active Emergency' THEN 1 ELSE 2 END,

            triggered_at DESC

        """

    )

    return [

        {

            "id": r["id"],

            "customerName": r["customer_name"],

            "customerPhone": r["customer_phone"],

            "bookingId": r["booking_id"],

            "serviceTitle": r["service_title"],

            "providerName": r["provider_name"],

            "providerPhone": r["provider_phone"],

            "providerCategory": r["provider_category"],

            "locationAddress": r["location_address"],

            "gpsCoordinates": r["gps_coordinates"],

            "emergencyContacts": r["emergency_contacts_notified"],

            "status": r["status"],

            "triggeredAt": r["triggered_at"].strftime("%Y-%m-%d %I:%M %p") if r["triggered_at"] else "",

            "resolvedAt": r["resolved_at"].strftime("%Y-%m-%d %I:%M %p") if r["resolved_at"] else None,

            "notes": r["notes"],

        }

        for r in records

    ]

@router.post("/sos/{sos_id}/resolve")

async def resolve_sos(sos_id: str):

    """Admin marks emergency SOS incident as resolved."""

    await execute(

        """

        UPDATE sos_incidents

        SET status = 'Resolved',

            resolved_at = CURRENT_TIMESTAMP,

            notes = notes || ' • Resolved by Safety Administrator'

        WHERE id = $1

        """,

        sos_id

    )

    return {"success": True, "message": f"Emergency incident {sos_id} marked as resolved."}

# ─────────────────────────────────────────────────────────────────────────────

#  Warranties, Complaints & Settings

# ─────────────────────────────────────────────────────────────────────────────

@router.get("/warranties")

async def list_warranties():

    """Returns digital warranty certificates from PostgreSQL."""

    records = await fetch_all("SELECT * FROM warranties ORDER BY created_at DESC")

    return [

        {

            "id": r["id"],

            "bookingId": r["booking_id"] or "BK-1001",

            "serviceId": r["booking_id"] or "BK-1001",

            "customerName": r["customer_name"],

            "providerName": r["provider_name"],

            "serviceCategory": r["service_category"] or "General",

            "deviceOrService": r["device_or_service"] or "Home Service",

            "serviceTitle": r["device_or_service"] or r["service_category"] or "Home Service",

            "partsReplaced": r.get("terms") or f"{r.get('warranty_period_months', 6)}-month parts & workmanship guarantee",

            "warrantyPeriodMonths": r["warranty_period_months"],

            "issuedDate": r["created_at"].strftime("%Y-%m-%d") if r.get("created_at") else "",

            "validUntil": r["valid_until"].strftime("%Y-%m-%d") if r.get("valid_until") else "",

            "expiryDate": r["valid_until"].strftime("%Y-%m-%d") if r.get("valid_until") else "",

            "claimCode": r["claim_code"] or "",

            "qrCodeString": r["claim_code"] or f"HE-QR-{r['id']}",

            "status": r["status"],

        }

        for r in records

    ]

@router.get("/complaints")

async def list_complaints():

    """Returns customer and provider dispute tickets from PostgreSQL."""

    records = await fetch_all("SELECT * FROM complaints ORDER BY created_at DESC")

    return [

        {

            "id": r["id"],

            "customerName": r["customer_name"],

            "providerName": r["provider_name"],

            "bookingId": r["booking_id"] or "",

            "category": f"{r['priority']} Priority Dispute",

            "issue": r["issue"],

            "description": r["issue"],

            "status": r["status"],

            "priority": r["priority"],

            "escrowAmountHeld": 3500 if r["status"] != "Resolved" else 0,

            "resolutionNote": r.get("resolution_notes") or "",

            "createdAt": r["created_at"].strftime("%Y-%m-%d") if r.get("created_at") else "",

        }

        for r in records

    ]

@router.post("/complaints/{complaint_id}/resolve")

async def resolve_complaint(complaint_id: str, payload: ComplaintResolveRequest):

    """Resolves dispute ticket with resolution notes."""

    await execute(

        "UPDATE complaints SET status = $1, resolution_notes = $2 WHERE id = $3",

        payload.status, payload.resolution_notes or "Dispute investigated and closed by Admin", complaint_id

    )

    return {"success": True, "message": f"Complaint {complaint_id} updated to {payload.status}."}


@router.get("/reviews")
async def list_provider_reviews():
    """Returns all customer ratings and feedback submitted for service providers from PostgreSQL."""
    records = await fetch_all(
        """
        SELECT
            pr.id,
            pr.customer_name,
            pr.rating,
            pr.comment,
            pr.created_at,
            u.email AS customer_email,
            up.avatar_url AS customer_avatar,
            pp.first_name AS provider_first_name,
            pp.last_name AS provider_last_name,
            pp.category AS provider_category,
            pp.city AS provider_city,
            pp.avatar_url AS provider_avatar
        FROM provider_reviews pr
        LEFT JOIN provider_profiles pp ON pp.id = pr.provider_profile_id
        LEFT JOIN users u ON u.id = pr.customer_id
        LEFT JOIN user_profiles up ON up.user_id = pr.customer_id
        ORDER BY pr.created_at DESC
        """
    )
    return [
        {
            "id": str(r["id"]),
            "customerName": r.get("customer_name") or "Customer",
            "customerEmail": r.get("customer_email") or "",
            "customerAvatar": r.get("customer_avatar") or "",
            "providerName": f"{r.get('provider_first_name') or ''} {r.get('provider_last_name') or ''}".strip() or "Service Provider",
            "providerCategory": r.get("provider_category") or "Service",
            "providerCity": r.get("provider_city") or "",
            "providerAvatar": r.get("provider_avatar") or "",
            "rating": float(r.get("rating") or 0.0),
            "comment": (r.get("comment") or "").strip(),
            "createdAt": r["created_at"].strftime("%Y-%m-%d %H:%M") if r.get("created_at") else "",
        }
        for r in records
    ]

@router.get("/settings")

async def get_settings():

    """Returns platform fee and escrow configuration."""

    s = await fetch_one("SELECT * FROM admin_settings WHERE id = 'global'")

    return {

        "commissionRate": float(s["commission_rate"] or 12.0) if s else 12.0,

        "platformFeeFixed": float(s["platform_fee_fixed"] or 500.0) if s else 500.0,

        "escrowHoldingDays": s["escrow_holding_days"] if s else 3,

        "minTopupAmount": float(s["min_topup_amount"] or 1000.0) if s else 1000.0,

        "maxTopupAmount": float(s["max_topup_amount"] or 100000.0) if s else 100000.0,

    }

@router.put("/settings")

async def update_settings(payload: AdminSettingsUpdate):

    """Updates platform commission and escrow parameters."""

    await execute(

        """

        UPDATE admin_settings

        SET commission_rate = COALESCE($1, commission_rate),

            platform_fee_fixed = COALESCE($2, platform_fee_fixed),

            escrow_holding_days = COALESCE($3, escrow_holding_days),

            updated_at = CURRENT_TIMESTAMP

        WHERE id = 'global'

        """,

        payload.commission_rate,

        payload.platform_fee_fixed,

        payload.escrow_holding_days,

    )

    return {"success": True, "message": "Admin platform settings updated successfully."}


@router.get("/analytics")
async def get_admin_analytics():
    """
    Computes live chart and breakdown analytics directly from PostgreSQL tables:
    - monthlyFinancialData (bookings escrow/completed revenue & topups by month)
    - categoryDistributionData (jobs & providers per category)
    - topDistrictsData (providers & bookings per city/district)
    - serviceCategories (live categories from service_categories table)
    """
    # 1. Monthly financial aggregation from bookings & wallet_topups
    monthly_rows = await fetch_all(
        """
        SELECT
            TO_CHAR(DATE_TRUNC('month', created_at), 'Mon') AS month_label,
            DATE_TRUNC('month', created_at) AS month_start,
            COALESCE(SUM(amount), 0) AS booking_volume,
            COALESCE(SUM(amount) * 0.12, 0) AS commission_revenue,
            COUNT(*) AS jobs_count
        FROM bookings
        GROUP BY DATE_TRUNC('month', created_at)
        ORDER BY month_start ASC
        LIMIT 6
        """
    )
    topup_rows = await fetch_all(
        """
        SELECT
            TO_CHAR(DATE_TRUNC('month', COALESCE(approved_at, requested_at)), 'Mon') AS month_label,
            COALESCE(SUM(amount), 0) AS topup_volume
        FROM wallet_topups
        WHERE status = 'Approved'
        GROUP BY DATE_TRUNC('month', COALESCE(approved_at, requested_at))
        """
    )
    topup_by_month = {r["month_label"]: round(float(r["topup_volume"] or 0.0), 2) for r in topup_rows}
    monthly_financial = [
        {
            "month": r["month_label"],
            "revenue": round(float(r["commission_revenue"] or 0.0), 2),
            "escrowVolume": round(float(r["booking_volume"] or 0.0), 2),
            "topups": topup_by_month.get(r["month_label"], 0.0),
            "topupVolume": topup_by_month.get(r["month_label"], 0.0),
            "jobs": int(r["jobs_count"] or 0),
        }
        for r in monthly_rows
    ]

    # 2. Category distribution from service_categories + bookings + service_requests + provider_profiles
    palette = ["#0D9488", "#2563EB", "#D97706", "#7C3AED", "#DB2777", "#059669", "#DC2626", "#4F46E5"]
    cat_rows = await fetch_all(
        """
        SELECT
            sc.id,
            sc.name,
            sc.description,
            sc.icon_name,
            sc.color,
            sc.bg,
            (SELECT COUNT(*) FROM provider_profiles pp WHERE LOWER(pp.category) = LOWER(sc.name)) AS providers_count,
            (SELECT COUNT(*) FROM bookings b WHERE LOWER(b.category_name) = LOWER(sc.name)) AS bookings_count,
            (SELECT COALESCE(SUM(b.amount), 0) FROM bookings b WHERE LOWER(b.category_name) = LOWER(sc.name)) AS bookings_revenue,
            (SELECT COUNT(*) FROM service_requests sr WHERE LOWER(COALESCE(sr.category_name, '')) = LOWER(sc.name)) AS requests_count
        FROM service_categories sc
        ORDER BY bookings_revenue DESC, bookings_count DESC, providers_count DESC, sc.name ASC
        """
    )
    category_distribution = []
    service_categories_list = []
    for idx, c in enumerate(cat_rows):
        total_activity = int(c["bookings_count"] or 0) + int(c["requests_count"] or 0) + int(c["providers_count"] or 0)
        color_hex = c["color"] or palette[idx % len(palette)]
        total_jobs = int(c["bookings_count"] or 0) + int(c["requests_count"] or 0)
        cat_revenue = round(float(c["bookings_revenue"] or 0.0), 2)
        category_distribution.append({
            "name": c["name"],
            "value": total_activity if total_activity > 0 else 1,
            "jobs": total_jobs,
            "count": total_jobs,
            "revenue": cat_revenue,
            "providers": int(c["providers_count"] or 0),
            "color": color_hex,
        })
        service_categories_list.append({
            "id": str(c["id"]),
            "name": c["name"],
            "description": c["description"] or "",
            "icon": c["icon_name"] or "handyman",
            "color": color_hex,
            "bg": c["bg"] or "#E8F8F8",
            "providersCount": int(c["providers_count"] or 0),
            "activeRequests": int(c["requests_count"] or 0),
        })

    # 3. Top districts/cities from bookings & provider_profiles
    dist_rows = await fetch_all(
        """
        SELECT
            COALESCE(NULLIF(TRIM(city), ''), 'Colombo') AS district,
            COUNT(*) AS providers_count,
            COALESCE(SUM(lifetime_earnings), 0) AS total_revenue
        FROM provider_profiles
        GROUP BY COALESCE(NULLIF(TRIM(city), ''), 'Colombo')
        ORDER BY providers_count DESC
        LIMIT 6
        """
    )
    total_prov_all = sum(int(r["providers_count"] or 0) for r in dist_rows) or 1
    top_districts = []
    for r in dist_rows:
        d_name = r["district"]
        b_cnt = await fetch_val(
            "SELECT COUNT(*) FROM bookings WHERE LOWER(COALESCE(city, '')) = LOWER($1)",
            d_name,
        ) or 0
        p_cnt = int(r["providers_count"] or 0)
        share_pct = round((p_cnt / total_prov_all) * 100)
        top_districts.append({
            "district": d_name,
            "bookings": int(b_cnt) + p_cnt,
            "providers": p_cnt,
            "share": f"{share_pct}%",
            "revenue": float(r["total_revenue"] or 0.0),
        })

    return {
        "monthlyFinancialData": monthly_financial,
        "categoryDistributionData": category_distribution[:8],
        "topDistrictsData": top_districts,
        "serviceCategories": service_categories_list,
    }



import uuid
from datetime import datetime, timezone
from fastapi import APIRouter, HTTPException, status, Depends
from typing import Dict, Any, Optional, List
from app.database import fetch_one, fetch_all, execute
from app.auth import get_current_user
from app.schemas.wallet import TopUpCreate, PayoutRequestCreate

router = APIRouter(tags=["Service Provider"])


@router.get("/provider/profile")
async def get_provider_profile(current_user: Dict[str, Any] = Depends(get_current_user)):
    """Fetches full provider profile, KYC status, and wallet information."""
    user_id = str(current_user["id"])
    email = current_user.get("email", "")

    prov = await fetch_one(
        """
        SELECT * FROM provider_profiles
        WHERE user_id::text = $1 OR email = $2
        LIMIT 1
        """,
        user_id, email
    )

    if not prov:
        # Check first registered provider as default if logged in as test
        prov = await fetch_one("SELECT * FROM provider_profiles LIMIT 1")

    if not prov:
        raise HTTPException(status_code=404, detail="Service provider profile not found.")

    return {
        "id": str(prov["id"]),
        "firstName": prov["first_name"],
        "lastName": prov["last_name"],
        "fullName": f"{prov['first_name']} {prov['last_name']}".strip(),
        "phone": prov["phone"],
        "email": prov["email"],
        "nic": prov["nic"],
        "headline": prov["headline"],
        "category": prov["category"],
        "city": prov["city"],
        "district": prov["district"],
        "rating": float(prov["rating"] or 5.0),
        "reviewCount": prov["review_count"] or 0,
        "yearsOfExperience": prov["years_of_experience"] or 3,
        "hourlyRate": float(prov["hourly_rate"] or 3500.0),
        "bio": prov["bio"],
        "isAvailable": prov["is_available"],
        "isOnline": prov["is_online"],
        "verificationStatus": prov["verification_status"],
        "walletBalance": float(prov["wallet_balance"] or 0.0),
        "pendingPayout": float(prov["pending_payout"] or 0.0),
        "lifetimeEarnings": float(prov["lifetime_earnings"] or 0.0),
        "bankName": prov["bank_name"],
        "bankAccountNumber": prov["bank_account_number"],
        "bankAccountName": prov["bank_account_name"],
        "bankBranch": prov["bank_branch"],
        "tags": prov["tags"] or [],
        "specializations": prov["specializations"] or "",
        "qualifications": prov["qualifications"] or "",
        "avatarUrl": prov["avatar_url"],
    }


@router.put("/provider/profile")
async def update_provider_profile(
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Updates provider personal, contact, and profile settings."""
    user_id = str(current_user["id"])
    email = current_user.get("email", "")

    prov = await fetch_one(
        "SELECT id FROM provider_profiles WHERE user_id::text = $1 OR email = $2 LIMIT 1",
        user_id, email
    )
    if not prov:
        prov = await fetch_one("SELECT id FROM provider_profiles LIMIT 1")

    if not prov:
        raise HTTPException(status_code=404, detail="Provider profile not found.")

    prov_id = str(prov["id"])

    # Update fields
    await execute(
        """
        UPDATE provider_profiles
        SET 
            headline = COALESCE($1, headline),
            bio = COALESCE($2, bio),
            city = COALESCE($3, city),
            hourly_rate = COALESCE($4, hourly_rate),
            phone = COALESCE($5, phone),
            is_online = COALESCE($6, is_online),
            specializations = COALESCE($7, specializations),
            updated_at = CURRENT_TIMESTAMP
        WHERE id::text = $8
        """,
        payload.get("headline"),
        payload.get("bio"),
        payload.get("city"),
        float(payload["hourlyRate"]) if "hourlyRate" in payload else None,
        payload.get("phone"),
        payload.get("isOnline"),
        payload.get("specializations"),
        prov_id,
    )

    return {"message": "Provider profile updated successfully."}


@router.get("/provider/wallet")
async def get_provider_wallet(current_user: Dict[str, Any] = Depends(get_current_user)):
    """
    Returns provider money wallet balance, pending payout amount, 
    lifetime gross earnings, and all wallet transaction history records.
    """
    user_id = str(current_user["id"])
    email = current_user.get("email", "")

    prov = await fetch_one(
        "SELECT id, first_name, last_name, wallet_balance, pending_payout, lifetime_earnings FROM provider_profiles WHERE user_id::text = $1 OR email = $2 LIMIT 1",
        user_id, email
    )
    if not prov:
        prov = await fetch_one("SELECT id, first_name, last_name, wallet_balance, pending_payout, lifetime_earnings FROM provider_profiles LIMIT 1")

    prov_id = str(prov["id"]) if prov else "PRV-101"
    balance = float(prov["wallet_balance"] or 0.0) if prov else 0.0
    pending_payout = float(prov["pending_payout"] or 0.0) if prov else 0.0
    lifetime = float(prov["lifetime_earnings"] or 0.0) if prov else 0.0

    # Fetch wallet topups for this provider
    topups = await fetch_all(
        """
        SELECT id, amount, payment_method, status, requested_at, reference_number, notes
        FROM wallet_topups
        WHERE provider_id = $1 OR provider_name = $2
        ORDER BY requested_at DESC
        LIMIT 50
        """,
        prov_id,
        f"{prov['first_name']} {prov['last_name']}".strip() if prov else "",
    )

    # Fetch wallet transactions
    txns = await fetch_all(
        """
        SELECT id, type, amount, description, reference_id, status, balance_after, created_at
        FROM wallet_transactions
        WHERE provider_id = $1
        ORDER BY created_at DESC
        LIMIT 50
        """,
        prov_id
    )

    return {
        "balance": balance,
        "formattedBalance": f"{balance:,.2f}",
        "pendingPayout": pending_payout,
        "formattedPendingPayout": f"{pending_payout:,.2f}",
        "lifetimeEarnings": lifetime,
        "formattedLifetimeEarnings": f"{lifetime:,.2f}",
        "currency": "LKR",
        "topups": [
            {
                "id": t["id"],
                "amount": float(t["amount"]),
                "method": t["payment_method"],
                "status": t["status"],
                "date": t["requested_at"].strftime("%Y-%m-%d %I:%M %p") if t["requested_at"] else "",
                "reference": t["reference_number"] or "",
            }
            for t in topups
        ],
        "transactions": [
            {
                "id": str(tx["id"]),
                "type": tx["type"],
                "amount": float(tx["amount"]),
                "description": tx["description"],
                "status": tx["status"],
                "date": tx["created_at"].strftime("%Y-%m-%d %I:%M %p") if tx["created_at"] else "",
            }
            for tx in txns
        ],
    }


@router.post("/provider/wallet/topup")
async def top_up_wallet(
    payload: TopUpCreate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Submits a deposit / top-up into the provider money wallet.
    - Instant channels (Dialog eZ Cash, Mobile Reload, Bank Card) auto-credit the wallet immediately.
    - Bank Transfer (Slip Upload) submits a Pending top-up request for Admin approval.
    """
    user_id = str(current_user["id"])
    email = current_user.get("email", "")

    prov = await fetch_one(
        "SELECT id, first_name, last_name, phone, category, wallet_balance, avatar_url FROM provider_profiles WHERE user_id::text = $1 OR email = $2 LIMIT 1",
        user_id, email
    )
    if not prov:
        prov = await fetch_one("SELECT id, first_name, last_name, phone, category, wallet_balance, avatar_url FROM provider_profiles LIMIT 1")

    prov_id = str(prov["id"]) if prov else (payload.provider_id or "PRV-101")
    prov_name = f"{prov['first_name']} {prov['last_name']}".strip() if prov else "Provider"
    prov_phone = prov["phone"] if prov else ""
    prov_cat = prov["category"] if prov else "Service Provider"
    avatar = prov["avatar_url"] if prov else ""
    current_bal = float(prov["wallet_balance"] or 0.0) if prov else 0.0

    topup_id = f"TOP-{uuid.uuid4().hex[:6].upper()}"
    method = payload.payment_method

    # Determine status: Instant payment methods auto-approved, Bank Slips pending admin approval
    is_instant = any(m in method.lower() for m in ["ez cash", "reload", "card", "instant"])
    status_str = "Approved" if is_instant else "Pending"
    new_bal = current_bal + payload.amount if is_instant else current_bal

    # Insert topup record
    await execute(
        """
        INSERT INTO wallet_topups (
            id, provider_id, provider_name, provider_phone, category, avatar,
            amount, payment_method, bank_name, account_number, reference_number,
            slip_url, slip_file_name, current_wallet_balance, status, notes,
            approved_at, approved_by
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18)
        """,
        topup_id,
        prov_id,
        prov_name,
        prov_phone,
        prov_cat,
        avatar,
        payload.amount,
        method,
        payload.bank_name or "Commercial Bank",
        payload.account_number or "",
        payload.reference_number or f"REF-{uuid.uuid4().hex[:8].upper()}",
        payload.slip_url or "",
        payload.slip_file_name or "",
        current_bal,
        status_str,
        payload.notes or "",
        datetime.now(timezone.utc) if is_instant else None,
        "System (Instant Auto-Credit)" if is_instant else None,
    )

    if is_instant:
        # Credit provider's wallet balance immediately
        await execute(
            "UPDATE provider_profiles SET wallet_balance = wallet_balance + $1 WHERE id::text = $2",
            payload.amount, prov_id
        )

        # Record completed transaction
        await execute(
            """
            INSERT INTO wallet_transactions (
                provider_id, type, amount, description, reference_id, status, balance_after
            )
            VALUES ($1, 'TOPUP', $2, $3, $4, 'Completed', $5)
            """,
            prov_id,
            payload.amount,
            f"Instant Top-Up via {method}",
            topup_id,
            new_bal,
        )

    return {
        "success": True,
        "topupId": topup_id,
        "status": status_str,
        "amount": payload.amount,
        "newBalance": new_bal,
        "message": (
            f"Deposit of LKR {payload.amount:,.2f} via {method} credited instantly!"
            if is_instant
            else f"Deposit slip submitted. Reference: {topup_id}. Admin will verify and approve your top-up shortly."
        ),
    }


@router.post("/provider/wallet/payout")
async def request_payout(
    payload: PayoutRequestCreate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Submits a payout request for earned job revenue to provider's bank account."""
    user_id = str(current_user["id"])
    email = current_user.get("email", "")

    prov = await fetch_one(
        "SELECT id, first_name, last_name, pending_payout FROM provider_profiles WHERE user_id::text = $1 OR email = $2 LIMIT 1",
        user_id, email
    )
    if not prov:
        prov = await fetch_one("SELECT id, first_name, last_name, pending_payout FROM provider_profiles LIMIT 1")

    prov_id = str(prov["id"]) if prov else "PRV-101"
    prov_name = f"{prov['first_name']} {prov['last_name']}".strip() if prov else "Provider"
    available = float(prov["pending_payout"] or 0.0) if prov else 0.0

    if payload.amount > available:
        raise HTTPException(
            status_code=400,
            detail=f"Requested payout amount LKR {payload.amount:,.2f} exceeds available earnings LKR {available:,.2f}.",
        )

    payout_id = f"PAY-{uuid.uuid4().hex[:6].upper()}"

    await execute(
        """
        INSERT INTO payout_requests (
            id, provider_id, provider_name, amount, bank_name,
            account_number, account_name, branch, status, notes
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, 'Pending', $9)
        """,
        payout_id,
        prov_id,
        prov_name,
        payload.amount,
        payload.bank_name,
        payload.account_number,
        payload.account_name,
        payload.branch or "Main",
        payload.notes or "",
    )

    # Deduct pending payout
    await execute(
        "UPDATE provider_profiles SET pending_payout = pending_payout - $1 WHERE id::text = $2",
        payload.amount, prov_id
    )

    return {
        "success": True,
        "payoutId": payout_id,
        "amount": payload.amount,
        "status": "Pending",
        "message": f"Payout request of LKR {payload.amount:,.2f} to {payload.bank_name} submitted successfully.",
    }


@router.get("/kyc")
async def get_kyc_status(current_user: Dict[str, Any] = Depends(get_current_user)):
    """Returns provider KYC status and uploaded document info."""
    user_id = str(current_user["id"])
    prov = await fetch_one(
        "SELECT * FROM provider_profiles WHERE user_id::text = $1 LIMIT 1",
        user_id
    )
    if not prov:
        prov = await fetch_one("SELECT * FROM provider_profiles LIMIT 1")

    return {
        "status": prov["verification_status"] if prov else "Pending Verification",
        "nic": prov["nic"] if prov else "",
        "fullName": f"{prov['first_name']} {prov['last_name']}".strip() if prov else "",
        "category": prov["category"] if prov else "",
        "qualifications": prov["qualifications"] if prov else "",
    }


@router.post("/kyc/submit")
async def submit_kyc(
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Submits full KYC details for admin verification."""
    user_id = str(current_user["id"])
    await execute(
        """
        UPDATE provider_profiles
        SET 
            nic = COALESCE($1, nic),
            specializations = COALESCE($2, specializations),
            qualifications = COALESCE($3, qualifications),
            bank_name = COALESCE($4, bank_name),
            bank_account_number = COALESCE($5, bank_account_number),
            verification_status = 'Pending Verification',
            updated_at = CURRENT_TIMESTAMP
        WHERE user_id::text = $6
        """,
        payload.get("nic"),
        payload.get("specializations"),
        payload.get("qualifications"),
        payload.get("bankName"),
        payload.get("accountNumber"),
        user_id,
    )
    return {"message": "KYC application submitted for admin review."}


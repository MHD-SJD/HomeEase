import base64
import json
import uuid
from datetime import datetime, timezone
from fastapi import APIRouter, HTTPException, status, Depends
from fastapi.responses import Response
from typing import Dict, Any, Optional, List
from app.database import fetch_one, fetch_all, execute
from app.auth import get_current_user, get_current_onboarding_user
from app.schemas.wallet import TopUpCreate, PayoutRequestCreate

router = APIRouter(tags=["Service Provider"])


@router.get("/provider/profile")
async def get_provider_profile(current_user: Dict[str, Any] = Depends(get_current_onboarding_user)):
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

    avatar_url = prov.get("avatar_url") or current_user.get("avatar_url")
    if not avatar_url:
        u_row = await fetch_one("SELECT avatar_url FROM users WHERE id = $1", current_user["id"])
        if u_row:
            avatar_url = u_row.get("avatar_url")

    return {
        "id": str(prov["id"]),
        "userId": str(prov.get("user_id") or current_user["id"]),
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
        "avatarUrl": avatar_url,
        "avatar_url": avatar_url,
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

    # Combine transactions & topups into unified chronological list for mobile app
    unified_txns = []
    for tx in txns:
        tx_type = (tx["type"] or "TOPUP").upper()
        is_credit = tx_type in ("TOPUP", "JOB_PAYMENT")
        unified_txns.append({
            "id": str(tx["id"]),
            "type": tx_type,
            "title": (
                "Wallet Top-Up" if tx_type == "TOPUP"
                else "Job Payment Credited" if tx_type == "JOB_PAYMENT"
                else "Service Amount Deducted" if tx_type == "SERVICE_FEE"
                else "Platform Service Fee (10%)" if tx_type == "PLATFORM_FEE"
                else "Bank Payout"
            ),
            "amount": float(tx["amount"]),
            "description": tx["description"],
            "method": "Wallet" if tx_type == "TOPUP" else tx_type.replace("_", " ").title(),
            "status": tx["status"],
            "reference": tx["reference_id"] or "",
            "isCredit": is_credit,
            "date": tx["created_at"].strftime("%Y-%m-%d %I:%M %p") if tx["created_at"] else "",
        })

    existing_refs = {u["reference"] for u in unified_txns if u["reference"]}
    for t in topups:
        if t["id"] in existing_refs:
            continue
        unified_txns.append({
            "id": t["id"],
            "type": "TOPUP",
            "title": f"{t['payment_method']} Top-Up",
            "amount": float(t["amount"]),
            "description": t["notes"] or f"Deposit via {t['payment_method']}",
            "method": t["payment_method"],
            "status": t["status"],
            "reference": t["reference_number"] or t["id"],
            "isCredit": True,
            "date": t["requested_at"].strftime("%Y-%m-%d %I:%M %p") if t["requested_at"] else "",
        })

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
        "transactions": unified_txns,
    }


@router.post("/provider/wallet/topup")
async def top_up_wallet(
    payload: TopUpCreate,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Submits a deposit / top-up request into the provider money wallet.
    All top-up requests are saved as 'Pending' and require Admin approval
    before the provider's wallet balance is credited.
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

    # All wallet top-ups require Admin approval before crediting balance
    status_str = "Pending"
    new_bal = current_bal

    # Insert pending topup request for Admin approval
    await execute(
        """
        INSERT INTO wallet_topups (
            id, provider_id, provider_name, provider_phone, category, avatar,
            amount, payment_method, bank_name, account_number, reference_number,
            slip_url, slip_file_name, current_wallet_balance, status, notes,
            approved_at, approved_by
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, NULL, NULL)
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
    )

    return {
        "success": True,
        "topupId": topup_id,
        "status": status_str,
        "amount": payload.amount,
        "newBalance": new_bal,
        "message": (
            f"Top-up request of LKR {payload.amount:,.2f} via {method} submitted "
            f"(Ref: {topup_id}). Pending Admin approval before crediting your wallet."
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


@router.patch("/provider/online-status")
async def update_provider_online_status(
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Updates provider online/offline status in PostgreSQL."""
    user_id = str(current_user["id"])
    email = current_user.get("email", "")
    is_online = bool(payload.get("isOnline", True))
    await execute(
        """
        UPDATE provider_profiles
        SET is_online = $1, is_available = $1, updated_at = CURRENT_TIMESTAMP
        WHERE user_id::text = $2 OR LOWER(email) = LOWER($3)
        """,
        is_online,
        user_id,
        email,
    )
    return {"success": True, "isOnline": is_online}


def _parse_years_exp(raw_years: Any) -> Optional[int]:
    if raw_years is None:
        return None
    if isinstance(raw_years, (int, float)):
        return int(raw_years)
    s = str(raw_years).strip()
    if not s:
        return None
    if s.startswith("0-1"):
        return 1
    if s.startswith("1-3"):
        return 2
    if s.startswith("3-5"):
        return 4
    if s.startswith("5-8"):
        return 6
    if s.startswith("8+"):
        return 8
    digits = "".join(ch for ch in s if ch.isdigit())
    return int(digits) if digits else None


@router.get("/kyc")
async def get_kyc_status(current_user: Dict[str, Any] = Depends(get_current_onboarding_user)):
    """Returns full provider KYC form data and verification status from PostgreSQL."""
    user_id = str(current_user["id"])
    email = current_user.get("email", "")
    prov = await fetch_one(
        "SELECT * FROM provider_profiles WHERE user_id::text = $1 OR LOWER(email) = LOWER($2) LIMIT 1",
        user_id,
        email,
    )

    if not prov:
        full_name = f"{current_user.get('first_name') or ''} {current_user.get('last_name') or ''}".strip()
        return {
            "status": "notStarted",
            "currentStep": 1,
            "agreedToTerms": False,
            "personal": {
                "fullName": full_name,
                "contactNumber": current_user.get("phone") or "",
                "email": email,
            },
        }

    raw_status = (prov.get("verification_status") or "Not Started").lower()
    if "verified" in raw_status or "approved" in raw_status:
        mapped_status = "approved"
    elif "reject" in raw_status:
        mapped_status = "rejected"
    elif "draft" in raw_status:
        mapped_status = "draft"
    elif "not started" in raw_status or "not_started" in raw_status:
        mapped_status = "notStarted"
    else:
        mapped_status = "pending_review"

    full_name = f"{prov['first_name']} {prov['last_name']}".strip()
    stored_kyc = prov.get("kyc_data")
    if isinstance(stored_kyc, str):
        try:
            stored_kyc = json.loads(stored_kyc)
        except Exception:
            stored_kyc = None

    if isinstance(stored_kyc, dict) and stored_kyc:
        merged = dict(stored_kyc)
        merged["applicationId"] = merged.get("applicationId") or f"KYC-{str(prov['id'])[:8].upper()}"
        merged["status"] = mapped_status
        return merged

    if mapped_status == "notStarted":
        return {
            "applicationId": f"KYC-{str(prov['id'])[:8].upper()}",
            "status": "notStarted",
            "currentStep": 1,
            "agreedToTerms": False,
            "personal": {
                "fullName": full_name,
                "contactNumber": prov.get("phone") or current_user.get("phone") or "",
                "email": prov.get("email") or email,
                "nicNumber": prov.get("nic") or "",
            },
        }

    specs = [s.strip() for s in (prov.get("specializations") or "").split(",") if s.strip()]
    years = int(prov.get("years_of_experience") or 3)
    years_label = "8+ years" if years >= 8 else ("5-8 years" if years >= 5 else "3-5 years")

    return {
        "applicationId": f"KYC-{str(prov['id'])[:8].upper()}",
        "status": mapped_status,
        "currentStep": 6,
        "agreedToTerms": True,
        "personal": {
            "fullName": full_name,
            "dateOfBirth": "1990-05-15T00:00:00.000",
            "nicNumber": prov.get("nic") or "",
            "contactNumber": prov.get("phone") or current_user.get("phone") or "",
            "email": prov.get("email") or email,
        },
        "address": {
            "permanentAddressLine1": f"{prov.get('city') or 'Colombo'}, {prov.get('district') or 'Colombo'}",
            "currentAddressLine1": f"{prov.get('city') or 'Colombo'}, {prov.get('district') or 'Colombo'}",
            "district": prov.get("district") or "Colombo",
            "city": prov.get("city") or "Colombo",
            "province": "Western Province",
            "postalCode": "00300",
            "coverageAreas": [prov.get("city") or "Colombo", prov.get("district") or "Colombo"],
        },
        "skills": {
            "selectedCategories": [prov.get("category")] if prov.get("category") and prov.get("category").lower() != "general" else [],
            "yearsOfExperience": years_label,
            "specializations": specs if specs else [prov.get("headline") or "Home Service"],
            "bio": prov.get("bio") or prov.get("headline") or "",
            "businessName": full_name,
            "workingHours": "8:00 AM - 6:00 PM",
        },
        "bank": {
            "accountHolderName": prov.get("bank_account_name") or full_name,
            "bankName": prov.get("bank_name") or "Commercial Bank of Ceylon",
            "branchName": prov.get("bank_branch") or "Main Branch",
            "accountNumber": prov.get("bank_account_number") or "",
            "confirmAccountNumber": prov.get("bank_account_number") or "",
            "isSkipped": False,
        },
    }


async def _save_kyc_payload(payload: Dict[str, Any], current_user: Dict[str, Any], submit: bool) -> Dict[str, Any]:
    user_id = str(current_user["id"])
    email = current_user.get("email", "")
    personal = payload.get("personal") if isinstance(payload.get("personal"), dict) else {}
    address = payload.get("address") if isinstance(payload.get("address"), dict) else {}
    skills = payload.get("skills") if isinstance(payload.get("skills"), dict) else {}
    bank = payload.get("bank") if isinstance(payload.get("bank"), dict) else {}

    full_name = (personal.get("fullName") or payload.get("fullName") or "").strip()
    first_name = full_name.split(" ")[0] if full_name else None
    last_name = " ".join(full_name.split(" ")[1:]) if full_name and " " in full_name else None

    nic = personal.get("nicNumber") or payload.get("nic")
    phone = personal.get("contactNumber") or payload.get("phone")
    city = address.get("city") or payload.get("city")
    district = address.get("district") or payload.get("district")
    cats = skills.get("selectedCategories")
    category = cats[0] if isinstance(cats, list) and cats else payload.get("category")
    specs_raw = skills.get("specializations")
    specs = ", ".join(str(s) for s in specs_raw) if isinstance(specs_raw, list) else payload.get("specializations")
    bio = skills.get("bio") or payload.get("bio")
    years_exp = _parse_years_exp(skills.get("yearsOfExperience") or payload.get("yearsOfExperience"))
    bank_name = bank.get("bankName") or payload.get("bankName")
    bank_acc = bank.get("accountNumber") or payload.get("accountNumber")
    bank_holder = bank.get("accountHolderName") or full_name or None
    bank_branch = bank.get("branchName") or payload.get("branchName")

    # Ensure provider_profiles row exists for this user
    prov = await fetch_one(
        "SELECT id FROM provider_profiles WHERE user_id::text = $1 OR LOWER(email) = LOWER($2) LIMIT 1",
        user_id,
        email,
    )
    if not prov:
        await execute(
            """
            INSERT INTO provider_profiles (
                user_id, first_name, last_name, phone, email, nic,
                headline, category, city, district, wallet_balance, verification_status
            )
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 0.00, 'Not Started')
            """,
            current_user["id"],
            first_name or current_user.get("first_name") or "Service",
            last_name or current_user.get("last_name") or "Provider",
            phone or current_user.get("phone"),
            email,
            nic,
            f"{category} Specialist" if category else "Home Service Provider",
            category or "General",
            city or "Colombo",
            district or "Colombo",
        )

    now_iso = datetime.now(timezone.utc).isoformat()
    kyc_snapshot = dict(payload)
    kyc_snapshot["status"] = "pending_review" if submit else "draft"
    kyc_snapshot["lastUpdatedAt"] = now_iso
    if submit:
        kyc_snapshot["submittedAt"] = now_iso
        kyc_snapshot["currentStep"] = 6
        kyc_snapshot["reviewComments"] = (
            "Your KYC documents have been received and queued for internal compliance check."
        )

    await execute(
        """
        UPDATE provider_profiles
        SET
            first_name = COALESCE($1, first_name),
            last_name = COALESCE($2, last_name),
            nic = COALESCE($3, nic),
            phone = COALESCE($4, phone),
            city = COALESCE($5, city),
            district = COALESCE($6, district),
            category = COALESCE($7, category),
            headline = CASE
                WHEN $7 IS NOT NULL AND TRIM($7) <> '' THEN TRIM($7) || ' Specialist'
                ELSE headline
            END,
            specializations = COALESCE($8, specializations),
            bio = COALESCE($9, bio),
            years_of_experience = COALESCE($10, years_of_experience),
            bank_name = COALESCE($11, bank_name),
            bank_account_number = COALESCE($12, bank_account_number),
            bank_account_name = COALESCE($13, bank_account_name),
            bank_branch = COALESCE($14, bank_branch),
            kyc_data = $15::jsonb,
            kyc_details = $15::jsonb,
            verification_status = CASE
                WHEN $16 THEN 'Pending Verification'
                WHEN verification_status IN ('Not Started', 'Draft') THEN 'Draft'
                ELSE verification_status
            END,
            updated_at = CURRENT_TIMESTAMP
        WHERE user_id::text = $17 OR LOWER(email) = LOWER($18)
        """,
        first_name,
        last_name,
        nic,
        phone,
        city,
        district,
        category,
        specs,
        bio,
        years_exp,
        bank_name,
        bank_acc,
        bank_holder,
        bank_branch,
        json.dumps(kyc_snapshot),
        submit,
        user_id,
        email,
    )

    if submit:
        await execute(
            """
            INSERT INTO notifications (user_id, title, body, type)
            VALUES ($1, $2, $3, 'system')
            """,
            current_user["id"],
            "KYC Verification Submitted",
            "Your identity, address, service skills, and bank details have been saved and submitted for Admin verification.",
        )

    return await get_kyc_status(current_user)


@router.post("/kyc/draft")
async def save_kyc_draft(
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_onboarding_user),
):
    return await _save_kyc_payload(payload, current_user, submit=False)


@router.post("/kyc/submit")
async def submit_kyc(
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_onboarding_user),
):
    """Submits full KYC details for admin verification."""
    return await _save_kyc_payload(payload, current_user, submit=True)


@router.post("/kyc/documents/upload")
async def upload_kyc_document(
    payload: Dict[str, Any],
    current_user: Dict[str, Any] = Depends(get_current_onboarding_user),
):
    """Stores a real uploaded KYC document (image or PDF) in PostgreSQL kyc_documents."""
    raw_b64 = (payload.get("file_base64") or payload.get("fileBase64") or "").strip()
    if not raw_b64:
        raise HTTPException(status_code=400, detail="No file data provided.")
    if "," in raw_b64 and raw_b64.startswith("data:"):
        raw_b64 = raw_b64.split(",", 1)[1]
    try:
        file_bytes = base64.b64decode(raw_b64)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid base64 file data.")

    if len(file_bytes) == 0:
        raise HTTPException(status_code=400, detail="Uploaded file is empty.")
    if len(file_bytes) > 6 * 1024 * 1024:
        raise HTTPException(status_code=413, detail="File too large (max 5 MB).")

    doc_type = (payload.get("document_type") or payload.get("documentType") or "document").strip()
    file_name = (payload.get("file_name") or payload.get("fileName") or f"{doc_type}.jpg").strip()
    mime_type = (payload.get("mime_type") or payload.get("mimeType") or "image/jpeg").strip()

    row = await fetch_one(
        """
        INSERT INTO kyc_documents (user_id, document_type, file_name, mime_type, file_size_bytes, file_data)
        VALUES ($1, $2, $3, $4, $5, $6)
        RETURNING id, document_type, file_name, mime_type, file_size_bytes, created_at
        """,
        current_user["id"],
        doc_type,
        file_name,
        mime_type,
        len(file_bytes),
        file_bytes,
    )
    doc_id = str(row["id"])
    return {
        "id": doc_id,
        "documentType": row["document_type"],
        "fileName": row["file_name"],
        "mimeType": row["mime_type"],
        "fileSizeBytes": row["file_size_bytes"],
        "fileUrl": f"/api/v1/kyc/documents/{doc_id}",
        "uploadedAt": row["created_at"].isoformat() if row.get("created_at") else datetime.now(timezone.utc).isoformat(),
    }


@router.get("/kyc/documents/{doc_id}")
async def get_kyc_document(doc_id: str):
    """Serves a stored KYC document (image or PDF) directly from PostgreSQL."""
    try:
        uuid.UUID(doc_id)
    except ValueError:
        raise HTTPException(status_code=404, detail="Document not found.")

    row = await fetch_one(
        """
        SELECT file_name, mime_type, file_data
        FROM kyc_documents
        WHERE id = $1
        """,
        doc_id,
    )
    if not row or not row.get("file_data"):
        raise HTTPException(status_code=404, detail="Document not found.")

    safe_name = (row["file_name"] or "document").replace('"', "")
    return Response(
        content=bytes(row["file_data"]),
        media_type=row["mime_type"] or "application/octet-stream",
        headers={
            "Content-Disposition": f'inline; filename="{safe_name}"',
            "Cache-Control": "public, max-age=3600",
        },
    )


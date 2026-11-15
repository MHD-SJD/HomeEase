from fastapi import APIRouter, HTTPException, status, Depends
from typing import Dict, Any, Optional
from app.database import fetch_one, execute
from app.auth import (
    hash_password,
    verify_password,
    create_access_token,
    create_refresh_token,
    decode_token,
    get_current_user,
)
from app.schemas.auth import UserRegister, UserLogin, TokenResponse, UserResponse, ChangePasswordRequest

router = APIRouter(prefix="/auth", tags=["Authentication"])


@router.post("/register", status_code=status.HTTP_201_CREATED)
async def register(payload: Dict[str, Any]):
    """
    Register a new user account (Customer, Service Provider, or Admin).
    Automatically initializes the corresponding profile and wallet records.
    """
    raw_email = payload.get("email", "")
    clean_email = str(raw_email).strip().lower()
    if not clean_email or "@" not in clean_email:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Valid email address is required.",
        )

    password = str(payload.get("password", ""))
    if len(password) < 6:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password must be at least 6 characters long.",
        )

    # 1. Check if email already registered
    existing = await fetch_one("SELECT id, role FROM users WHERE LOWER(email) = $1", clean_email)
    if existing:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email is already registered. Please login.",
        )

    # 2. Extract first and last names
    full_name = payload.get("fullName") or payload.get("full_name") or ""
    first_name = (payload.get("first_name") or payload.get("firstName") or "").strip()
    last_name = (payload.get("last_name") or payload.get("lastName") or "").strip()

    if not first_name and full_name:
        parts = full_name.strip().split()
        first_name = parts[0]
        last_name = " ".join(parts[1:]) if len(parts) > 1 else "User"

    if not first_name:
        first_name = clean_email.split("@")[0].capitalize()
    if not last_name:
        last_name = "User"

    phone = payload.get("phone") or payload.get("contactNumber") or payload.get("contact_number")
    role = payload.get("role") or payload.get("account_type") or "customer"
    if role not in ("customer", "service_provider", "admin"):
        role = "customer"

    # 3. Hash password
    pw_hash = hash_password(password)

    # 4. Insert into users table with approval workflow
    # Customer and Admin are approved immediately without needing admin approval.
    # Service Provider MUST be approved by Admin before they can log in!
    initial_approval = "pending" if role == "service_provider" else "approved"
    initial_active = False if role == "service_provider" else True

    user_record = await fetch_one(
        """
        INSERT INTO users (email, password_hash, first_name, last_name, phone, role, approval_status, is_active)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
        RETURNING id, email, first_name, last_name, phone, role, approval_status, is_active, created_at
        """,
        clean_email,
        pw_hash,
        first_name,
        last_name,
        str(phone).strip() if phone else None,
        role,
        initial_approval,
        initial_active,
    )
    user_id = str(user_record["id"])

    # 5. Initialize Role-specific profile
    if role == "service_provider":
        category = payload.get("category") or payload.get("service") or "Plumber"
        headline = payload.get("headline") or f"Certified {category} Specialist"
        await execute(
            """
            INSERT INTO provider_profiles (
                user_id, first_name, last_name, phone, email, nic,
                headline, category, city, district, wallet_balance, verification_status
            )
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 0.00, 'Pending Verification')
            """,
            user_record["id"],
            first_name,
            last_name,
            str(phone).strip() if phone else None,
            clean_email,
            payload.get("nic"),
            headline,
            category,
            payload.get("city", "Colombo"),
            payload.get("district", "Colombo"),
        )
    else:
        # Customer Profile
        await execute(
            """
            INSERT INTO user_profiles (
                user_id, street_no, city, hometown, full_address, bio
            )
            VALUES ($1, $2, $3, $4, $5, $6)
            """,
            user_record["id"],
            payload.get("street_no"),
            payload.get("city", "Colombo"),
            payload.get("hometown"),
            payload.get("full_address"),
            payload.get("bio", "Customer looking for trusted home services."),
        )

    # 6. Welcome Notification
    await execute(
        """
        INSERT INTO notifications (user_id, title, body, type)
        VALUES ($1, $2, $3, $4)
        """,
        user_record["id"],
        "Welcome to HomeEase!",
        "Your account has been created successfully. Welcome to Sri Lanka's leading on-demand home service ecosystem.",
        "system",
    )

    # 7. Generate JWT Tokens
    token_data = {"sub": user_id, "email": clean_email, "role": role}
    access_token = create_access_token(token_data)
    refresh_token = create_refresh_token(token_data)

    user_out = {
        "id": user_id,
        "email": user_record["email"],
        "first_name": user_record["first_name"],
        "last_name": user_record["last_name"],
        "fullName": f"{user_record['first_name']} {user_record['last_name']}".strip(),
        "phone": user_record["phone"],
        "role": user_record["role"],
        "created_at": user_record["created_at"].isoformat() if user_record["created_at"] else None,
    }

    if initial_approval == "pending":
        return {
            "success": True,
            "requires_approval": True,
            "approval_status": "pending",
            "message": "Registration submitted successfully! Your account is pending Administrator approval. You will receive access once approved by an administrator.",
            "user": user_out,
        }

    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token": access_token,
        "accessToken": access_token,
        "token_type": "bearer",
        "requires_approval": False,
        "approval_status": "approved",
        "user": user_out,
        "provider": user_out if role == "service_provider" else None,
    }


@router.post("/login")
async def login(payload: Dict[str, Any]):
    """
    Authenticate any user (Customer, Service Provider, or Admin) using email and password.
    Returns access tokens, user metadata, and provider profile if applicable.
    """
    raw_email = payload.get("email", "")
    clean_email = str(raw_email).strip().lower()
    password = str(payload.get("password", ""))

    if not clean_email or not password:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Email and password are required.",
        )

    # Fetch user
    user = await fetch_one(
        """
        SELECT id, email, password_hash, first_name, last_name, phone, role, is_active, approval_status, created_at
        FROM users
        WHERE LOWER(email) = $1
        """,
        clean_email,
    )

    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password. Please verify your credentials.",
        )

    if not verify_password(password, user["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password. Please verify your credentials.",
        )

    approval_status = user.get("approval_status") or "approved"
    if approval_status == "pending":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Your registration is currently pending Administrator approval. You will receive access once approved.",
        )
    elif approval_status == "rejected":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Your registration was rejected by the administration. Please contact HomeEase support.",
        )

    if not user.get("is_active", True):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Your account has been suspended by administration. Please contact HomeEase support.",
        )

    user_id = str(user["id"])
    role = user.get("role", "customer")

    token_data = {"sub": user_id, "email": user["email"], "role": role}
    access_token = create_access_token(token_data)
    refresh_token = create_refresh_token(token_data)

    user_out = {
        "id": user_id,
        "email": user["email"],
        "first_name": user["first_name"],
        "last_name": user["last_name"],
        "fullName": f"{user['first_name']} {user['last_name']}".strip(),
        "phone": user["phone"],
        "role": role,
        "created_at": user["created_at"].isoformat() if user["created_at"] else None,
    }

    # Fetch provider specific details if service_provider
    provider_out = None
    if role == "service_provider":
        prov = await fetch_one(
            "SELECT * FROM provider_profiles WHERE user_id::text = $1 OR email = $2",
            user_id, clean_email
        )
        if prov:
            provider_out = {
                "id": str(prov["id"]),
                "name": f"{prov['first_name']} {prov['last_name']}".strip(),
                "phone": prov["phone"] or user["phone"],
                "email": prov["email"] or user["email"],
                "category": prov["category"],
                "verificationStatus": prov["verification_status"],
                "walletBalance": float(prov["wallet_balance"] or 0),
                "isOnline": prov["is_online"],
            }

    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token": access_token,
        "accessToken": access_token,
        "token_type": "bearer",
        "user": user_out,
        "provider": provider_out,
    }


@router.get("/me")
async def get_current_user_info(current_user: Dict[str, Any] = Depends(get_current_user)):
    """Returns the authenticated user's account details."""
    user_id = str(current_user["id"])
    role = current_user.get("role", "customer")
    return {
        "id": user_id,
        "email": current_user["email"],
        "first_name": current_user["first_name"],
        "last_name": current_user["last_name"],
        "fullName": f"{current_user['first_name']} {current_user['last_name']}".strip(),
        "phone": current_user["phone"],
        "role": role,
    }


@router.post("/logout")
async def logout():
    """Client logout confirmation."""
    return {"message": "Logged out successfully"}


@router.post("/change-password")
async def change_password(
    payload: ChangePasswordRequest,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Secure password update for authenticated users."""
    user = await fetch_one(
        "SELECT password_hash FROM users WHERE id::text = $1",
        str(current_user["id"]),
    )
    if not user or not verify_password(payload.old_password, user["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Current password is incorrect.",
        )

    new_hash = hash_password(payload.new_password)
    await execute(
        "UPDATE users SET password_hash = $1, updated_at = CURRENT_TIMESTAMP WHERE id::text = $2",
        new_hash,
        str(current_user["id"]),
    )
    return {"message": "Password changed successfully."}


@router.post("/social-login")
async def social_login(payload: Dict[str, Any]):
    """
    Authenticate or automatically register a user via Google, Facebook, or Apple OAuth.
    Supports both Customer and Service Provider roles.
    If role == 'service_provider', enforces pending approval workflow unless previously approved.
    """
    provider = str(payload.get("provider", "google")).strip().lower()
    if provider not in ("google", "facebook", "apple"):
        provider = "google"

    raw_email = payload.get("email", "")
    clean_email = str(raw_email).strip().lower()
    if not clean_email or "@" not in clean_email:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Valid email address is required for social authentication.",
        )

    role = payload.get("role") or payload.get("account_type") or "customer"
    if role not in ("customer", "service_provider", "admin"):
        role = "customer"

    social_id = str(payload.get("socialId") or payload.get("social_id") or "")
    avatar_url = payload.get("avatarUrl") or payload.get("avatar_url") or payload.get("photoUrl")
    phone = payload.get("phone") or payload.get("contactNumber")

    full_name = payload.get("fullName") or payload.get("name") or payload.get("full_name") or ""
    first_name = (payload.get("first_name") or payload.get("firstName") or "").strip()
    last_name = (payload.get("last_name") or payload.get("lastName") or "").strip()

    if not first_name and full_name:
        parts = full_name.strip().split()
        first_name = parts[0]
        last_name = " ".join(parts[1:]) if len(parts) > 1 else "User"

    if not first_name:
        first_name = clean_email.split("@")[0].capitalize()
    if not last_name:
        last_name = "User"

    # Check if user already exists
    user = await fetch_one(
        """
        SELECT id, email, first_name, last_name, phone, role, is_active, approval_status, auth_provider, avatar_url, created_at
        FROM users
        WHERE LOWER(email) = $1
        """,
        clean_email,
    )

    if user:
        user_id = str(user["id"])
        user_role = user.get("role", role)
        approval_status = user.get("approval_status") or "approved"

        # Check approval status
        if approval_status == "pending":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Your registration is currently pending Administrator approval. You will receive access once approved by an administrator.",
            )
        elif approval_status == "rejected":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Your registration was rejected by the administration. Please contact HomeEase support.",
            )

        if not user.get("is_active", True):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Your account has been suspended by administration. Please contact HomeEase support.",
            )

        # Update avatar or social info if provided
        if avatar_url or social_id:
            await execute(
                """
                UPDATE users
                SET avatar_url = COALESCE($1, avatar_url),
                    social_id = COALESCE($2, social_id),
                    auth_provider = COALESCE(auth_provider, $3),
                    updated_at = CURRENT_TIMESTAMP
                WHERE id = $4
                """,
                avatar_url,
                social_id if social_id else None,
                provider,
                user["id"],
            )

        token_data = {"sub": user_id, "email": user["email"], "role": user_role}
        access_token = create_access_token(token_data)
        refresh_token = create_refresh_token(token_data)

        user_out = {
            "id": user_id,
            "email": user["email"],
            "first_name": user["first_name"],
            "last_name": user["last_name"],
            "fullName": f"{user['first_name']} {user['last_name']}".strip(),
            "phone": user["phone"],
            "role": user_role,
            "auth_provider": user.get("auth_provider") or provider,
            "avatar_url": avatar_url or user.get("avatar_url"),
            "created_at": user["created_at"].isoformat() if user["created_at"] else None,
        }

        provider_out = None
        if user_role == "service_provider":
            prov = await fetch_one(
                "SELECT * FROM provider_profiles WHERE user_id::text = $1 OR email = $2",
                user_id, clean_email
            )
            if prov:
                provider_out = {
                    "id": str(prov["id"]),
                    "name": f"{prov['first_name']} {prov['last_name']}".strip(),
                    "phone": prov["phone"] or user["phone"],
                    "email": prov["email"] or user["email"],
                    "category": prov["category"],
                    "verificationStatus": prov["verification_status"],
                    "walletBalance": float(prov["wallet_balance"] or 0),
                    "isOnline": prov["is_online"],
                }

        return {
            "access_token": access_token,
            "refresh_token": refresh_token,
            "token": access_token,
            "accessToken": access_token,
            "token_type": "bearer",
            "is_new_user": False,
            "user": user_out,
            "provider": provider_out,
        }

    # User does NOT exist: Automatically register new user via Google/Facebook/Apple
    import secrets
    random_pw = secrets.token_urlsafe(16)
    pw_hash = hash_password(random_pw)

    initial_approval = "pending" if role == "service_provider" else "approved"
    initial_active = False if role == "service_provider" else True

    user_record = await fetch_one(
        """
        INSERT INTO users (
            email, password_hash, first_name, last_name, phone, role,
            approval_status, is_active, auth_provider, social_id, avatar_url
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
        RETURNING id, email, first_name, last_name, phone, role, approval_status, is_active, auth_provider, avatar_url, created_at
        """,
        clean_email,
        pw_hash,
        first_name,
        last_name,
        str(phone).strip() if phone else None,
        role,
        initial_approval,
        initial_active,
        provider,
        social_id if social_id else None,
        avatar_url,
    )
    user_id = str(user_record["id"])

    # Create profile
    if role == "service_provider":
        category = payload.get("category") or payload.get("service") or "Plumber"
        headline = payload.get("headline") or f"Certified {category} Specialist"
        await execute(
            """
            INSERT INTO provider_profiles (
                user_id, first_name, last_name, phone, email, nic,
                headline, category, city, district, wallet_balance, verification_status, avatar_url
            )
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 0.00, 'Pending Verification', $11)
            """,
            user_record["id"],
            first_name,
            last_name,
            str(phone).strip() if phone else None,
            clean_email,
            payload.get("nic"),
            headline,
            category,
            payload.get("city", "Colombo"),
            payload.get("district", "Colombo"),
            avatar_url,
        )
    else:
        # Customer Profile
        await execute(
            """
            INSERT INTO user_profiles (
                user_id, street_no, city, hometown, full_address, bio, avatar_url
            )
            VALUES ($1, $2, $3, $4, $5, $6, $7)
            """,
            user_record["id"],
            payload.get("street_no"),
            payload.get("city", "Colombo"),
            payload.get("hometown"),
            payload.get("full_address"),
            payload.get("bio", "HomeEase customer signed up via " + provider.capitalize()),
            avatar_url,
        )

    # Welcome notification
    await execute(
        """
        INSERT INTO notifications (user_id, title, body, type)
        VALUES ($1, $2, $3, $4)
        """,
        user_record["id"],
        f"Welcome to HomeEase via {provider.capitalize()}!",
        f"Your account was created via {provider.capitalize()}. Welcome to Sri Lanka's leading on-demand home service platform.",
        "system",
    )

    user_out = {
        "id": user_id,
        "email": user_record["email"],
        "first_name": user_record["first_name"],
        "last_name": user_record["last_name"],
        "fullName": f"{user_record['first_name']} {user_record['last_name']}".strip(),
        "phone": user_record["phone"],
        "role": user_record["role"],
        "auth_provider": provider,
        "avatar_url": avatar_url,
        "created_at": user_record["created_at"].isoformat() if user_record["created_at"] else None,
    }

    if initial_approval == "pending":
        return {
            "success": True,
            "is_new_user": True,
            "requires_approval": True,
            "approval_status": "pending",
            "message": f"Registration via {provider.capitalize()} submitted successfully! Your account is pending Administrator approval. You will receive access once approved by an administrator.",
            "user": user_out,
        }

    token_data = {"sub": user_id, "email": clean_email, "role": role}
    access_token = create_access_token(token_data)
    refresh_token = create_refresh_token(token_data)

    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token": access_token,
        "accessToken": access_token,
        "token_type": "bearer",
        "is_new_user": True,
        "requires_approval": False,
        "approval_status": "approved",
        "user": user_out,
        "provider": user_out if role == "service_provider" else None,
    }

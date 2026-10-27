from fastapi import APIRouter, HTTPException, status, Depends
from typing import Dict, Any
from app.database import fetch_one, execute
from app.auth import (
    hash_password,
    verify_password,
    create_access_token,
    create_refresh_token,
    decode_token,
    get_current_user,
)
from app.schemas.auth import UserRegister, UserLogin, TokenResponse, UserResponse

router = APIRouter(prefix="/auth", tags=["Authentication"])


@router.post("/register", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
async def register(payload: UserRegister):
    """
    Register a new customer account with their profile details.
    Creates records in `users` and `user_profiles`, and sends a welcome notification.
    """
    clean_email = payload.email.strip().lower()

    # 1. Check if email already registered
    existing = await fetch_one("SELECT id FROM users WHERE LOWER(email) = $1", clean_email)
    if existing:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email is already registered. Please login.",
        )

    # 2. Extract first and last names
    first_name = (payload.first_name or "").strip()
    last_name = (payload.last_name or "").strip()
    if not first_name and payload.full_name:
        parts = payload.full_name.strip().split()
        first_name = parts[0]
        last_name = " ".join(parts[1:]) if len(parts) > 1 else "User"

    if not first_name:
        first_name = clean_email.split("@")[0].capitalize()
    if not last_name:
        last_name = "User"

    # 3. Hash password
    pw_hash = hash_password(payload.password)

    # 4. Insert into users table
    user_record = await fetch_one(
        """
        INSERT INTO users (email, password_hash, first_name, last_name, phone, role)
        VALUES ($1, $2, $3, $4, $5, $6)
        RETURNING id, email, first_name, last_name, phone, role, created_at
        """,
        clean_email,
        pw_hash,
        first_name,
        last_name,
        payload.phone.strip() if payload.phone else None,
        payload.account_type or "customer",
    )
    user_id = str(user_record["id"])

    # 5. Insert initial profile
    await execute(
        """
        INSERT INTO user_profiles (
            user_id, street_no, city, hometown, full_address, bio
        )
        VALUES ($1, $2, $3, $4, $5, $6)
        """,
        user_record["id"],
        payload.street_no,
        payload.city or "Colombo",
        payload.hometown,
        payload.full_address,
        payload.full_address or "",
    )

    # 6. Welcome notification in inbox
    await execute(
        """
        INSERT INTO notifications (user_id, title, body, type)
        VALUES ($1, $2, $3, $4)
        """,
        user_record["id"],
        "Welcome to Home Ease!",
        "Your account has been created. You can now easily find verified caregivers and book home services instantly.",
        "system",
    )

    # 7. Generate JWT tokens
    token_data = {"sub": user_id, "email": clean_email, "role": user_record["role"]}
    access_token = create_access_token(token_data)
    refresh_token = create_refresh_token(token_data)

    user_resp = UserResponse(
        id=user_id,
        email=user_record["email"],
        first_name=user_record["first_name"],
        last_name=user_record["last_name"],
        phone=user_record.get("phone"),
        role=user_record.get("role", "customer"),
        created_at=user_record.get("created_at"),
    )

    return TokenResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        user=user_resp,
    )


@router.post("/login", response_model=TokenResponse)
async def login(payload: UserLogin):
    """
    Authenticates a user with email and password and returns JWT tokens.
    """
    clean_email = payload.email.strip().lower()
    user = await fetch_one(
        """
        SELECT id, email, password_hash, first_name, last_name, phone, role, is_active, created_at
        FROM users
        WHERE LOWER(email) = $1
        """,
        clean_email,
    )
    if not user or not verify_password(payload.password, user["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email or password. Please try again.",
        )

    if not user.get("is_active", True):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Your account has been deactivated. Please contact support.",
        )

    user_id = str(user["id"])
    token_data = {"sub": user_id, "email": user["email"], "role": user["role"]}
    access_token = create_access_token(token_data)
    refresh_token = create_refresh_token(token_data)

    user_resp = UserResponse(
        id=user_id,
        email=user["email"],
        first_name=user["first_name"],
        last_name=user["last_name"],
        phone=user.get("phone"),
        role=user.get("role", "customer"),
        created_at=user.get("created_at"),
    )

    return TokenResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        user=user_resp,
    )


@router.get("/me", response_model=UserResponse)
async def get_me(current_user: Dict[str, Any] = Depends(get_current_user)):
    """
    Retrieves the currently authenticated user details.
    """
    return UserResponse(
        id=str(current_user["id"]),
        email=current_user["email"],
        first_name=current_user["first_name"],
        last_name=current_user["last_name"],
        phone=current_user.get("phone"),
        role=current_user.get("role", "customer"),
        created_at=current_user.get("created_at"),
    )


@router.post("/refresh")
async def refresh_token(payload: Dict[str, str]):
    """
    Refreshes an access token using a valid refresh token.
    """
    ref_token = payload.get("refresh_token")
    if not ref_token:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="refresh_token is required")

    decoded = decode_token(ref_token)
    if decoded.get("type") != "refresh":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token type")

    user_id = decoded.get("sub")
    user = await fetch_one("SELECT id, email, role FROM users WHERE id = $1 AND is_active = TRUE", user_id)
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")

    new_access_token = create_access_token({
        "sub": str(user["id"]),
        "email": user["email"],
        "role": user["role"],
    })
    return {"access_token": new_access_token, "token_type": "bearer"}


@router.post("/change-password")
async def change_password(
    payload: Dict[str, str],
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Allows the authenticated customer to update their account password.
    """
    old_pw = payload.get("old_password")
    new_pw = payload.get("new_password")
    if not old_pw or not new_pw:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Both old_password and new_password are required.",
        )
    if len(new_pw) < 6:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="New password must be at least 6 characters long.",
        )

    user = await fetch_one("SELECT password_hash FROM users WHERE id = $1", current_user["id"])
    if not user or not verify_password(old_pw, user["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Current password entered is incorrect.",
        )

    new_hash = hash_password(new_pw)
    await execute("UPDATE users SET password_hash = $1, updated_at = CURRENT_TIMESTAMP WHERE id = $2", new_hash, current_user["id"])
    return {"message": "Password updated successfully."}


@router.post("/logout")
async def logout(current_user: Dict[str, Any] = Depends(get_current_user)):
    """
    Gracefully logs out the authenticated customer session.
    """
    return {"message": "Successfully logged out.", "user_id": str(current_user["id"])}

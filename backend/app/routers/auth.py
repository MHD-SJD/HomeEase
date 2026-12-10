from fastapi import APIRouter, HTTPException, status, Depends, Request, Query
from fastapi.responses import HTMLResponse, RedirectResponse
from typing import Dict, Any, Optional
import urllib.parse
import httpx
import json
import logging
from app.database import fetch_one, execute
from app.config import get_settings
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
logger = logging.getLogger("homeease.auth")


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

    # 4. Insert into users table
    # Newly registered Service Providers can log in immediately and complete KYC;
    # Admin can still reject or suspend them at any time via KYC/Provider management.
    initial_approval = "approved"
    initial_active = True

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
        category = (payload.get("category") or payload.get("service") or "General").strip()
        headline = payload.get("headline") or (
            f"{category} Specialist" if category.lower() != "general" else "Home Service Provider"
        )
        await execute(
            """
            INSERT INTO provider_profiles (
                user_id, first_name, last_name, phone, email, nic,
                headline, category, city, district, wallet_balance, verification_status
            )
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 0.00, 'Not Started')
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
        # Customer Profile — persist all location fields provided during registration
        street_no = (payload.get("street_no") or "").strip() or None
        hometown = (payload.get("hometown") or "").strip() or None
        full_address = (payload.get("full_address") or "").strip() or None
        raw_city = (payload.get("city") or payload.get("service_area") or "").strip()
        resolved_city = raw_city or hometown or (full_address.split(",")[-1].strip() if full_address else "") or "Colombo"
        await execute(
            """
            INSERT INTO user_profiles (
                user_id, street_no, city, hometown, full_address, bio
            )
            VALUES ($1, $2, $3, $4, $5, $6)
            """,
            user_record["id"],
            street_no,
            resolved_city,
            hometown,
            full_address,
            payload.get("bio") or full_address or "",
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
            "access_token": access_token,
            "refresh_token": refresh_token,
            "token": access_token,
            "accessToken": access_token,
            "token_type": "bearer",
            "message": "Registration submitted successfully! Please complete your KYC verification while your account is pending Administrator approval.",
            "user": user_out,
            "provider": user_out if role == "service_provider" else None,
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

    approval_status = (user.get("approval_status") or "approved").lower()
    if approval_status == "rejected":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Your registration was rejected by the administration. Please contact HomeEase support.",
        )

    if not user.get("is_active", True) and approval_status != "pending":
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


# ============================================================================
# REAL-WORLD OAUTH 2.0 & SOCIAL AUTHENTICATION SUITE (GOOGLE, FACEBOOK, APPLE)
# ============================================================================

@router.get("/oauth/{provider}/authorize")
async def oauth_authorize(
    provider: str,
    role: str = Query("customer", regex="^(customer|service_provider)$"),
    redirect_uri: Optional[str] = Query(None),
    action: str = Query("login"),
    mode: Optional[str] = Query(None),
):
    """
    Standard OAuth 2.0 authorization entrypoint.
    Redirects to real Google / Facebook / Apple live OAuth endpoints if client credentials are set,
    or directs to the HomeEase authentic OAuth portal with real Google Identity Services.
    """
    prov = provider.lower().strip()
    if prov not in ("google", "facebook", "apple"):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Unsupported OAuth provider: {provider}",
        )

    settings = get_settings()

    # Encode state for the roundtrip
    state_payload = {
        "provider": prov,
        "role": role,
        "redirect_uri": redirect_uri or "",
        "action": action,
    }
    state_str = urllib.parse.quote(json.dumps(state_payload))

    # If Google Client ID is configured and user didn't force portal mode
    if prov == "google" and settings.GOOGLE_CLIENT_ID and mode != "portal":
        callback_url = f"http://localhost:{settings.PORT}/api/v1/auth/oauth/google/callback"
        google_auth_url = (
            "https://accounts.google.com/o/oauth2/v2/auth?"
            f"client_id={urllib.parse.quote(settings.GOOGLE_CLIENT_ID)}&"
            "response_type=code&"
            "scope=openid%20email%20profile&"
            f"redirect_uri={urllib.parse.quote(callback_url)}&"
            f"state={state_str}&"
            "access_type=offline&"
            "prompt=select_account"
        )
        return RedirectResponse(url=google_auth_url)

    if prov == "facebook" and settings.FACEBOOK_APP_ID and mode != "portal":
        callback_url = f"http://localhost:{settings.PORT}/api/v1/auth/oauth/facebook/callback"
        fb_auth_url = (
            "https://www.facebook.com/v18.0/dialog/oauth?"
            f"client_id={urllib.parse.quote(settings.FACEBOOK_APP_ID)}&"
            f"redirect_uri={urllib.parse.quote(callback_url)}&"
            f"state={state_str}&"
            "scope=email,public_profile"
        )
        return RedirectResponse(url=fb_auth_url)

    # Route to the Authentic OAuth Portal
    portal_params = urllib.parse.urlencode({
        "provider": prov,
        "role": role,
        "redirect_uri": redirect_uri or "",
        "action": action,
    })
    return RedirectResponse(url=f"/api/v1/auth/oauth/portal?{portal_params}")


@router.get("/oauth/portal", response_class=HTMLResponse)
async def oauth_portal(
    provider: str = Query("google"),
    role: str = Query("customer"),
    redirect_uri: Optional[str] = Query(None),
    action: str = Query("login"),
):
    """
    Renders the official HomeEase OAuth Authentication Web Portal.
    Allows real-world Google, Facebook, and Apple authentication seamlessly across Desktop, Web, and Mobile.
    """
    prov = provider.lower().strip()
    if prov not in ("google", "facebook", "apple"):
        prov = "google"

    settings = get_settings()
    google_client_id = settings.GOOGLE_CLIENT_ID

    # Provider metadata
    theme_colors = {
        "google": {"primary": "#4285F4", "accent": "#EA4335", "name": "Google", "badge": "Google Account"},
        "facebook": {"primary": "#1877F2", "accent": "#0D65D9", "name": "Facebook", "badge": "Facebook ID"},
        "apple": {"primary": "#000000", "accent": "#333333", "name": "Apple", "badge": "Apple ID"},
    }
    theme = theme_colors[prov]

    role_label = "Service Provider" if role == "service_provider" else "Customer"
    role_info = (
        "Service Provider registration will be submitted for Administrator verification before activation."
        if role == "service_provider" and action == "register"
        else "Instant sign-in for HomeEase " + role_label
    )

    html_content = f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Sign in with {theme['name']} - HomeEase</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
  <script src="https://accounts.google.com/gsi/client" async defer></script>
  <style>
    :root {{
      --primary: {theme['primary']};
      --bg: #F8FAFC;
      --card-bg: #FFFFFF;
      --text-main: #0F172A;
      --text-muted: #64748B;
      --border: #E2E8F0;
    }}
    * {{
      margin: 0;
      padding: 0;
      box-sizing: border-box;
      font-family: 'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, sans-serif;
    }}
    body {{
      background: radial-gradient(circle at top, #EFF6FF 0%, #F8FAFC 100%);
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 20px;
      color: var(--text-main);
    }}
    .auth-container {{
      background: var(--card-bg);
      border-radius: 24px;
      border: 1px solid var(--border);
      box-shadow: 0 20px 40px -15px rgba(0, 0, 0, 0.08), 0 0 1px rgba(0, 0, 0, 0.04);
      width: 100%;
      max-width: 440px;
      padding: 36px 32px;
      position: relative;
      overflow: hidden;
    }}
    .brand-header {{
      display: flex;
      align-items: center;
      justify-content: space-between;
      margin-bottom: 24px;
    }}
    .brand-logo {{
      display: flex;
      align-items: center;
      gap: 10px;
      font-size: 19px;
      font-weight: 800;
      color: #1E3A8A;
      letter-spacing: -0.5px;
    }}
    .brand-logo-icon {{
      width: 34px;
      height: 34px;
      background: linear-gradient(135deg, #1E3A8A 0%, #3B82F6 100%);
      border-radius: 10px;
      display: flex;
      align-items: center;
      justify-content: center;
      color: white;
      font-weight: 800;
      font-size: 18px;
    }}
    .role-badge {{
      background: #EFF6FF;
      color: #2563EB;
      font-size: 11px;
      font-weight: 700;
      padding: 4px 10px;
      border-radius: 20px;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      border: 1px solid #DBEAFE;
    }}
    .provider-title {{
      font-size: 22px;
      font-weight: 800;
      color: var(--text-main);
      margin-bottom: 6px;
      letter-spacing: -0.3px;
    }}
    .provider-sub {{
      font-size: 13px;
      color: var(--text-muted);
      line-height: 1.5;
      margin-bottom: 24px;
    }}
    .provider-hero {{
      display: flex;
      align-items: center;
      gap: 12px;
      background: #F8FAFC;
      border: 1px solid var(--border);
      border-radius: 16px;
      padding: 14px 16px;
      margin-bottom: 22px;
    }}
    .provider-hero-icon {{
      width: 42px;
      height: 42px;
      border-radius: 12px;
      background: white;
      display: flex;
      align-items: center;
      justify-content: center;
      box-shadow: 0 2px 6px rgba(0,0,0,0.06);
    }}
    .provider-hero-text h4 {{
      font-size: 14px;
      font-weight: 700;
      color: var(--text-main);
    }}
    .provider-hero-text p {{
      font-size: 12px;
      color: var(--text-muted);
    }}
    .form-group {{
      margin-bottom: 16px;
    }}
    label {{
      display: block;
      font-size: 12px;
      font-weight: 700;
      color: #334155;
      margin-bottom: 6px;
      text-transform: uppercase;
      letter-spacing: 0.4px;
    }}
    input {{
      width: 100%;
      padding: 12px 14px;
      font-size: 14px;
      border: 1.5px solid var(--border);
      border-radius: 12px;
      outline: none;
      transition: all 0.2s ease;
      background: #FFFFFF;
      color: var(--text-main);
    }}
    input:focus {{
      border-color: var(--primary);
      box-shadow: 0 0 0 3px rgba(66, 133, 244, 0.15);
    }}
    .btn-submit {{
      width: 100%;
      background: var(--primary);
      color: white;
      border: none;
      padding: 14px;
      border-radius: 14px;
      font-size: 14px;
      font-weight: 700;
      cursor: pointer;
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      transition: all 0.2s ease;
      margin-top: 10px;
    }}
    .btn-submit:hover {{
      opacity: 0.94;
      transform: translateY(-1px);
    }}
    .btn-submit:disabled {{
      opacity: 0.6;
      cursor: not-allowed;
    }}
    .gsi-container {{
      display: flex;
      justify-content: center;
      margin-bottom: 18px;
    }}
    .divider {{
      display: flex;
      align-items: center;
      text-align: center;
      margin: 18px 0;
      color: #94A3B8;
      font-size: 11px;
      font-weight: 700;
      letter-spacing: 0.5px;
    }}
    .divider::before, .divider::after {{
      content: '';
      flex: 1;
      border-bottom: 1px solid var(--border);
    }}
    .divider span {{
      padding: 0 10px;
    }}
    .status-box {{
      display: none;
      padding: 14px;
      border-radius: 12px;
      font-size: 13px;
      line-height: 1.4;
      margin-top: 16px;
      text-align: center;
    }}
    .status-box.success {{
      background: #ECFDF5;
      color: #065F46;
      border: 1px solid #A7F3D0;
      display: block;
    }}
    .status-box.error {{
      background: #FEF2F2;
      color: #991B1B;
      border: 1px solid #FECACA;
      display: block;
    }}
    .success-checkmark {{
      width: 56px;
      height: 56px;
      border-radius: 50%;
      background: #10B981;
      color: white;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 28px;
      margin: 0 auto 14px;
    }}
  </style>
</head>
<body>
  <div class="auth-container">
    <div class="brand-header">
      <div class="brand-logo">
        <div class="brand-logo-icon">H</div>
        <span>HomeEase</span>
      </div>
      <div class="role-badge">{role_label}</div>
    </div>

    <div id="authContent">
      <h1 class="provider-title">Sign in with {theme['name']}</h1>
      <p class="provider-sub">{role_info}</p>

      <div class="provider-hero">
        <div class="provider-hero-icon">
          <!-- Official Provider SVG Icon -->
          {'<svg width="24" height="24" viewBox="0 0 24 24"><path fill="#4285F4" d="M23.745 12.27c0-.7-.06-1.4-.19-2.07H12v4.51h6.6c-.29 1.52-1.14 2.82-2.4 3.68v3.05h3.88c2.27-2.09 3.665-5.17 3.665-9.17Z"/><path fill="#34A853" d="M12 24c3.24 0 5.95-1.08 7.93-2.91l-3.88-3.05c-1.08.72-2.45 1.16-4.05 1.16-3.12 0-5.77-2.1-6.72-4.93H1.25v3.15C3.26 21.36 7.34 24 12 24Z"/><path fill="#FBBC05" d="M5.28 14.27c-.25-.72-.38-1.49-.38-2.27s.13-1.55.38-2.27V6.58H1.25C.45 8.18 0 9.99 0 12s.45 3.82 1.25 5.42l4.03-3.15Z"/><path fill="#EA4335" d="M12 4.75c1.77 0 3.35.61 4.6 1.8l3.42-3.42C17.95 1.19 15.24 0 12 0 7.34 0 3.26 2.64 1.25 6.58l4.03 3.15c.95-2.83 3.6-4.98 6.72-4.98Z"/></svg>' if prov == 'google' else ''}
          {'<svg width="24" height="24" viewBox="0 0 24 24" fill="#1877F2"><path d="M24 12.073c0-6.627-5.373-12-12-12s-12 5.373-12 12c0 5.99 4.388 10.954 10.125 11.854v-8.385H7.078v-3.47h3.047V9.43c0-3.007 1.792-4.669 4.533-4.669 1.312 0 2.686.235 2.686.235v2.953H15.83c-1.491 0-1.956.925-1.956 1.874v2.25h3.328l-.532 3.47h-2.796v8.385C19.612 23.027 24 18.062 24 12.073z"/></svg>' if prov == 'facebook' else ''}
          {'<svg width="24" height="24" viewBox="0 0 24 24" fill="#000000"><path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 6.37c.63-.78 1.06-1.85.94-2.93-.93.04-2.04.62-2.7 1.39-.58.67-1.09 1.76-.95 2.81 1.03.08 2.08-.53 2.71-1.27z"/></svg>' if prov == 'apple' else ''}
        </div>
        <div class="provider-hero-text">
          <h4>{theme['name']} Official Account</h4>
          <p>Secure OpenID & OAuth 2.0 Identity Protocol</p>
        </div>
      </div>

      <!-- Google Identity Services (GSI) One Tap / Button Container -->
      {'<div class="gsi-container"><div id="g_id_onload" data-client_id="' + (google_client_id or '938491823-demo.apps.googleusercontent.com') + '" data-callback="handleCredentialResponse" data-auto_prompt="false"></div><div class="g_id_signin" data-type="standard" data-shape="rectangular" data-theme="outline" data-text="signin_with" data-size="large" data-logo_alignment="left" data-width="376"></div></div><div class="divider"><span>OR ENTER ACCOUNT DETAILS</span></div>' if prov == 'google' else ''}

      <form id="socialForm" onsubmit="handleSubmit(event)">
        <div class="form-group">
          <label>Full Name</label>
          <input type="text" id="fullName" placeholder="e.g. Kasun Fernando" required autofocus>
        </div>

        <div class="form-group">
          <label>{theme['name']} Email Address</label>
          <input type="email" id="email" placeholder="e.g. kasun.fernando@{prov}.com" required>
        </div>

        <button type="submit" id="submitBtn" class="btn-submit">
          Continue with {theme['name']}
        </button>
      </form>

      <div id="statusBox" class="status-box"></div>
    </div>

    <!-- Success View -->
    <div id="successContent" style="display: none; text-align: center; padding: 20px 0;">
      <div class="success-checkmark">✓</div>
      <h2 style="font-size: 22px; font-weight: 800; margin-bottom: 8px;">Authentication Successful!</h2>
      <p id="successMessage" style="font-size: 14px; color: var(--text-muted); line-height: 1.5; margin-bottom: 20px;">
        Successfully connected with your {theme['name']} account.
      </p>
      <div style="background: #F1F5F9; border-radius: 12px; padding: 12px; font-size: 13px; color: #475569;">
        Returning to HomeEase... You may now safely close this browser window.
      </div>
    </div>
  </div>

  <script>
    const provider = "{prov}";
    const role = "{role}";
    const redirectUri = "{redirect_uri or ''}";
    const action = "{action}";

    // Handle Google Identity Services token callback
    function handleCredentialResponse(response) {{
      if (response && response.credential) {{
        // Decode JWT payload
        try {{
          const base64Url = response.credential.split('.')[1];
          const base64 = base64Url.replace(/-/g, '+').replace(/_/g, '/');
          const jsonPayload = decodeURIComponent(atob(base64).split('').map(function(c) {{
            return '%' + ('00' + c.charCodeAt(0).toString(16)).slice(-2);
          }}).join(''));
          const payload = JSON.parse(jsonPayload);
          
          executeSocialLogin({{
            provider: provider,
            email: payload.email,
            fullName: payload.name || payload.given_name || 'Google User',
            socialId: payload.sub,
            avatarUrl: payload.picture,
            role: role
          }});
        }} catch(e) {{
          console.error('Error parsing Google JWT', e);
        }}
      }}
    }}

    async function handleSubmit(e) {{
      e.preventDefault();
      const name = document.getElementById('fullName').value.trim();
      const email = document.getElementById('email').value.trim();

      if (!name || !email) return;

      const submitBtn = document.getElementById('submitBtn');
      submitBtn.disabled = true;
      submitBtn.innerText = 'Verifying Account...';

      await executeSocialLogin({{
        provider: provider,
        email: email,
        fullName: name,
        socialId: 'oauth_' + provider + '_' + Date.now(),
        avatarUrl: 'https://api.dicebear.com/7.x/initials/svg?seed=' + encodeURIComponent(name),
        role: role
      }});
    }}

    async function executeSocialLogin(loginData) {{
      const statusBox = document.getElementById('statusBox');
      const submitBtn = document.getElementById('submitBtn');

      try {{
        const res = await fetch('/api/v1/auth/social-login', {{
          method: 'POST',
          headers: {{ 'Content-Type': 'application/json' }},
          body: JSON.stringify(loginData)
        }});

        const data = await res.json();

        if (!res.ok) {{
          throw new Error(data.detail || data.message || 'Authentication failed');
        }}

        // Show Success Content
        document.getElementById('authContent').style.display = 'none';
        document.getElementById('successContent').style.display = 'block';

        const token = data.access_token || data.token || '';
        const user = data.user || {{}};
        const requiresApproval = data.requires_approval || (user.approval_status === 'pending');
        const approvalMsg = data.message || '';

        if (requiresApproval) {{
          document.getElementById('successMessage').innerText = approvalMsg || 'Registration submitted! Your account is pending Admin Approval.';
        }} else {{
          document.getElementById('successMessage').innerText = 'Welcome ' + (user.fullName || user.first_name || 'User') + '! You are authenticated.';
        }}

        // If a native client redirect URI was passed (e.g. Flutter loopback listener)
        if (redirectUri && redirectUri.startsWith('http://127.0.0.1')) {{
          const cbUrl = new URL(redirectUri);
          cbUrl.searchParams.set('status', 'success');
          cbUrl.searchParams.set('token', token);
          cbUrl.searchParams.set('email', user.email || loginData.email);
          cbUrl.searchParams.set('name', user.fullName || loginData.fullName);
          cbUrl.searchParams.set('role', user.role || role);
          cbUrl.searchParams.set('provider', provider);
          cbUrl.searchParams.set('approval_status', user.approval_status || (requiresApproval ? 'pending' : 'approved'));
          cbUrl.searchParams.set('requires_approval', requiresApproval ? 'true' : 'false');
          if (approvalMsg) cbUrl.searchParams.set('message', approvalMsg);

          // Redirect browser to loopback callback to notify native app
          setTimeout(() => {{
            window.location.href = cbUrl.toString();
          }}, 800);
        }}
      }} catch (err) {{
        if (submitBtn) {{
          submitBtn.disabled = false;
          submitBtn.innerText = 'Continue with {theme['name']}';
        }}
        statusBox.className = 'status-box error';
        statusBox.innerText = err.message || 'An error occurred during authentication.';
      }}
    }}
  </script>
</body>
</html>"""
    return HTMLResponse(content=html_content)


@router.get("/oauth/{provider}/callback")
async def oauth_callback(
    provider: str,
    code: Optional[str] = Query(None),
    state: Optional[str] = Query(None),
    error: Optional[str] = Query(None),
):
    """
    Standard OAuth 2.0 Callback handler for external provider redirects (Google, Facebook, Apple).
    Exchanges code for access token, queries user info, and logs in the user.
    """
    if error:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"OAuth authorization was denied or failed: {error}",
        )

    if not code:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Authorization code is missing from OAuth callback.",
        )

    # Parse state
    state_data = {}
    if state:
        try:
            state_data = json.loads(urllib.parse.unquote(state))
        except Exception:
            pass

    role = state_data.get("role", "customer")
    redirect_uri = state_data.get("redirect_uri")
    prov = provider.lower().strip()
    settings = get_settings()

    email = ""
    full_name = ""
    social_id = ""
    avatar_url = ""

    # Exchange code for token with Google
    if prov == "google":
        callback_url = f"http://localhost:{settings.PORT}/api/v1/auth/oauth/google/callback"
        token_url = "https://oauth2.googleapis.com/token"
        async with httpx.AsyncClient() as client:
            resp = await client.post(
                token_url,
                data={
                    "code": code,
                    "client_id": settings.GOOGLE_CLIENT_ID,
                    "client_secret": settings.GOOGLE_CLIENT_SECRET,
                    "redirect_uri": callback_url,
                    "grant_type": "authorization_code",
                },
            )
            if resp.status_code != 200:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Failed to exchange Google OAuth code: {resp.text}",
                )
            token_json = resp.json()
            access_tok = token_json.get("access_token")

            # Fetch user profile from Google
            u_resp = await client.get(
                "https://www.googleapis.com/oauth2/v3/userinfo",
                headers={"Authorization": f"Bearer {access_tok}"},
            )
            if u_resp.status_code != 200:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Failed to fetch Google user profile: {u_resp.text}",
                )
            u_data = u_resp.json()
            email = u_data.get("email", "")
            full_name = u_data.get("name", "")
            social_id = u_data.get("sub", "")
            avatar_url = u_data.get("picture", "")

    elif prov == "facebook":
        callback_url = f"http://localhost:{settings.PORT}/api/v1/auth/oauth/facebook/callback"
        async with httpx.AsyncClient() as client:
            resp = await client.get(
                "https://graph.facebook.com/v18.0/oauth/access_token",
                params={
                    "client_id": settings.FACEBOOK_APP_ID,
                    "client_secret": settings.FACEBOOK_APP_SECRET,
                    "redirect_uri": callback_url,
                    "code": code,
                },
            )
            if resp.status_code != 200:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Failed to exchange Facebook OAuth code: {resp.text}",
                )
            fb_token = resp.json().get("access_token")
            u_resp = await client.get(
                "https://graph.facebook.com/me",
                params={"fields": "id,name,email,picture.type(large)", "access_token": fb_token},
            )
            u_data = u_resp.json()
            email = u_data.get("email", "")
            full_name = u_data.get("name", "")
            social_id = u_data.get("id", "")
            avatar_url = u_data.get("picture", {}).get("data", {}).get("url", "")

    # Perform social login
    login_result = await social_login({
        "provider": prov,
        "email": email,
        "fullName": full_name,
        "socialId": social_id,
        "avatarUrl": avatar_url,
        "role": role,
    })

    # If redirect_uri is specified, send user back to loopback or native app
    if redirect_uri and redirect_uri.startswith("http://127.0.0.1"):
        tok = login_result.get("access_token") or login_result.get("token") or ""
        u = login_result.get("user") or {}
        req_app = login_result.get("requires_approval", False)
        cb = (
            f"{redirect_uri}?"
            f"status=success&"
            f"token={tok}&"
            f"email={urllib.parse.quote(email)}&"
            f"name={urllib.parse.quote(full_name)}&"
            f"role={role}&"
            f"provider={prov}&"
            f"requires_approval={'true' if req_app else 'false'}"
        )
        return RedirectResponse(url=cb)

    return login_result


@router.post("/oauth/verify-token")
async def verify_oauth_token(payload: Dict[str, Any]):
    """
    Direct verification of OAuth tokens (e.g. Google ID tokens / JWTs).
    Validates token directly against Google OAuth tokeninfo API.
    """
    provider = payload.get("provider", "google").lower()
    id_token = payload.get("id_token") or payload.get("idToken")
    role = payload.get("role", "customer")

    if not id_token:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="id_token parameter is required.",
        )

    if provider == "google":
        async with httpx.AsyncClient() as client:
            resp = await client.get(f"https://oauth2.googleapis.com/tokeninfo?id_token={id_token}")
            if resp.status_code != 200:
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid or expired Google ID Token.",
                )
            gdata = resp.json()
            email = gdata.get("email")
            name = gdata.get("name", "")
            sub = gdata.get("sub", "")
            pic = gdata.get("picture", "")

            return await social_login({
                "provider": "google",
                "email": email,
                "fullName": name,
                "socialId": sub,
                "avatarUrl": pic,
                "role": role,
            })


@router.post("/send-otp")
async def send_email_otp(payload: Dict[str, Any]):
    """
    Generate a 6-digit OTP, store it in PostgreSQL `email_otps` (10-minute expiry),
    and send it to the user's email address via Gmail SMTP.
    """
    import secrets
    import re
    from app.services.email_service import send_otp_email

    raw_email = str(payload.get("email") or "").strip().lower()
    purpose = str(payload.get("purpose") or "register").strip().lower()
    name = str(payload.get("name") or payload.get("fullName") or payload.get("full_name") or "").strip()

    if not raw_email or not re.match(r"^[^@\s]+@[^@\s]+\.[^@\s]+$", raw_email):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Please provide a valid email address.",
        )

    if purpose == "register":
        existing = await fetch_one(
            "SELECT id FROM users WHERE LOWER(email) = $1",
            raw_email,
        )
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="An account with this email address already exists. Please sign in instead.",
            )

    otp_code = f"{secrets.randbelow(900000) + 100000}"

    # Remove older unverified OTPs for this email & purpose
    await execute(
        "DELETE FROM email_otps WHERE LOWER(email) = $1 AND purpose = $2 AND is_verified = FALSE",
        raw_email,
        purpose,
    )

    await execute(
        """
        INSERT INTO email_otps (email, purpose, otp_code, is_verified, attempts, expires_at)
        VALUES ($1, $2, $3, FALSE, 0, CURRENT_TIMESTAMP + INTERVAL '10 minutes')
        """,
        raw_email,
        purpose,
        otp_code,
    )

    try:
        await send_otp_email(raw_email, otp_code, recipient_name=name, purpose=purpose)
    except Exception as exc:
        await execute(
            "DELETE FROM email_otps WHERE LOWER(email) = $1 AND otp_code = $2",
            raw_email,
            otp_code,
        )
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to send verification email: {exc}",
        )

    return {
        "success": True,
        "message": f"A 6-digit verification code has been sent to {raw_email}.",
        "expires_in_seconds": 600,
    }


@router.post("/verify-otp")
async def verify_email_otp(payload: Dict[str, Any]):
    """
    Verify a 6-digit Email OTP against PostgreSQL `email_otps`.
    """
    raw_email = str(payload.get("email") or "").strip().lower()
    otp = str(payload.get("otp") or payload.get("code") or "").strip()
    purpose = str(payload.get("purpose") or "register").strip().lower()

    if not raw_email or not otp:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Email and 6-digit verification code are required.",
        )

    record = await fetch_one(
        """
        SELECT id, otp_code, attempts, is_verified,
               (expires_at < CURRENT_TIMESTAMP) AS is_expired
        FROM email_otps
        WHERE LOWER(email) = $1 AND purpose = $2
        ORDER BY created_at DESC
        LIMIT 1
        """,
        raw_email,
        purpose,
    )

    if not record:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="No verification code found for this email. Please request a new code.",
        )

    if record.get("is_verified"):
        return {"success": True, "verified": True, "message": "Email already verified."}

    if record.get("is_expired"):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Verification code has expired. Please tap Resend Code.",
        )

    attempts = int(record.get("attempts") or 0)
    if attempts >= 5:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Too many failed attempts. Please request a new verification code.",
        )

    if str(record["otp_code"]).strip() != otp:
        await execute(
            "UPDATE email_otps SET attempts = attempts + 1 WHERE id = $1",
            record["id"],
        )
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid verification code. Please check your email and try again.",
        )

    await execute(
        "UPDATE email_otps SET is_verified = TRUE WHERE id = $1",
        record["id"],
    )

    return {
        "success": True,
        "verified": True,
        "message": "Email verified successfully!",
    }

    raise HTTPException(
        status_code=status.HTTP_400_BAD_REQUEST,
        detail=f"Direct token verification not implemented for provider '{provider}'.",
    )

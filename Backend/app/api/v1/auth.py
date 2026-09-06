"""
Authentication endpoints for HomeEase.
"""

from typing import Optional
from fastapi import APIRouter, Depends, Request, status, Header
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import get_current_user, get_current_active_user
from app.core.exceptions import bad_request, unauthorized, forbidden
from app.schemas.user import (
    UserCreate,
    UserLogin,
    UserResponse,
    TokenResponse,
    TokenRefresh,
    TokenRevoke,
    PasswordResetRequest,
    PasswordResetConfirm,
    EmailVerification,
    PhoneVerification,
    UserUpdate
)
from app.schemas.auth import AuthResponse, MeResponse
from app.services.auth_service import AuthService
from app.models.user import User
from app.core.logging import api_logger

router = APIRouter()


@router.post("/register", response_model=AuthResponse, status_code=status.HTTP_201_CREATED)
async def register(
    user_data: UserCreate,
    request: Request,
    session: AsyncSession = Depends(get_session)
):
    """
    Register a new user.

    Creates a new user account with the provided credentials.
    Supports registration with email or phone number.
    """
    service = AuthService(session)

    # Convert to dict and ensure proper handling
    data = user_data.model_dump()

    user, tokens = await service.register(data)

    # Get IP and user agent
    ip = request.client.host if request.client else None
    user_agent = request.headers.get("user-agent")

    # Log registration
    api_logger.info(f"User registered: {user.email or user.phone}")

    return AuthResponse(
        user=UserResponse.model_validate(user),
        tokens=tokens
    )


@router.post("/login", response_model=AuthResponse)
async def login(
    login_data: UserLogin,
    request: Request,
    session: AsyncSession = Depends(get_session)
):
    """
    Login user with email or phone.

    Authenticates user and returns access and refresh tokens.
    """
    service = AuthService(session)

    ip = request.client.host if request.client else None
    user_agent = request.headers.get("user-agent")

    user, tokens = await service.login(
        email=login_data.email,
        phone=login_data.phone,
        password=login_data.password,
        ip=ip,
        user_agent=user_agent
    )

    api_logger.info(f"User logged in: {user.email or user.phone}")

    return AuthResponse(
        user=UserResponse.model_validate(user),
        tokens=tokens
    )


@router.post("/refresh", response_model=TokenResponse)
async def refresh_token(
    refresh_data: TokenRefresh,
    request: Request,
    session: AsyncSession = Depends(get_session)
):
    """
    Refresh access token.

    Uses a valid refresh token to generate new access and refresh tokens.
    """
    service = AuthService(session)

    ip = request.client.host if request.client else None
    user_agent = request.headers.get("user-agent")

    user, tokens = await service.refresh_tokens(
        refresh_token=refresh_data.refresh_token,
        user_agent=user_agent,
        ip=ip
    )

    return TokenResponse(
        access_token=tokens["access_token"],
        refresh_token=tokens["refresh_token"],
        expires_in=tokens["expires_in"],
        refresh_expires_in=tokens["refresh_expires_in"]
    )


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(
    logout_data: Optional[TokenRevoke] = None,
    current_user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session)
):
    """
    Logout user.

    Revokes the refresh token. If no token provided, revokes all tokens.
    """
    service = AuthService(session)

    refresh_token = logout_data.refresh_token if logout_data else None
    await service.logout(current_user.id, refresh_token)

    api_logger.info(f"User logged out: {current_user.id}")


@router.get("/me", response_model=MeResponse)
async def get_me(
    current_user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session)
):
    """
    Get current user information.

    Returns the authenticated user's profile and related IDs.
    """
    # Get customer and provider IDs if they exist
    customer_id = None
    provider_id = None
    permissions = []

    # Add role-based permissions
    permissions.append(current_user.role.value)

    if current_user.is_customer and current_user.customer:
        customer_id = str(current_user.customer.id)

    if current_user.is_provider and current_user.provider:
        provider_id = str(current_user.provider.id)

    # Admin gets all permissions
    if current_user.is_super_admin:
        permissions.extend(["manage_users", "manage_providers", "manage_bookings",
                           "manage_payments", "manage_complaints", "view_analytics"])

    return MeResponse(
        user=UserResponse.model_validate(current_user),
        customer_id=customer_id,
        provider_id=provider_id,
        permissions=permissions
    )


@router.patch("/me", response_model=UserResponse)
async def update_me(
    update_data: UserUpdate,
    current_user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session)
):
    """
    Update current user profile.

    Allows updating profile information and password.
    """
    service = AuthService(session)

    # Handle password change if requested
    if update_data.new_password:
        if not update_data.current_password:
            raise bad_request("Current password required to change password")

        await service.change_password(
            user_id=current_user.id,
            current_password=update_data.current_password,
            new_password=update_data.new_password
        )
        # Don't include password in update
        update_data.current_password = None
        update_data.new_password = None

    # Update profile
    update_dict = update_data.model_dump(exclude_unset=True)
    if update_dict:
        user = await service.user_repo.update(current_user.id, update_dict)
        if not user:
            raise forbidden("Unable to update profile")

        await session.commit()
        return UserResponse.model_validate(user)

    return UserResponse.model_validate(current_user)


@router.delete("/me", status_code=status.HTTP_204_NO_CONTENT)
async def delete_me(
    current_user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session)
):
    """
    Deactivate current user account.

    Soft deletes the user account (sets is_active to False).
    """
    service = AuthService(session)

    user = await service.user_repo.update(current_user.id, {"is_active": False})
    if not user:
        raise forbidden("Unable to deactivate account")

    # Revoke all tokens
    await service.token_repo.revoke_all_user_tokens(current_user.id)
    await session.commit()

    api_logger.info(f"User deactivated: {current_user.id}")


@router.post("/verify-email", status_code=status.HTTP_200_OK)
async def verify_email(
    verification: EmailVerification,
    session: AsyncSession = Depends(get_session)
):
    """
    Verify user's email address.

    Uses a 6-digit verification code sent during registration.
    """
    service = AuthService(session)

    user = await service.verify_email(verification.email, verification.code)
    await session.commit()

    api_logger.info(f"Email verified for user: {user.id}")

    return {
        "success": True,
        "message": "Email verified successfully"
    }


@router.post("/verify-phone", status_code=status.HTTP_200_OK)
async def verify_phone(
    verification: PhoneVerification,
    session: AsyncSession = Depends(get_session)
):
    """
    Verify user's phone number.

    Uses a 6-digit verification code sent during registration.
    """
    service = AuthService(session)

    user = await service.verify_phone(verification.phone, verification.code)
    await session.commit()

    api_logger.info(f"Phone verified for user: {user.id}")

    return {
        "success": True,
        "message": "Phone verified successfully"
    }


@router.post("/reset-password/request", status_code=status.HTTP_200_OK)
async def request_password_reset(
    reset_request: PasswordResetRequest,
    session: AsyncSession = Depends(get_session)
):
    """
    Request password reset.

    Sends a password reset link to the user's email or phone.
    """
    service = AuthService(session)

    # Always returns success to prevent user enumeration
    await service.request_password_reset(
        email=reset_request.email,
        phone=reset_request.phone
    )
    await session.commit()

    return {
        "success": True,
        "message": "If an account exists, a reset link has been sent"
    }


@router.post("/reset-password/confirm", status_code=status.HTTP_200_OK)
async def confirm_password_reset(
    reset_confirm: PasswordResetConfirm,
    session: AsyncSession = Depends(get_session)
):
    """
    Confirm password reset.

    Uses the reset token to set a new password.
    """
    service = AuthService(session)

    user = await service.confirm_password_reset(
        token=reset_confirm.token,
        new_password=reset_confirm.new_password
    )
    await session.commit()

    api_logger.info(f"Password reset confirmed for user: {user.id}")

    return {
        "success": True,
        "message": "Password reset successfully"
    }


@router.post("/resend-verification", status_code=status.HTTP_200_OK)
async def resend_verification(
    email: Optional[str] = None,
    phone: Optional[str] = None,
    session: AsyncSession = Depends(get_session)
):
    """
    Resend verification code.

    Sends a new verification code to the user's email or phone.
    """
    if not email and not phone:
        raise bad_request("Either email or phone must be provided")

    service = AuthService(session)

    user = await service.user_repo.get_by_email_or_phone(email, phone)
    if not user:
        # Don't reveal if user exists
        return {
            "success": True,
            "message": "Verification code sent if account exists"
        }

    if user.is_verified:
        raise bad_request("User already verified")

    # Generate new code
    verification_code = generate_verification_code()
    await service.user_repo.set_verification_code(user.id, verification_code)
    await session.commit()

    # TODO: Send verification code via email/SMS

    return {
        "success": True,
        "message": "Verification code sent"
    }
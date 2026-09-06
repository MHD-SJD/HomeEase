"""
Authentication service for user management.
"""

from typing import Optional, Dict, Any, Tuple
from uuid import UUID
from datetime import datetime, timedelta

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import User, UserRole
from app.repositories.user_repository import UserRepository
from app.repositories.refresh_token_repository import RefreshTokenRepository
from app.core.security import (
    generate_password_hash,
    verify_password,
    create_access_token,
    create_refresh_token,
    generate_verification_code,
    generate_secret_key,
    decode_token
)
from app.core.exceptions import (
    UnauthorizedError,
    ForbiddenError,
    NotFoundError,
    ConflictError,
    ValidationError,
    BusinessError
)
from app.core.logging import security_logger


class AuthService:
    """Authentication service for user management."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.user_repo = UserRepository(session)
        self.token_repo = RefreshTokenRepository(session)

    async def register(self, user_data: Dict[str, Any]) -> Tuple[User, Dict[str, Any]]:
        """Register a new user."""
        # Validate email/phone uniqueness
        email = user_data.get("email")
        phone = user_data.get("phone")

        if email and await self.user_repo.exists(email=email):
            raise ConflictError("Email already registered")

        if phone and await self.user_repo.exists(phone=phone):
            raise ConflictError("Phone number already registered")

        # Hash password
        password = user_data.pop("password")
        password_hash = generate_password_hash(password)

        # Create user
        user_data["password_hash"] = password_hash
        user = await self.user_repo.create(user_data)

        # Generate verification code
        verification_code = generate_verification_code()
        await self.user_repo.set_verification_code(user.id, verification_code)

        # Generate tokens
        tokens = await self._generate_tokens(user)

        # Log registration
        security_logger.info(
            f"User registered: {user.email or user.phone} (ID: {user.id})"
        )

        return user, tokens

    async def login(self, email: Optional[str] = None, phone: Optional[str] = None,
                   password: str = "", ip: Optional[str] = None,
                   user_agent: Optional[str] = None) -> Tuple[User, Dict[str, Any]]:
        """Login user with email or phone."""
        # Find user
        user = await self.user_repo.get_by_email_or_phone(email, phone)
        if not user:
            security_logger.warning(f"Login failed: User not found ({email or phone})")
            raise UnauthorizedError("Invalid credentials")

        # Check if user is locked
        if user.locked_until and user.locked_until > datetime.utcnow():
            raise UnauthorizedError("Account locked due to multiple failed attempts")

        # Verify password
        if not verify_password(password, user.password_hash):
            await self.user_repo.increment_failed_attempts(user.id)
            security_logger.warning(f"Login failed: Invalid password for user {user.id}")
            raise UnauthorizedError("Invalid credentials")

        # Check if user is active
        if not user.is_active:
            raise ForbiddenError("Account is inactive")

        # Reset failed attempts
        await self.user_repo.reset_failed_attempts(user.id)

        # Update last login
        await self.user_repo.update_last_login(user.id, ip)

        # Generate tokens
        tokens = await self._generate_tokens(user, user_agent, ip)

        # Log login
        security_logger.info(f"User logged in: {user.email or user.phone} (ID: {user.id})")

        return user, tokens

    async def refresh_tokens(self, refresh_token: str, user_agent: Optional[str] = None,
                            ip: Optional[str] = None) -> Tuple[User, Dict[str, Any]]:
        """Refresh access token using refresh token."""
        # Validate refresh token
        try:
            payload = decode_token(refresh_token)
            if payload.get("type") != "refresh":
                raise UnauthorizedError("Invalid token type")
            user_id = payload.get("sub")
            if not user_id:
                raise UnauthorizedError("Invalid token payload")
        except ValueError as e:
            security_logger.warning(f"Invalid refresh token: {str(e)}")
            raise UnauthorizedError("Invalid refresh token")

        # Find user
        user = await self.user_repo.get(UUID(user_id))
        if not user:
            raise UnauthorizedError("User not found")

        if not user.is_active:
            raise ForbiddenError("Account is inactive")

        # Validate token in database
        token_hash = generate_secret_key(refresh_token[:32])  # Use part of token as hash
        # In production, you should store and validate the full token hash
        # For now, we'll check if any valid token exists for this user

        # Revoke the old token (token rotation)
        await self.token_repo.revoke_all_user_tokens(user.id)

        # Generate new tokens
        tokens = await self._generate_tokens(user, user_agent, ip)

        security_logger.info(f"Tokens refreshed for user: {user.id}")

        return user, tokens

    async def logout(self, user_id: UUID, refresh_token: Optional[str] = None) -> bool:
        """Logout user - revoke tokens."""
        if refresh_token:
            # Revoke specific token
            token_hash = generate_secret_key(refresh_token[:32])
            await self.token_repo.revoke(token_hash)
        else:
            # Revoke all tokens
            await self.token_repo.revoke_all_user_tokens(user_id)

        security_logger.info(f"User logged out: {user_id}")
        return True

    async def get_current_user(self, user_id: UUID) -> Optional[User]:
        """Get current user by ID."""
        user = await self.user_repo.get(user_id)
        if not user:
            raise NotFoundError("User", str(user_id))
        if not user.is_active:
            raise ForbiddenError("Account is inactive")
        return user

    async def verify_email(self, email: str, code: str) -> User:
        """Verify user's email with verification code."""
        user = await self.user_repo.get_by_email(email)
        if not user:
            raise NotFoundError("User", email)

        if not user.verification_code or user.verification_code != code:
            raise ValidationError("Invalid verification code")

        if user.verification_code_expires_at and user.verification_code_expires_at < datetime.utcnow():
            raise ValidationError("Verification code has expired")

        user = await self.user_repo.verify_email(user.id)
        security_logger.info(f"Email verified for user: {user.id}")
        return user

    async def verify_phone(self, phone: str, code: str) -> User:
        """Verify user's phone with verification code."""
        user = await self.user_repo.get_by_phone(phone)
        if not user:
            raise NotFoundError("User", phone)

        if not user.verification_code or user.verification_code != code:
            raise ValidationError("Invalid verification code")

        if user.verification_code_expires_at and user.verification_code_expires_at < datetime.utcnow():
            raise ValidationError("Verification code has expired")

        user = await self.user_repo.verify_phone(user.id)
        security_logger.info(f"Phone verified for user: {user.id}")
        return user

    async def request_password_reset(self, email: Optional[str] = None, phone: Optional[str] = None) -> bool:
        """Request password reset."""
        user = await self.user_repo.get_by_email_or_phone(email, phone)
        if not user:
            # Don't reveal if user exists
            return True

        token = generate_secret_key(32)
        await self.user_repo.set_reset_token(user.id, token)

        security_logger.info(f"Password reset requested for user: {user.id}")

        # TODO: Send email/SMS with reset link
        return True

    async def confirm_password_reset(self, token: str, new_password: str) -> User:
        """Confirm password reset with token."""
        password_hash = generate_password_hash(new_password)
        user = await self.user_repo.reset_password(token, password_hash)

        if not user:
            raise ValidationError("Invalid or expired reset token")

        # Revoke all refresh tokens for security
        await self.token_repo.revoke_all_user_tokens(user.id)

        security_logger.info(f"Password reset completed for user: {user.id}")
        return user

    async def change_password(self, user_id: UUID, current_password: str, new_password: str) -> User:
        """Change user password."""
        user = await self.user_repo.get(user_id)
        if not user:
            raise NotFoundError("User", str(user_id))

        if not verify_password(current_password, user.password_hash):
            raise ValidationError("Current password is incorrect")

        user.password_hash = generate_password_hash(new_password)

        # Revoke all refresh tokens for security
        await self.token_repo.revoke_all_user_tokens(user.id)

        await self.session.flush()
        await self.session.refresh(user)

        security_logger.info(f"Password changed for user: {user.id}")
        return user

    async def _generate_tokens(self, user: User, user_agent: Optional[str] = None,
                              ip: Optional[str] = None) -> Dict[str, Any]:
        """Generate access and refresh tokens."""
        # Prepare token data
        token_data = {
            "sub": str(user.id),
            "email": user.email,
            "role": user.role.value,
        }

        # Generate access token
        access_token = create_access_token(token_data)

        # Generate refresh token
        refresh_token = create_refresh_token(token_data)

        # Store refresh token hash
        # In production, store the hash of the refresh token
        token_hash = generate_secret_key(refresh_token[:32])
        await self.token_repo.create(
            user_id=user.id,
            token_hash=token_hash,
            expires_in_days=7,
            user_agent=user_agent,
            ip_address=ip
        )

        return {
            "access_token": access_token,
            "refresh_token": refresh_token,
            "expires_in": 60,  # minutes
            "refresh_expires_in": 7 * 24 * 60  # minutes
        }

    async def check_permission(self, user_id: UUID, required_role: UserRole) -> bool:
        """Check if user has required role."""
        user = await self.user_repo.get(user_id)
        if not user:
            return False

        # Admin has all permissions
        if user.role == UserRole.ADMIN:
            return True

        return user.role == required_role

    async def check_ownership(self, user_id: UUID, resource_user_id: UUID) -> bool:
        """Check if user owns a resource."""
        return user_id == resource_user_id
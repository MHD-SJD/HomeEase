"""
User repository for database operations.
"""

from typing import Optional, List
from uuid import UUID
from datetime import datetime, timedelta

from sqlalchemy import select, and_, or_, func, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.exc import IntegrityError

from app.models.user import User, UserRole
from app.core.exceptions import ConflictError, NotFoundError


class UserRepository:
    """Repository for User model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, user_data: dict) -> User:
        """Create a new user."""
        user = User(**user_data)
        self.session.add(user)
        try:
            await self.session.flush()
            await self.session.refresh(user)
            return user
        except IntegrityError as e:
            await self.session.rollback()
            if "email" in str(e).lower():
                raise ConflictError("Email already registered")
            if "phone" in str(e).lower():
                raise ConflictError("Phone number already registered")
            raise

    async def get(self, user_id: UUID) -> Optional[User]:
        """Get user by ID."""
        query = select(User).where(User.id == user_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_email(self, email: str) -> Optional[User]:
        """Get user by email."""
        query = select(User).where(User.email == email)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_phone(self, phone: str) -> Optional[User]:
        """Get user by phone number."""
        query = select(User).where(User.phone == phone)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_email_or_phone(self, email: Optional[str], phone: Optional[str]) -> Optional[User]:
        """Get user by email or phone."""
        conditions = []
        if email:
            conditions.append(User.email == email)
        if phone:
            conditions.append(User.phone == phone)
        if not conditions:
            return None
        query = select(User).where(or_(*conditions))
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_role(self, role: UserRole, limit: int = 100, offset: int = 0) -> List[User]:
        """Get users by role."""
        query = select(User).where(User.role == role).offset(offset).limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_active(self, limit: int = 100, offset: int = 0) -> List[User]:
        """Get active users."""
        query = select(User).where(User.is_active == True).offset(offset).limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def update(self, user_id: UUID, data: dict) -> Optional[User]:
        """Update user."""
        user = await self.get(user_id)
        if not user:
            return None
        for key, value in data.items():
            if value is not None and hasattr(user, key):
                setattr(user, key, value)
        await self.session.flush()
        await self.session.refresh(user)
        return user

    async def delete(self, user_id: UUID) -> bool:
        """Delete user (soft delete by setting inactive)."""
        user = await self.get(user_id)
        if not user:
            return False
        user.is_active = False
        await self.session.flush()
        return True

    async def update_last_login(self, user_id: UUID, ip: Optional[str] = None) -> None:
        """Update user's last login timestamp."""
        await self.session.execute(
            update(User)
            .where(User.id == user_id)
            .values(last_login=func.now(), last_ip=ip)
        )
        await self.session.flush()

    async def increment_failed_attempts(self, user_id: UUID) -> None:
        """Increment failed login attempts."""
        user = await self.get(user_id)
        if user:
            user.failed_login_attempts += 1
            if user.failed_login_attempts >= 5:
                user.locked_until = datetime.utcnow() + timedelta(minutes=30)
            await self.session.flush()

    async def reset_failed_attempts(self, user_id: UUID) -> None:
        """Reset failed login attempts."""
        user = await self.get(user_id)
        if user:
            user.failed_login_attempts = 0
            user.locked_until = None
            await self.session.flush()

    async def set_verification_code(self, user_id: UUID, code: str, expires_in: int = 15) -> Optional[User]:
        """Set verification code for user."""
        user = await self.get(user_id)
        if not user:
            return None
        user.verification_code = code
        user.verification_code_expires_at = datetime.utcnow() + timedelta(minutes=expires_in)
        await self.session.flush()
        await self.session.refresh(user)
        return user

    async def verify_email(self, user_id: UUID) -> Optional[User]:
        """Mark user's email as verified."""
        user = await self.get(user_id)
        if not user:
            return None
        user.is_email_verified = True
        user.is_verified = True if user.is_phone_verified else False
        user.verification_code = None
        user.verification_code_expires_at = None
        await self.session.flush()
        await self.session.refresh(user)
        return user

    async def verify_phone(self, user_id: UUID) -> Optional[User]:
        """Mark user's phone as verified."""
        user = await self.get(user_id)
        if not user:
            return None
        user.is_phone_verified = True
        user.is_verified = True if user.is_email_verified else False
        user.verification_code = None
        user.verification_code_expires_at = None
        await self.session.flush()
        await self.session.refresh(user)
        return user

    async def set_reset_token(self, user_id: UUID, token: str, expires_in: int = 60) -> Optional[User]:
        """Set password reset token for user."""
        user = await self.get(user_id)
        if not user:
            return None
        user.reset_password_token = token
        user.reset_password_expires_at = datetime.utcnow() + timedelta(minutes=expires_in)
        await self.session.flush()
        await self.session.refresh(user)
        return user

    async def reset_password(self, token: str, new_password_hash: str) -> Optional[User]:
        """Reset user's password using token."""
        query = select(User).where(
            and_(
                User.reset_password_token == token,
                User.reset_password_expires_at > datetime.utcnow()
            )
        )
        result = await self.session.execute(query)
        user = result.scalar_one_or_none()
        if not user:
            return None
        user.password_hash = new_password_hash
        user.reset_password_token = None
        user.reset_password_expires_at = None
        await self.session.flush()
        await self.session.refresh(user)
        return user

    async def count(self, **filters) -> int:
        """Count users matching filters."""
        query = select(func.count()).select_from(User)
        for key, value in filters.items():
            if hasattr(User, key):
                query = query.where(getattr(User, key) == value)
        result = await self.session.execute(query)
        return result.scalar() or 0

    async def exists(self, email: Optional[str] = None, phone: Optional[str] = None) -> bool:
        """Check if user exists with given email or phone."""
        conditions = []
        if email:
            conditions.append(User.email == email)
        if phone:
            conditions.append(User.phone == phone)
        if not conditions:
            return False
        query = select(func.count()).select_from(User).where(or_(*conditions))
        result = await self.session.execute(query)
        return result.scalar() > 0
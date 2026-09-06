"""
Dependency injection for FastAPI endpoints.
"""

from typing import Optional, Annotated
from uuid import UUID
from fastapi import Depends, Request, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.config import settings
from app.core.exceptions import UnauthorizedException, ForbiddenException
from app.core.security import decode_token
from app.models.user import User, UserRole
from app.repositories.user_repository import UserRepository
from app.core.logging import security_logger

# Security scheme
security_scheme = HTTPBearer(
    scheme_name="Bearer",
    description="JWT token for authentication. Format: Bearer <token>"
)


async def get_current_user(
    credentials: Annotated[HTTPAuthorizationCredentials, Depends(security_scheme)],
    session: AsyncSession = Depends(get_session)
) -> User:
    """
    Get current authenticated user from JWT token.
    """
    token = credentials.credentials

    try:
        payload = decode_token(token)
    except ValueError as e:
        security_logger.warning(f"Invalid token: {str(e)}")
        raise UnauthorizedException("Invalid or expired token")

    # Check token type
    if payload.get("type") != "access":
        raise UnauthorizedException("Invalid token type")

    # Get user ID from token
    user_id = payload.get("sub")
    if not user_id:
        raise UnauthorizedException("Invalid token payload")

    # Get user from database
    repo = UserRepository(session)
    user = await repo.get(UUID(user_id))

    if not user:
        raise UnauthorizedException("User not found")

    if not user.is_active:
        raise ForbiddenException("Account is inactive")

    return user


async def get_current_active_user(
    current_user: User = Depends(get_current_user)
) -> User:
    """
    Get current active user.
    """
    if not current_user.is_active:
        raise ForbiddenException("Account is inactive")
    return current_user


async def get_current_customer(
    current_user: User = Depends(get_current_active_user)
) -> User:
    """
    Get current customer - requires CUSTOMER role.
    """
    if current_user.role != UserRole.CUSTOMER and not current_user.is_super_admin:
        raise ForbiddenException("Customer access required")
    return current_user


async def get_current_provider(
    current_user: User = Depends(get_current_active_user)
) -> User:
    """
    Get current provider - requires SERVICE_PROVIDER or CAREGIVER role.
    """
    if not current_user.is_provider and not current_user.is_super_admin:
        raise ForbiddenException("Provider access required")
    return current_user


async def get_current_admin(
    current_user: User = Depends(get_current_active_user)
) -> User:
    """
    Get current admin - requires ADMIN role.
    """
    if not current_user.is_super_admin:
        raise ForbiddenException("Admin access required")
    return current_user


async def get_current_user_optional(
    session: AsyncSession = Depends(get_session),
    token: Optional[str] = None
) -> Optional[User]:
    """
    Get current user if authenticated, otherwise None.
    """
    if not token:
        return None

    try:
        payload = decode_token(token)
        user_id = payload.get("sub")
        if not user_id:
            return None

        repo = UserRepository(session)
        user = await repo.get(UUID(user_id))
        return user if user and user.is_active else None
    except Exception:
        return None


def require_role(required_role: UserRole):
    """
    Dependency factory for role-based access control.
    """
    async def _require_role(current_user: User = Depends(get_current_active_user)):
        if current_user.role != required_role and not current_user.is_super_admin:
            raise ForbiddenException(f"Role {required_role} required")
        return current_user
    return _require_role


def require_ownership(resource_getter):
    """
    Dependency factory for resource ownership check.
    """
    async def _require_ownership(
        resource_id: str,
        current_user: User = Depends(get_current_active_user),
        session: AsyncSession = Depends(get_session)
    ):
        # Get the resource
        resource = await resource_getter(session, resource_id)
        if not resource:
            raise HTTPException(status_code=404, detail="Resource not found")

        # Check if user owns the resource
        if hasattr(resource, "user_id"):
            owner_id = resource.user_id
        elif hasattr(resource, "customer_id"):
            owner_id = resource.customer_id
        else:
            # If no ownership field, allow (will be handled by specific checks)
            return resource

        if str(owner_id) != str(current_user.id) and not current_user.is_super_admin:
            raise ForbiddenException("You don't have permission to access this resource")

        return resource
    return _require_ownership


# Type aliases for dependencies
UserDep = Annotated[User, Depends(get_current_user)]
ActiveUserDep = Annotated[User, Depends(get_current_active_user)]
CustomerDep = Annotated[User, Depends(get_current_customer)]
ProviderDep = Annotated[User, Depends(get_current_provider)]
AdminDep = Annotated[User, Depends(get_current_admin)]
SessionDep = Annotated[AsyncSession, Depends(get_session)]
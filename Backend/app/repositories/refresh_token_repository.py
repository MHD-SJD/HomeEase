"""
Refresh token repository for database operations.
"""

from typing import Optional, List
from uuid import UUID
from datetime import datetime, timedelta

from sqlalchemy import select, and_, delete
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.refresh_token import RefreshToken
from app.core.security import generate_secret_key


class RefreshTokenRepository:
    """Repository for RefreshToken model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, user_id: UUID, token_hash: str, expires_in_days: int = 7,
                    user_agent: Optional[str] = None,
                    ip_address: Optional[str] = None) -> RefreshToken:
        """Create a new refresh token."""
        expires_at = datetime.utcnow() + timedelta(days=expires_in_days)
        token = RefreshToken(
            user_id=user_id,
            token_hash=token_hash,
            expires_at=expires_at,
            user_agent=user_agent,
            ip_address=ip_address
        )
        self.session.add(token)
        await self.session.flush()
        await self.session.refresh(token)
        return token

    async def get(self, token_hash: str) -> Optional[RefreshToken]:
        """Get refresh token by hash."""
        query = select(RefreshToken).where(
            and_(
                RefreshToken.token_hash == token_hash,
                RefreshToken.is_revoked == False
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_user(self, user_id: UUID) -> List[RefreshToken]:
        """Get all refresh tokens for a user."""
        query = select(RefreshToken).where(
            and_(
                RefreshToken.user_id == user_id,
                RefreshToken.is_revoked == False
            )
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def revoke(self, token_hash: str) -> bool:
        """Revoke a refresh token."""
        token = await self.get(token_hash)
        if not token:
            return False
        token.is_revoked = True
        token.revoked_at = datetime.utcnow()
        await self.session.flush()
        return True

    async def revoke_all_user_tokens(self, user_id: UUID) -> int:
        """Revoke all refresh tokens for a user."""
        query = select(RefreshToken).where(
            and_(
                RefreshToken.user_id == user_id,
                RefreshToken.is_revoked == False
            )
        )
        result = await self.session.execute(query)
        tokens = result.scalars().all()
        for token in tokens:
            token.is_revoked = True
            token.revoked_at = datetime.utcnow()
        await self.session.flush()
        return len(tokens)

    async def cleanup_expired(self) -> int:
        """Delete expired tokens."""
        query = delete(RefreshToken).where(
            RefreshToken.expires_at < datetime.utcnow()
        )
        result = await self.session.execute(query)
        await self.session.flush()
        return result.rowcount

    async def cleanup_revoked(self, days: int = 7) -> int:
        """Delete revoked tokens older than specified days."""
        cutoff = datetime.utcnow() - timedelta(days=days)
        query = delete(RefreshToken).where(
            and_(
                RefreshToken.is_revoked == True,
                RefreshToken.revoked_at < cutoff
            )
        )
        result = await self.session.execute(query)
        await self.session.flush()
        return result.rowcount
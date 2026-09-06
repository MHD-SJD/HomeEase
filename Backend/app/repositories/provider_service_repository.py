"""
Provider service repository.
"""

from typing import Optional, List
from uuid import UUID

from sqlalchemy import select, and_, delete
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.provider_service import ProviderService
from app.models.service import Service


class ProviderServiceRepository:
    """Repository for ProviderService model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, provider_id: UUID, data: dict) -> ProviderService:
        """Add a service to a provider."""
        provider_service = ProviderService(provider_id=provider_id, **data)
        self.session.add(provider_service)
        await self.session.flush()
        await self.session.refresh(provider_service)
        return provider_service

    async def get(self, provider_service_id: UUID) -> Optional[ProviderService]:
        """Get provider service by ID."""
        query = select(ProviderService).where(ProviderService.id == provider_service_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_provider(self, provider_id: UUID, active_only: bool = True) -> List[ProviderService]:
        """Get all services for a provider."""
        query = select(ProviderService).where(ProviderService.provider_id == provider_id)
        if active_only:
            query = query.where(ProviderService.is_active == True)
        query = query.options(selectinload(ProviderService.service).selectinload(Service.category))
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_by_service(self, service_id: UUID) -> List[ProviderService]:
        """Get all providers offering a service."""
        query = select(ProviderService).where(
            and_(
                ProviderService.service_id == service_id,
                ProviderService.is_active == True
            )
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_by_provider_and_service(
        self,
        provider_id: UUID,
        service_id: UUID
    ) -> Optional[ProviderService]:
        """Get provider service by provider and service IDs."""
        query = select(ProviderService).where(
            and_(
                ProviderService.provider_id == provider_id,
                ProviderService.service_id == service_id
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def update(self, provider_service_id: UUID, data: dict) -> Optional[ProviderService]:
        """Update provider service."""
        ps = await self.get(provider_service_id)
        if not ps:
            return None
        for key, value in data.items():
            if value is not None and hasattr(ps, key):
                setattr(ps, key, value)
        await self.session.flush()
        await self.session.refresh(ps)
        return ps

    async def delete(self, provider_service_id: UUID) -> bool:
        """Delete provider service (soft delete)."""
        ps = await self.get(provider_service_id)
        if not ps:
            return False
        ps.is_active = False
        await self.session.flush()
        return True

    async def remove(self, provider_id: UUID, service_id: UUID) -> bool:
        """Remove a service from a provider."""
        ps = await self.get_by_provider_and_service(provider_id, service_id)
        if not ps:
            return False
        await self.session.delete(ps)
        await self.session.flush()
        return True

    async def count_by_provider(self, provider_id: UUID) -> int:
        """Count services for a provider."""
        from sqlalchemy import func
        query = select(func.count()).select_from(ProviderService).where(
            and_(
                ProviderService.provider_id == provider_id,
                ProviderService.is_active == True
            )
        )
        result = await self.session.execute(query)
        return result.scalar() or 0

    async def get_service_ids(self, provider_id: UUID) -> List[UUID]:
        """Get service IDs for a provider."""
        query = select(ProviderService.service_id).where(
            and_(
                ProviderService.provider_id == provider_id,
                ProviderService.is_active == True
            )
        )
        result = await self.session.execute(query)
        return result.scalars().all()
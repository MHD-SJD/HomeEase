"""
Provider availability repository.
"""

from typing import Optional, List
from uuid import UUID
from datetime import time

from sqlalchemy import select, and_, delete
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.provider_availability import ProviderAvailability


class ProviderAvailabilityRepository:
    """Repository for ProviderAvailability model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, provider_id: UUID, data: dict) -> ProviderAvailability:
        """Create provider availability."""
        availability = ProviderAvailability(provider_id=provider_id, **data)
        self.session.add(availability)
        await self.session.flush()
        await self.session.refresh(availability)
        return availability

    async def get(self, availability_id: UUID) -> Optional[ProviderAvailability]:
        """Get availability by ID."""
        query = select(ProviderAvailability).where(ProviderAvailability.id == availability_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_provider(self, provider_id: UUID) -> List[ProviderAvailability]:
        """Get all availability for a provider."""
        query = select(ProviderAvailability).where(
            ProviderAvailability.provider_id == provider_id
        ).order_by(ProviderAvailability.day_of_week)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_by_provider_and_day(self, provider_id: UUID, day_of_week: int) -> Optional[ProviderAvailability]:
        """Get availability for a provider on a specific day."""
        query = select(ProviderAvailability).where(
            and_(
                ProviderAvailability.provider_id == provider_id,
                ProviderAvailability.day_of_week == day_of_week
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def update(self, availability_id: UUID, data: dict) -> Optional[ProviderAvailability]:
        """Update availability."""
        availability = await self.get(availability_id)
        if not availability:
            return None
        for key, value in data.items():
            if value is not None and hasattr(availability, key):
                setattr(availability, key, value)
        await self.session.flush()
        await self.session.refresh(availability)
        return availability

    async def delete(self, availability_id: UUID) -> bool:
        """Delete availability."""
        availability = await self.get(availability_id)
        if not availability:
            return False
        await self.session.delete(availability)
        await self.session.flush()
        return True

    async def delete_by_provider(self, provider_id: UUID) -> int:
        """Delete all availability for a provider."""
        result = await self.session.execute(
            delete(ProviderAvailability).where(
                ProviderAvailability.provider_id == provider_id
            )
        )
        await self.session.flush()
        return result.rowcount

    async def is_available_at(
        self,
        provider_id: UUID,
        day_of_week: int,
        time_of_day: time
    ) -> bool:
        """Check if provider is available at a specific time."""
        query = select(ProviderAvailability).where(
            and_(
                ProviderAvailability.provider_id == provider_id,
                ProviderAvailability.day_of_week == day_of_week,
                ProviderAvailability.is_available == True,
                ProviderAvailability.start_time <= time_of_day,
                ProviderAvailability.end_time > time_of_day
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none() is not None

    async def bulk_create(self, provider_id: UUID, availabilities: List[dict]) -> List[ProviderAvailability]:
        """Bulk create availability slots."""
        created = []
        for data in availabilities:
            avail = await self.create(provider_id, data)
            created.append(avail)
        return created
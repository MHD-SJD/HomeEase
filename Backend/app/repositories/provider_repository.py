"""
Provider repository.
"""

from typing import Optional, List, Tuple
from uuid import UUID
from decimal import Decimal

from sqlalchemy import select, and_, or_, func, text
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.service_provider import ServiceProvider, VerificationStatus
from app.models.user import User, UserRole
from app.models.provider_service import ProviderService
from app.models.service import Service


class ProviderRepository:
    """Repository for ServiceProvider model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, user_id: UUID, data: dict) -> ServiceProvider:
        """Create a new provider."""
        provider = ServiceProvider(user_id=user_id, **data)
        self.session.add(provider)
        await self.session.flush()
        await self.session.refresh(provider)
        return provider

    async def get(self, provider_id: UUID) -> Optional[ServiceProvider]:
        """Get provider by ID."""
        query = select(ServiceProvider).where(ServiceProvider.id == provider_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_user(self, user_id: UUID) -> Optional[ServiceProvider]:
        """Get provider by user ID."""
        query = select(ServiceProvider).where(ServiceProvider.user_id == user_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_details(self, provider_id: UUID) -> Optional[ServiceProvider]:
        """Get provider with all related data."""
        query = (
            select(ServiceProvider)
            .where(ServiceProvider.id == provider_id)
            .options(
                selectinload(ServiceProvider.user),
                selectinload(ServiceProvider.caregiver),
                selectinload(ServiceProvider.provider_services)
                .selectinload(ProviderService.service)
                .selectinload(Service.category),
                selectinload(ServiceProvider.availability),
                selectinload(ServiceProvider.documents),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_user_with_details(self, user_id: UUID) -> Optional[ServiceProvider]:
        """Get provider by user ID with all related data."""
        query = (
            select(ServiceProvider)
            .where(ServiceProvider.user_id == user_id)
            .options(
                selectinload(ServiceProvider.user),
                selectinload(ServiceProvider.caregiver),
                selectinload(ServiceProvider.provider_services)
                .selectinload(ProviderService.service)
                .selectinload(Service.category),
                selectinload(ServiceProvider.availability),
                selectinload(ServiceProvider.documents),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_eligible_providers(
        self,
        service_id: Optional[UUID] = None,
        latitude: Optional[float] = None,
        longitude: Optional[float] = None,
        radius: Optional[int] = None,
        limit: int = 50,
        offset: int = 0
    ) -> Tuple[List[ServiceProvider], int]:
        """Get eligible providers for a service."""
        # Build base query
        query = select(ServiceProvider).where(
            and_(
                ServiceProvider.verification_status == VerificationStatus.VERIFIED,
                ServiceProvider.is_available == True,
                ServiceProvider.user.has(is_active=True)
            )
        )

        # Filter by service
        if service_id:
            query = query.where(
                ServiceProvider.provider_services.any(
                    and_(
                        ProviderService.service_id == service_id,
                        ProviderService.is_active == True
                    )
                )
            )

        # Count total
        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        # Add ordering and pagination
        query = query.offset(offset).limit(limit)

        # Execute
        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def search_providers(
        self,
        service_id: Optional[UUID] = None,
        category_id: Optional[UUID] = None,
        latitude: Optional[float] = None,
        longitude: Optional[float] = None,
        radius: Optional[int] = 10,
        rating_min: Optional[float] = None,
        experience_min: Optional[int] = None,
        price_min: Optional[float] = None,
        price_max: Optional[float] = None,
        is_available: bool = True,
        is_verified: bool = True,
        query_term: Optional[str] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceProvider], int]:
        """Search providers with filters."""
        # Build base query
        conditions = [
            ServiceProvider.verification_status == VerificationStatus.VERIFIED
            if is_verified else True,
            ServiceProvider.is_available == is_available,
            ServiceProvider.user.has(is_active=True)
        ]

        # Filter by service
        if service_id:
            conditions.append(
                ServiceProvider.provider_services.any(
                    and_(
                        ProviderService.service_id == service_id,
                        ProviderService.is_active == True
                    )
                )
            )

        # Filter by category
        if category_id:
            conditions.append(
                ServiceProvider.provider_services.any(
                    and_(
                        ProviderService.service.has(category_id=category_id),
                        ProviderService.is_active == True
                    )
                )
            )

        # Filter by rating
        if rating_min is not None:
            conditions.append(ServiceProvider.rating_avg >= rating_min)

        # Filter by experience
        if experience_min is not None:
            conditions.append(ServiceProvider.experience_years >= experience_min)

        # Filter by price
        if price_min is not None:
            conditions.append(ServiceProvider.hourly_rate >= price_min)
        if price_max is not None:
            conditions.append(ServiceProvider.hourly_rate <= price_max)

        # Search query
        if query_term:
            conditions.append(
                or_(
                    ServiceProvider.company_name.ilike(f"%{query_term}%"),
                    ServiceProvider.description.ilike(f"%{query_term}%"),
                    ServiceProvider.user.has(
                        User.full_name.ilike(f"%{query_term}%")
                    )
                )
            )

        query = select(ServiceProvider).where(and_(*conditions))

        # Count total
        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        # Add ordering - by rating, then by jobs completed
        query = query.order_by(
            ServiceProvider.rating_avg.desc(),
            ServiceProvider.jobs_completed.desc()
        )

        # Add pagination
        query = query.offset(offset).limit(limit)

        # Execute
        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def update(self, provider_id: UUID, data: dict) -> Optional[ServiceProvider]:
        """Update provider."""
        provider = await self.get(provider_id)
        if not provider:
            return None
        for key, value in data.items():
            if value is not None and hasattr(provider, key):
                setattr(provider, key, value)
        await self.session.flush()
        await self.session.refresh(provider)
        return provider

    async def update_verification_status(
        self,
        provider_id: UUID,
        status: VerificationStatus,
        verified_by: Optional[UUID] = None,
        rejection_reason: Optional[str] = None
    ) -> Optional[ServiceProvider]:
        """Update provider verification status."""
        provider = await self.get(provider_id)
        if not provider:
            return None
        provider.verification_status = status
        if status == VerificationStatus.VERIFIED:
            provider.verified_at = func.now()
            provider.verified_by = verified_by
            provider.rejection_reason = None
        elif status == VerificationStatus.REJECTED:
            provider.rejection_reason = rejection_reason
        await self.session.flush()
        await self.session.refresh(provider)
        return provider

    async def update_rating(self, provider_id: UUID, new_rating: float) -> Optional[ServiceProvider]:
        """Update provider rating (called when new review is added)."""
        provider = await self.get(provider_id)
        if not provider:
            return None
        # Calculate new average
        total = provider.rating_avg * provider.rating_count + new_rating
        provider.rating_count += 1
        provider.rating_avg = total / provider.rating_count
        await self.session.flush()
        await self.session.refresh(provider)
        return provider

    async def increment_jobs_completed(self, provider_id: UUID) -> Optional[ServiceProvider]:
        """Increment jobs completed count."""
        provider = await self.get(provider_id)
        if not provider:
            return None
        provider.jobs_completed += 1
        await self.session.flush()
        await self.session.refresh(provider)
        return provider

    async def get_nearby(
        self,
        latitude: float,
        longitude: float,
        radius: int = 10,
        limit: int = 20
    ) -> List[ServiceProvider]:
        """Get providers near a location."""
        # Use PostGIS or simple distance calculation
        # For now, use a simple bounding box
        lat_min = latitude - (radius / 111.0)
        lat_max = latitude + (radius / 111.0)
        lng_min = longitude - (radius / (111.0 * 111.0))
        lng_max = longitude + (radius / (111.0 * 111.0))

        query = (
            select(ServiceProvider)
            .where(
                and_(
                    ServiceProvider.verification_status == VerificationStatus.VERIFIED,
                    ServiceProvider.is_available == True,
                    ServiceProvider.user.has(is_active=True)
                )
            )
            .limit(limit)
        )
        # TODO: Add location filtering when provider_locations is joined
        result = await self.session.execute(query)
        return result.scalars().all()

    async def count_eligible_providers(self, service_id: UUID) -> int:
        """Count eligible providers for a service."""
        query = select(func.count()).select_from(ServiceProvider).where(
            and_(
                ServiceProvider.verification_status == VerificationStatus.VERIFIED,
                ServiceProvider.is_available == True,
                ServiceProvider.user.has(is_active=True),
                ServiceProvider.provider_services.any(
                    and_(
                        ProviderService.service_id == service_id,
                        ProviderService.is_active == True
                    )
                )
            )
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
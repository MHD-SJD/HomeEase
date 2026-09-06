"""
Service repository.
"""

from typing import Optional, List
from uuid import UUID

from sqlalchemy import select, and_, or_, func
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.service import Service
from app.models.service_category import ServiceCategory


class ServiceRepository:
    """Repository for Service model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> Service:
        """Create a new service."""
        service = Service(**data)
        self.session.add(service)
        await self.session.flush()
        await self.session.refresh(service)
        return service

    async def get(self, service_id: UUID) -> Optional[Service]:
        """Get service by ID."""
        query = select(Service).where(Service.id == service_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_slug(self, slug: str) -> Optional[Service]:
        """Get service by slug."""
        query = select(Service).where(Service.slug == slug)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_category(self, service_id: UUID) -> Optional[Service]:
        """Get service with category."""
        query = (
            select(Service)
            .where(Service.id == service_id)
            .options(selectinload(Service.category))
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_category(self, category_id: UUID, active_only: bool = True) -> List[Service]:
        """Get services by category."""
        query = select(Service).where(Service.category_id == category_id)
        if active_only:
            query = query.where(Service.is_active == True)
        query = query.order_by(Service.display_order, Service.name)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_by_category_hierarchy(self, category_id: UUID) -> List[Service]:
        """Get services in category and all subcategories."""
        # Get all subcategory IDs
        subquery = (
            select(ServiceCategory.id)
            .select_from(ServiceCategory)
            .where(
                or_(
                    ServiceCategory.id == category_id,
                    ServiceCategory.parent_id == category_id
                )
            )
        )
        # Get services in these categories
        query = select(Service).where(
            and_(
                Service.category_id.in_(subquery),
                Service.is_active == True
            )
        )
        query = query.order_by(Service.display_order, Service.name)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_all(self, active_only: bool = True) -> List[Service]:
        """Get all services."""
        query = select(Service)
        if active_only:
            query = query.where(Service.is_active == True)
        query = query.order_by(Service.display_order, Service.name)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def search(self, query_term: str, category_id: Optional[UUID] = None,
                    active_only: bool = True, limit: int = 20) -> List[Service]:
        """Search services by name or description."""
        query = select(Service)
        conditions = [
            or_(
                Service.name.ilike(f"%{query_term}%"),
                Service.description.ilike(f"%{query_term}%")
            )
        ]
        if category_id:
            conditions.append(Service.category_id == category_id)
        if active_only:
            conditions.append(Service.is_active == True)
        query = query.where(and_(*conditions))
        query = query.limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def update(self, service_id: UUID, data: dict) -> Optional[Service]:
        """Update service."""
        service = await self.get(service_id)
        if not service:
            return None
        for key, value in data.items():
            if value is not None and hasattr(service, key):
                setattr(service, key, value)
        await self.session.flush()
        await self.session.refresh(service)
        return service

    async def delete(self, service_id: UUID) -> bool:
        """Delete service (soft delete)."""
        service = await self.get(service_id)
        if not service:
            return False
        service.is_active = False
        await self.session.flush()
        return True

    async def exists(self, name: str, category_id: Optional[UUID] = None) -> bool:
        """Check if service exists by name."""
        conditions = [Service.name == name]
        if category_id:
            conditions.append(Service.category_id == category_id)
        query = select(func.count()).select_from(Service).where(and_(*conditions))
        result = await self.session.execute(query)
        return result.scalar() > 0

    async def count_by_category(self, category_id: UUID) -> int:
        """Count services in category."""
        query = select(func.count()).select_from(Service).where(
            Service.category_id == category_id
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
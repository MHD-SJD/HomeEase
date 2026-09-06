"""
Service category repository.
"""

from typing import Optional, List
from uuid import UUID

from sqlalchemy import select, and_, or_
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.service_category import ServiceCategory


class ServiceCategoryRepository:
    """Repository for ServiceCategory model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> ServiceCategory:
        """Create a new service category."""
        category = ServiceCategory(**data)
        self.session.add(category)
        await self.session.flush()
        await self.session.refresh(category)
        return category

    async def get(self, category_id: UUID) -> Optional[ServiceCategory]:
        """Get category by ID."""
        query = select(ServiceCategory).where(ServiceCategory.id == category_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_slug(self, slug: str) -> Optional[ServiceCategory]:
        """Get category by slug."""
        query = select(ServiceCategory).where(ServiceCategory.slug == slug)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_children(self, category_id: UUID) -> Optional[ServiceCategory]:
        """Get category with children."""
        query = (
            select(ServiceCategory)
            .where(ServiceCategory.id == category_id)
            .options(selectinload(ServiceCategory.children))
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_all(self, active_only: bool = True) -> List[ServiceCategory]:
        """Get all categories."""
        query = select(ServiceCategory)
        if active_only:
            query = query.where(ServiceCategory.is_active == True)
        query = query.order_by(ServiceCategory.display_order)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_roots(self, active_only: bool = True) -> List[ServiceCategory]:
        """Get root categories (no parent)."""
        query = select(ServiceCategory).where(ServiceCategory.parent_id.is_(None))
        if active_only:
            query = query.where(ServiceCategory.is_active == True)
        query = query.order_by(ServiceCategory.display_order)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_hierarchy(self, active_only: bool = True) -> List[ServiceCategory]:
        """Get full category hierarchy."""
        query = select(ServiceCategory)
        if active_only:
            query = query.where(ServiceCategory.is_active == True)
        query = query.options(
            selectinload(ServiceCategory.children)
            .selectinload(ServiceCategory.children)
        )
        query = query.where(ServiceCategory.parent_id.is_(None))
        query = query.order_by(ServiceCategory.display_order)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def update(self, category_id: UUID, data: dict) -> Optional[ServiceCategory]:
        """Update category."""
        category = await self.get(category_id)
        if not category:
            return None
        for key, value in data.items():
            if value is not None and hasattr(category, key):
                setattr(category, key, value)
        await self.session.flush()
        await self.session.refresh(category)
        return category

    async def delete(self, category_id: UUID) -> bool:
        """Delete category (soft delete)."""
        category = await self.get(category_id)
        if not category:
            return False
        category.is_active = False
        await self.session.flush()
        return True

    async def exists(self, name: str) -> bool:
        """Check if category exists by name."""
        from sqlalchemy import func
        query = select(func.count()).select_from(ServiceCategory).where(
            ServiceCategory.name == name
        )
        result = await self.session.execute(query)
        return result.scalar() > 0

    async def count_services(self, category_id: UUID) -> int:
        """Count services in category."""
        from sqlalchemy import func
        from app.models.service import Service
        query = select(func.count()).select_from(Service).where(
            Service.category_id == category_id
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
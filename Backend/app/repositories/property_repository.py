"""
Property repository for database operations.
"""

from typing import Optional, List, Tuple
from uuid import UUID

from sqlalchemy import select, and_, func
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.property import Property


class PropertyRepository:
    """Repository for Property model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> Property:
        """Create a new property."""
        property = Property(**data)
        self.session.add(property)
        await self.session.flush()
        await self.session.refresh(property)
        return property

    async def get(self, property_id: UUID) -> Optional[Property]:
        """Get property by ID."""
        query = select(Property).where(Property.id == property_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_details(self, property_id: UUID) -> Optional[Property]:
        """Get property with maintenance records."""
        query = (
            select(Property)
            .where(Property.id == property_id)
            .options(
                selectinload(Property.maintenance_records)
                .selectinload(Property.maintenance_records.service),
                selectinload(Property.maintenance_records)
                .selectinload(Property.maintenance_records.provider),
                selectinload(Property.maintenance_records)
                .selectinload(Property.maintenance_records.warranty),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_customer(
        self,
        customer_id: UUID,
        active_only: bool = True,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Property], int]:
        """Get properties by customer."""
        conditions = [Property.customer_id == customer_id]
        if active_only:
            conditions.append(Property.is_active == True)

        query = select(Property).where(and_(*conditions))
        query = query.order_by(Property.is_default.desc(), Property.created_at.desc())

        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        query = query.offset(offset).limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_default(self, customer_id: UUID) -> Optional[Property]:
        """Get default property for a customer."""
        query = select(Property).where(
            and_(
                Property.customer_id == customer_id,
                Property.is_default == True,
                Property.is_active == True
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def update(self, property_id: UUID, data: dict) -> Optional[Property]:
        """Update property."""
        property = await self.get(property_id)
        if not property:
            return None
        for key, value in data.items():
            if value is not None and hasattr(property, key):
                setattr(property, key, value)
        await self.session.flush()
        await self.session.refresh(property)
        return property

    async def delete(self, property_id: UUID) -> bool:
        """Delete property (soft delete)."""
        property = await self.get(property_id)
        if not property:
            return False
        property.is_active = False
        await self.session.flush()
        return True

    async def set_default(self, property_id: UUID) -> Optional[Property]:
        """Set property as default."""
        property = await self.get(property_id)
        if not property:
            return None
        # Unset others
        await self.session.execute(
            update(Property)
            .where(
                and_(
                    Property.customer_id == property.customer_id,
                    Property.is_default == True
                )
            )
            .values(is_default=False)
        )
        property.is_default = True
        await self.session.flush()
        await self.session.refresh(property)
        return property

    async def count_by_customer(self, customer_id: UUID) -> int:
        """Count properties for a customer."""
        query = select(func.count()).select_from(Property).where(
            and_(
                Property.customer_id == customer_id,
                Property.is_active == True
            )
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
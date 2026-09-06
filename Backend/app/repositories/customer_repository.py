"""
Customer repository for database operations.
"""

from typing import Optional
from uuid import UUID

from sqlalchemy import select, and_, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.customer import Customer
from app.models.user import User
from app.core.exceptions import NotFoundError


class CustomerRepository:
    """Repository for Customer model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, user_id: UUID, data: dict) -> Customer:
        """Create a new customer profile."""
        customer = Customer(user_id=user_id, **data)
        self.session.add(customer)
        await self.session.flush()
        await self.session.refresh(customer)
        return customer

    async def get(self, customer_id: UUID) -> Optional[Customer]:
        """Get customer by ID."""
        query = select(Customer).where(Customer.id == customer_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_user(self, user_id: UUID) -> Optional[Customer]:
        """Get customer by user ID."""
        query = select(Customer).where(Customer.user_id == user_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_details(self, customer_id: UUID) -> Optional[Customer]:
        """Get customer with all related data."""
        query = (
            select(Customer)
            .where(Customer.id == customer_id)
            .options(
                selectinload(Customer.user),
                selectinload(Customer.addresses),
                selectinload(Customer.emergency_contacts),
                selectinload(Customer.notification_preference),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_user_with_details(self, user_id: UUID) -> Optional[Customer]:
        """Get customer by user ID with all related data."""
        query = (
            select(Customer)
            .where(Customer.user_id == user_id)
            .options(
                selectinload(Customer.user),
                selectinload(Customer.addresses),
                selectinload(Customer.emergency_contacts),
                selectinload(Customer.notification_preference),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def update(self, customer_id: UUID, data: dict) -> Optional[Customer]:
        """Update customer profile."""
        customer = await self.get(customer_id)
        if not customer:
            return None
        for key, value in data.items():
            if value is not None and hasattr(customer, key):
                setattr(customer, key, value)
        await self.session.flush()
        await self.session.refresh(customer)
        return customer

    async def update_profile_image(self, customer_id: UUID, image_path: str) -> Optional[Customer]:
        """Update customer profile image."""
        customer = await self.get(customer_id)
        if not customer:
            return None
        customer.profile_image = image_path
        await self.session.flush()
        await self.session.refresh(customer)
        return customer

    async def delete(self, customer_id: UUID) -> bool:
        """Delete customer profile."""
        customer = await self.get(customer_id)
        if not customer:
            return False
        await self.session.delete(customer)
        await self.session.flush()
        return True

    async def count_customers(self) -> int:
        """Count total customers."""
        from sqlalchemy import func
        query = select(func.count()).select_from(Customer)
        result = await self.session.execute(query)
        return result.scalar() or 0

    async def get_customers_with_pagination(self, limit: int = 20, offset: int = 0):
        """Get customers with pagination."""
        query = (
            select(Customer)
            .options(selectinload(Customer.user))
            .offset(offset)
            .limit(limit)
            .order_by(Customer.created_at.desc())
        )
        result = await self.session.execute(query)
        return result.scalars().all()
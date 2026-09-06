"""
Address repository for database operations.
"""

from typing import Optional, List
from uuid import UUID

from sqlalchemy import select, and_, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.customer_address import CustomerAddress
from app.core.exceptions import NotFoundError


class AddressRepository:
    """Repository for CustomerAddress model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, customer_id: UUID, data: dict) -> CustomerAddress:
        """Create a new address."""
        # If this is set as default, unset other defaults
        if data.get("is_default", False):
            await self._unset_default_address(customer_id)

        address = CustomerAddress(customer_id=customer_id, **data)
        self.session.add(address)
        await self.session.flush()
        await self.session.refresh(address)
        return address

    async def get(self, address_id: UUID) -> Optional[CustomerAddress]:
        """Get address by ID."""
        query = select(CustomerAddress).where(CustomerAddress.id == address_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_customer(self, customer_id: UUID) -> List[CustomerAddress]:
        """Get all addresses for a customer."""
        query = (
            select(CustomerAddress)
            .where(
                and_(
                    CustomerAddress.customer_id == customer_id,
                    CustomerAddress.is_active == True
                )
            )
            .order_by(CustomerAddress.is_default.desc(), CustomerAddress.created_at.desc())
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_default(self, customer_id: UUID) -> Optional[CustomerAddress]:
        """Get default address for a customer."""
        query = select(CustomerAddress).where(
            and_(
                CustomerAddress.customer_id == customer_id,
                CustomerAddress.is_default == True,
                CustomerAddress.is_active == True
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def update(self, address_id: UUID, data: dict) -> Optional[CustomerAddress]:
        """Update address."""
        address = await self.get(address_id)
        if not address:
            return None

        # If setting as default, unset other defaults for this customer
        if data.get("is_default", False):
            await self._unset_default_address(address.customer_id)

        for key, value in data.items():
            if value is not None and hasattr(address, key):
                setattr(address, key, value)
        await self.session.flush()
        await self.session.refresh(address)
        return address

    async def delete(self, address_id: UUID) -> bool:
        """Delete address (soft delete)."""
        address = await self.get(address_id)
        if not address:
            return False
        address.is_active = False
        await self.session.flush()
        return True

    async def set_default(self, address_id: UUID) -> Optional[CustomerAddress]:
        """Set address as default."""
        address = await self.get(address_id)
        if not address:
            return None
        await self._unset_default_address(address.customer_id)
        address.is_default = True
        await self.session.flush()
        await self.session.refresh(address)
        return address

    async def _unset_default_address(self, customer_id: UUID) -> None:
        """Unset default address for a customer."""
        await self.session.execute(
            update(CustomerAddress)
            .where(
                and_(
                    CustomerAddress.customer_id == customer_id,
                    CustomerAddress.is_default == True
                )
            )
            .values(is_default=False)
        )
        await self.session.flush()

    async def count_by_customer(self, customer_id: UUID) -> int:
        """Count addresses for a customer."""
        from sqlalchemy import func
        query = select(func.count()).select_from(CustomerAddress).where(
            and_(
                CustomerAddress.customer_id == customer_id,
                CustomerAddress.is_active == True
            )
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
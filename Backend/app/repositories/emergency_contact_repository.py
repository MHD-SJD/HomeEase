"""
Emergency contact repository for database operations.
"""

from typing import Optional, List
from uuid import UUID

from sqlalchemy import select, and_, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.emergency_contact import EmergencyContact


class EmergencyContactRepository:
    """Repository for EmergencyContact model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, customer_id: UUID, data: dict) -> EmergencyContact:
        """Create a new emergency contact."""
        # If this is set as primary, unset other primary
        if data.get("is_primary", False):
            await self._unset_primary_contact(customer_id)

        contact = EmergencyContact(customer_id=customer_id, **data)
        self.session.add(contact)
        await self.session.flush()
        await self.session.refresh(contact)
        return contact

    async def get(self, contact_id: UUID) -> Optional[EmergencyContact]:
        """Get contact by ID."""
        query = select(EmergencyContact).where(EmergencyContact.id == contact_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_customer(self, customer_id: UUID) -> List[EmergencyContact]:
        """Get all contacts for a customer."""
        query = (
            select(EmergencyContact)
            .where(
                and_(
                    EmergencyContact.customer_id == customer_id,
                    EmergencyContact.is_active == True
                )
            )
            .order_by(EmergencyContact.is_primary.desc(), EmergencyContact.created_at.desc())
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_primary(self, customer_id: UUID) -> Optional[EmergencyContact]:
        """Get primary contact for a customer."""
        query = select(EmergencyContact).where(
            and_(
                EmergencyContact.customer_id == customer_id,
                EmergencyContact.is_primary == True,
                EmergencyContact.is_active == True
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def update(self, contact_id: UUID, data: dict) -> Optional[EmergencyContact]:
        """Update contact."""
        contact = await self.get(contact_id)
        if not contact:
            return None

        # If setting as primary, unset other primary for this customer
        if data.get("is_primary", False):
            await self._unset_primary_contact(contact.customer_id)

        for key, value in data.items():
            if value is not None and hasattr(contact, key):
                setattr(contact, key, value)
        await self.session.flush()
        await self.session.refresh(contact)
        return contact

    async def delete(self, contact_id: UUID) -> bool:
        """Delete contact (soft delete)."""
        contact = await self.get(contact_id)
        if not contact:
            return False
        contact.is_active = False
        await self.session.flush()
        return True

    async def set_primary(self, contact_id: UUID) -> Optional[EmergencyContact]:
        """Set contact as primary."""
        contact = await self.get(contact_id)
        if not contact:
            return None
        await self._unset_primary_contact(contact.customer_id)
        contact.is_primary = True
        await self.session.flush()
        await self.session.refresh(contact)
        return contact

    async def _unset_primary_contact(self, customer_id: UUID) -> None:
        """Unset primary contact for a customer."""
        await self.session.execute(
            update(EmergencyContact)
            .where(
                and_(
                    EmergencyContact.customer_id == customer_id,
                    EmergencyContact.is_primary == True
                )
            )
            .values(is_primary=False)
        )
        await self.session.flush()

    async def count_by_customer(self, customer_id: UUID) -> int:
        """Count contacts for a customer."""
        from sqlalchemy import func
        query = select(func.count()).select_from(EmergencyContact).where(
            and_(
                EmergencyContact.customer_id == customer_id,
                EmergencyContact.is_active == True
            )
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
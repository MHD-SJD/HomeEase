"""
Warranty repository for database operations.
"""

from typing import Optional, List, Tuple
from uuid import UUID
from datetime import datetime, timedelta

from sqlalchemy import select, and_, or_, func, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.warranty import Warranty, WarrantyStatus


class WarrantyRepository:
    """Repository for Warranty model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> Warranty:
        """Create a new warranty."""
        warranty = Warranty(**data)
        self.session.add(warranty)
        await self.session.flush()
        await self.session.refresh(warranty)
        return warranty

    async def get(self, warranty_id: UUID) -> Optional[Warranty]:
        """Get warranty by ID."""
        query = select(Warranty).where(Warranty.id == warranty_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_qr_code(self, qr_code: str) -> Optional[Warranty]:
        """Get warranty by QR code identifier."""
        query = select(Warranty).where(Warranty.qr_code_identifier == qr_code)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_booking(self, booking_id: UUID) -> Optional[Warranty]:
        """Get warranty by booking ID."""
        query = select(Warranty).where(Warranty.booking_id == booking_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_details(self, warranty_id: UUID) -> Optional[Warranty]:
        """Get warranty with related data."""
        query = (
            select(Warranty)
            .where(Warranty.id == warranty_id)
            .options(
                selectinload(Warranty.customer).selectinload(Warranty.customer.user),
                selectinload(Warranty.provider).selectinload(Warranty.provider.user),
                selectinload(Warranty.booking),
                selectinload(Warranty.maintenance_records),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_customer(
        self,
        customer_id: UUID,
        status: Optional[WarrantyStatus] = None,
        active_only: bool = True,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Warranty], int]:
        """Get warranties by customer."""
        conditions = [Warranty.customer_id == customer_id]
        if status:
            conditions.append(Warranty.status == status)
        if active_only:
            conditions.append(Warranty.status == WarrantyStatus.ACTIVE)

        query = select(Warranty).where(and_(*conditions))
        query = query.order_by(Warranty.created_at.desc())

        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        query = query.offset(offset).limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_by_provider(
        self,
        provider_id: UUID,
        status: Optional[WarrantyStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Warranty], int]:
        """Get warranties by provider."""
        conditions = [Warranty.provider_id == provider_id]
        if status:
            conditions.append(Warranty.status == status)

        query = select(Warranty).where(and_(*conditions))
        query = query.order_by(Warranty.created_at.desc())

        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        query = query.offset(offset).limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_expiring_warranties(self, days_before: int = 7) -> List[Warranty]:
        """Get warranties expiring soon."""
        today = datetime.utcnow()
        expiry_threshold = today + timedelta(days=days_before)
        query = select(Warranty).where(
            and_(
                Warranty.status == WarrantyStatus.ACTIVE,
                Warranty.expiry_date <= expiry_threshold,
                Warranty.expiry_date > today
            )
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_expired_warranties(self) -> List[Warranty]:
        """Get expired warranties."""
        query = select(Warranty).where(
            and_(
                Warranty.status == WarrantyStatus.ACTIVE,
                Warranty.expiry_date <= datetime.utcnow()
            )
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def update(self, warranty_id: UUID, data: dict) -> Optional[Warranty]:
        """Update warranty."""
        warranty = await self.get(warranty_id)
        if not warranty:
            return None
        for key, value in data.items():
            if value is not None and hasattr(warranty, key):
                setattr(warranty, key, value)
        await self.session.flush()
        await self.session.refresh(warranty)
        return warranty

    async def update_status(
        self,
        warranty_id: UUID,
        status: WarrantyStatus,
        **kwargs
    ) -> Optional[Warranty]:
        """Update warranty status."""
        data = {"status": status, **kwargs}
        return await self.update(warranty_id, data)

    async def expire_warranties(self) -> int:
        """Expire warranties that have passed expiry date."""
        result = await self.session.execute(
            update(Warranty)
            .where(
                and_(
                    Warranty.status == WarrantyStatus.ACTIVE,
                    Warranty.expiry_date <= datetime.utcnow()
                )
            )
            .values(status=WarrantyStatus.EXPIRED)
        )
        await self.session.flush()
        return result.rowcount

    async def count_by_status(self, status: WarrantyStatus) -> int:
        """Count warranties by status."""
        query = select(func.count()).select_from(Warranty).where(
            Warranty.status == status
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
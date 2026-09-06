"""
Quotation repository for database operations.
"""

from typing import Optional, List, Tuple
from uuid import UUID
from datetime import datetime

from sqlalchemy import select, and_, or_, func, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.quotation import Quotation, QuotationStatus


class QuotationRepository:
    """Repository for Quotation model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> Quotation:
        """Create a new quotation."""
        quotation = Quotation(**data)
        self.session.add(quotation)
        await self.session.flush()
        await self.session.refresh(quotation)
        return quotation

    async def get(self, quotation_id: UUID) -> Optional[Quotation]:
        """Get quotation by ID."""
        query = select(Quotation).where(Quotation.id == quotation_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_details(self, quotation_id: UUID) -> Optional[Quotation]:
        """Get quotation with related data."""
        query = (
            select(Quotation)
            .where(Quotation.id == quotation_id)
            .options(
                selectinload(Quotation.service_request),
                selectinload(Quotation.provider).selectinload(Quotation.provider.user),
                selectinload(Quotation.status_history),
                selectinload(Quotation.booking),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_request(self, request_id: UUID) -> List[Quotation]:
        """Get all quotations for a request."""
        query = (
            select(Quotation)
            .where(Quotation.request_id == request_id)
            .order_by(Quotation.price.asc())
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_by_request_with_details(self, request_id: UUID) -> List[Quotation]:
        """Get all quotations for a request with details."""
        query = (
            select(Quotation)
            .where(Quotation.request_id == request_id)
            .options(
                selectinload(Quotation.provider).selectinload(Quotation.provider.user),
                selectinload(Quotation.status_history),
            )
            .order_by(Quotation.price.asc())
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_by_provider(self, provider_id: UUID, status: Optional[QuotationStatus] = None) -> List[Quotation]:
        """Get quotations by provider."""
        conditions = [Quotation.provider_id == provider_id]
        if status:
            conditions.append(Quotation.status == status)

        query = select(Quotation).where(and_(*conditions))
        query = query.order_by(Quotation.created_at.desc())

        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_by_provider_and_request(
        self,
        provider_id: UUID,
        request_id: UUID
    ) -> Optional[Quotation]:
        """Get quotation by provider and request."""
        query = select(Quotation).where(
            and_(
                Quotation.provider_id == provider_id,
                Quotation.request_id == request_id
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_active_for_request(self, request_id: UUID) -> List[Quotation]:
        """Get active (submitted, not expired) quotations for a request."""
        query = select(Quotation).where(
            and_(
                Quotation.request_id == request_id,
                Quotation.status == QuotationStatus.SUBMITTED,
                Quotation.expires_at > datetime.utcnow()
            )
        )
        query = query.order_by(Quotation.price.asc())
        result = await self.session.execute(query)
        return result.scalars().all()

    async def update(self, quotation_id: UUID, data: dict) -> Optional[Quotation]:
        """Update quotation."""
        quotation = await self.get(quotation_id)
        if not quotation:
            return None
        for key, value in data.items():
            if value is not None and hasattr(quotation, key):
                setattr(quotation, key, value)
        await self.session.flush()
        await self.session.refresh(quotation)
        return quotation

    async def update_status(
        self,
        quotation_id: UUID,
        status: QuotationStatus,
        **kwargs
    ) -> Optional[Quotation]:
        """Update quotation status."""
        data = {"status": status, **kwargs}
        return await self.update(quotation_id, data)

    async def accept(self, quotation_id: UUID) -> Optional[Quotation]:
        """Accept a quotation."""
        return await self.update_status(
            quotation_id,
            QuotationStatus.ACCEPTED,
            accepted_at=func.now()
        )

    async def reject(self, quotation_id: UUID) -> Optional[Quotation]:
        """Reject a quotation."""
        return await self.update_status(
            quotation_id,
            QuotationStatus.REJECTED,
            rejected_at=func.now()
        )

    async def withdraw(self, quotation_id: UUID) -> Optional[Quotation]:
        """Withdraw a quotation."""
        return await self.update_status(
            quotation_id,
            QuotationStatus.WITHDRAWN,
            withdrawn_at=func.now()
        )

    async def expire_expired_quotations(self) -> int:
        """Expire quotations that have passed their expiration date."""
        result = await self.session.execute(
            update(Quotation)
            .where(
                and_(
                    Quotation.status == QuotationStatus.SUBMITTED,
                    Quotation.expires_at <= datetime.utcnow()
                )
            )
            .values(status=QuotationStatus.EXPIRED)
        )
        await self.session.flush()
        return result.rowcount

    async def reject_others_for_request(self, accepted_quotation_id: UUID, request_id: UUID) -> int:
        """Reject all other quotations for a request when one is accepted."""
        result = await self.session.execute(
            update(Quotation)
            .where(
                and_(
                    Quotation.request_id == request_id,
                    Quotation.id != accepted_quotation_id,
                    Quotation.status == QuotationStatus.SUBMITTED
                )
            )
            .values(
                status=QuotationStatus.REJECTED,
                rejected_at=func.now()
            )
        )
        await self.session.flush()
        return result.rowcount

    async def get_statistics_for_request(self, request_id: UUID) -> dict:
        """Get statistics for quotations on a request."""
        from sqlalchemy import func

        query = select(
            func.count().label("total"),
            func.min(Quotation.price).label("min_price"),
            func.max(Quotation.price).label("max_price"),
            func.avg(Quotation.price).label("avg_price")
        ).where(
            and_(
                Quotation.request_id == request_id,
                Quotation.status == QuotationStatus.SUBMITTED
            )
        )
        result = await self.session.execute(query)
        stats = result.one()

        return {
            "total": stats.total or 0,
            "min_price": float(stats.min_price) if stats.min_price else None,
            "max_price": float(stats.max_price) if stats.max_price else None,
            "avg_price": float(stats.avg_price) if stats.avg_price else None
        }

    async def count_by_request(self, request_id: UUID) -> int:
        """Count quotations for a request."""
        query = select(func.count()).select_from(Quotation).where(
            Quotation.request_id == request_id
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
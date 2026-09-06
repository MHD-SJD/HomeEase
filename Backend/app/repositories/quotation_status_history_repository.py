"""
Quotation status history repository.
"""

from typing import Optional, List
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.quotation_status_history import QuotationStatusHistory
from app.models.quotation import QuotationStatus


class QuotationStatusHistoryRepository:
    """Repository for QuotationStatusHistory model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, quotation_id: UUID, status: QuotationStatus, changed_by: Optional[UUID] = None, notes: Optional[str] = None) -> QuotationStatusHistory:
        """Create a new status history entry."""
        history = QuotationStatusHistory(
            quotation_id=quotation_id,
            status=status,
            changed_by=changed_by,
            notes=notes
        )
        self.session.add(history)
        await self.session.flush()
        await self.session.refresh(history)
        return history

    async def get_by_quotation(self, quotation_id: UUID) -> List[QuotationStatusHistory]:
        """Get all status history entries for a quotation."""
        query = select(QuotationStatusHistory).where(
            QuotationStatusHistory.quotation_id == quotation_id
        ).order_by(QuotationStatusHistory.created_at.asc())
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_latest(self, quotation_id: UUID) -> Optional[QuotationStatusHistory]:
        """Get the latest status history entry for a quotation."""
        query = select(QuotationStatusHistory).where(
            QuotationStatusHistory.quotation_id == quotation_id
        ).order_by(QuotationStatusHistory.created_at.desc()).limit(1)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()
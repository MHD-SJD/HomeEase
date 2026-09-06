"""
Booking status history repository.
"""

from typing import Optional, List
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.booking_status_history import BookingStatusHistory
from app.models.booking import BookingStatus


class BookingStatusHistoryRepository:
    """Repository for BookingStatusHistory model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(
        self,
        booking_id: UUID,
        status: BookingStatus,
        changed_by: Optional[UUID] = None,
        changed_by_role: Optional[str] = None,
        notes: Optional[str] = None
    ) -> BookingStatusHistory:
        """Create a new status history entry."""
        history = BookingStatusHistory(
            booking_id=booking_id,
            status=status,
            changed_by=changed_by,
            changed_by_role=changed_by_role,
            notes=notes
        )
        self.session.add(history)
        await self.session.flush()
        await self.session.refresh(history)
        return history

    async def get_by_booking(self, booking_id: UUID) -> List[BookingStatusHistory]:
        """Get all status history entries for a booking."""
        query = select(BookingStatusHistory).where(
            BookingStatusHistory.booking_id == booking_id
        ).order_by(BookingStatusHistory.created_at.asc())
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_latest(self, booking_id: UUID) -> Optional[BookingStatusHistory]:
        """Get the latest status history entry for a booking."""
        query = select(BookingStatusHistory).where(
            BookingStatusHistory.booking_id == booking_id
        ).order_by(BookingStatusHistory.created_at.desc()).limit(1)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()
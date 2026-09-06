"""
Booking repository for database operations.
"""

from typing import Optional, List, Tuple
from uuid import UUID
from datetime import datetime, timedelta

from sqlalchemy import select, and_, or_, func, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.booking import Booking, BookingStatus


class BookingRepository:
    """Repository for Booking model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> Booking:
        """Create a new booking."""
        booking = Booking(**data)
        self.session.add(booking)
        await self.session.flush()
        await self.session.refresh(booking)
        return booking

    async def get(self, booking_id: UUID) -> Optional[Booking]:
        """Get booking by ID."""
        query = select(Booking).where(Booking.id == booking_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_details(self, booking_id: UUID) -> Optional[Booking]:
        """Get booking with related data."""
        query = (
            select(Booking)
            .where(Booking.id == booking_id)
            .options(
                selectinload(Booking.customer).selectinload(Booking.customer.user),
                selectinload(Booking.provider).selectinload(Booking.provider.user),
                selectinload(Booking.service).selectinload(Booking.service.category),
                selectinload(Booking.status_history),
                selectinload(Booking.cancellation_record),
                selectinload(Booking.payments),
                selectinload(Booking.review),
                selectinload(Booking.complaint),
                selectinload(Booking.warranty),
                selectinload(Booking.service_request),
                selectinload(Booking.quotation),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_customer(
        self,
        customer_id: UUID,
        status: Optional[BookingStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Booking], int]:
        """Get bookings by customer with pagination."""
        conditions = [Booking.customer_id == customer_id]
        if status:
            conditions.append(Booking.status == status)

        query = select(Booking).where(and_(*conditions))
        query = query.order_by(Booking.created_at.desc())

        # Count total
        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        # Add pagination
        query = query.offset(offset).limit(limit)

        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_by_provider(
        self,
        provider_id: UUID,
        status: Optional[BookingStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Booking], int]:
        """Get bookings by provider with pagination."""
        conditions = [Booking.provider_id == provider_id]
        if status:
            conditions.append(Booking.status == status)

        query = select(Booking).where(and_(*conditions))
        query = query.order_by(Booking.created_at.desc())

        # Count total
        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        # Add pagination
        query = query.offset(offset).limit(limit)

        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_active_by_provider(self, provider_id: UUID) -> List[Booking]:
        """Get active bookings for a provider."""
        query = select(Booking).where(
            and_(
                Booking.provider_id == provider_id,
                Booking.status.in_([
                    BookingStatus.PENDING_PROVIDER_ACCEPTANCE,
                    BookingStatus.CONFIRMED,
                    BookingStatus.PROVIDER_ON_THE_WAY,
                    BookingStatus.PROVIDER_ARRIVED,
                    BookingStatus.SERVICE_IN_PROGRESS,
                ])
            )
        )
        query = query.order_by(Booking.scheduled_date.asc())
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_active_by_customer(self, customer_id: UUID) -> List[Booking]:
        """Get active bookings for a customer."""
        query = select(Booking).where(
            and_(
                Booking.customer_id == customer_id,
                Booking.status.in_([
                    BookingStatus.PENDING_PROVIDER_ACCEPTANCE,
                    BookingStatus.CONFIRMED,
                    BookingStatus.PROVIDER_ON_THE_WAY,
                    BookingStatus.PROVIDER_ARRIVED,
                    BookingStatus.SERVICE_IN_PROGRESS,
                ])
            )
        )
        query = query.order_by(Booking.scheduled_date.asc())
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_overdue_pending_acceptance(self, hours: int = 24) -> List[Booking]:
        """Get bookings pending acceptance for too long."""
        cutoff = datetime.utcnow() - timedelta(hours=hours)
        query = select(Booking).where(
            and_(
                Booking.status == BookingStatus.PENDING_PROVIDER_ACCEPTANCE,
                Booking.created_at < cutoff
            )
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def update(self, booking_id: UUID, data: dict) -> Optional[Booking]:
        """Update booking."""
        booking = await self.get(booking_id)
        if not booking:
            return None
        for key, value in data.items():
            if value is not None and hasattr(booking, key):
                setattr(booking, key, value)
        await self.session.flush()
        await self.session.refresh(booking)
        return booking

    async def update_status(
        self,
        booking_id: UUID,
        status: BookingStatus,
        **kwargs
    ) -> Optional[Booking]:
        """Update booking status."""
        data = {"status": status, **kwargs}
        return await self.update(booking_id, data)

    async def accept_booking(self, booking_id: UUID, provider_notes: Optional[str] = None) -> Optional[Booking]:
        """Accept a booking."""
        return await self.update_status(
            booking_id,
            BookingStatus.CONFIRMED,
            confirmed_at=func.now(),
            provider_notes=provider_notes
        )

    async def reject_booking(self, booking_id: UUID, reason: str) -> Optional[Booking]:
        """Reject a booking (cancel with reason)."""
        return await self.update_status(
            booking_id,
            BookingStatus.CANCELLED,
            cancelled_at=func.now(),
            cancellation_reason=reason
        )

    async def cancel_booking(self, booking_id: UUID, reason: str, cancelled_by: UUID) -> Optional[Booking]:
        """Cancel a booking."""
        return await self.update_status(
            booking_id,
            BookingStatus.CANCELLED,
            cancelled_at=func.now(),
            cancellation_reason=reason,
            cancelled_by=cancelled_by
        )

    async def start_service(self, booking_id: UUID) -> Optional[Booking]:
        """Start the service."""
        return await self.update_status(
            booking_id,
            BookingStatus.SERVICE_IN_PROGRESS,
            started_at=func.now()
        )

    async def complete_service(self, booking_id: UUID) -> Optional[Booking]:
        """Complete the service."""
        return await self.update_status(
            booking_id,
            BookingStatus.SERVICE_COMPLETED,
            completed_at=func.now()
        )

    async def confirm_completion(self, booking_id: UUID) -> Optional[Booking]:
        """Customer confirms completion."""
        return await self.update_status(
            booking_id,
            BookingStatus.CUSTOMER_CONFIRMED,
            customer_confirmed_at=func.now()
        )

    async def mark_disputed(self, booking_id: UUID) -> Optional[Booking]:
        """Mark booking as disputed."""
        return await self.update_status(booking_id, BookingStatus.DISPUTED)

    async def get_conflicting_bookings(
        self,
        provider_id: UUID,
        scheduled_date: datetime,
        scheduled_time: str,
        exclude_booking_id: Optional[UUID] = None
    ) -> List[Booking]:
        """Get conflicting bookings for a provider."""
        conditions = [
            Booking.provider_id == provider_id,
            Booking.scheduled_date == scheduled_date,
            Booking.scheduled_time == scheduled_time,
            Booking.status.in_([
                BookingStatus.CONFIRMED,
                BookingStatus.PROVIDER_ON_THE_WAY,
                BookingStatus.PROVIDER_ARRIVED,
                BookingStatus.SERVICE_IN_PROGRESS,
            ])
        ]
        if exclude_booking_id:
            conditions.append(Booking.id != exclude_booking_id)

        query = select(Booking).where(and_(*conditions))
        result = await self.session.execute(query)
        return result.scalars().all()

    async def count_by_customer(self, customer_id: UUID) -> int:
        """Count bookings for a customer."""
        query = select(func.count()).select_from(Booking).where(
            Booking.customer_id == customer_id
        )
        result = await self.session.execute(query)
        return result.scalar() or 0

    async def count_by_provider(self, provider_id: UUID) -> int:
        """Count bookings for a provider."""
        query = select(func.count()).select_from(Booking).where(
            Booking.provider_id == provider_id
        )
        result = await self.session.execute(query)
        return result.scalar() or 0

    async def get_upcoming_bookings(self, days: int = 7) -> List[Booking]:
        """Get upcoming bookings."""
        start = datetime.utcnow()
        end = start + timedelta(days=days)
        query = select(Booking).where(
            and_(
                Booking.scheduled_date >= start,
                Booking.scheduled_date <= end,
                Booking.status.in_([
                    BookingStatus.CONFIRMED,
                    BookingStatus.PROVIDER_ON_THE_WAY,
                    BookingStatus.PROVIDER_ARRIVED,
                ])
            )
        )
        query = query.order_by(Booking.scheduled_date.asc())
        result = await self.session.execute(query)
        return result.scalars().all()
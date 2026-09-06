"""
Payment repository for database operations.
"""

from typing import Optional, List, Tuple
from uuid import UUID
from datetime import datetime

from sqlalchemy import select, and_, or_, func, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.payment import Payment, PaymentStatus


class PaymentRepository:
    """Repository for Payment model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> Payment:
        """Create a new payment."""
        payment = Payment(**data)
        self.session.add(payment)
        await self.session.flush()
        await self.session.refresh(payment)
        return payment

    async def get(self, payment_id: UUID) -> Optional[Payment]:
        """Get payment by ID."""
        query = select(Payment).where(Payment.id == payment_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_details(self, payment_id: UUID) -> Optional[Payment]:
        """Get payment with related data."""
        query = (
            select(Payment)
            .where(Payment.id == payment_id)
            .options(
                selectinload(Payment.booking),
                selectinload(Payment.customer).selectinload(Payment.customer.user),
                selectinload(Payment.provider).selectinload(Payment.provider.user),
                selectinload(Payment.escrow_transactions),
                selectinload(Payment.transactions),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_booking(self, booking_id: UUID) -> Optional[Payment]:
        """Get payment by booking ID."""
        query = select(Payment).where(Payment.booking_id == booking_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_idempotency_key(self, idempotency_key: str) -> Optional[Payment]:
        """Get payment by idempotency key."""
        query = select(Payment).where(Payment.idempotency_key == idempotency_key)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_gateway_transaction_id(self, gateway_transaction_id: str) -> Optional[Payment]:
        """Get payment by gateway transaction ID."""
        query = select(Payment).where(
            Payment.gateway_transaction_id == gateway_transaction_id
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_customer(
        self,
        customer_id: UUID,
        status: Optional[PaymentStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Payment], int]:
        """Get payments by customer."""
        conditions = [Payment.customer_id == customer_id]
        if status:
            conditions.append(Payment.status == status)

        query = select(Payment).where(and_(*conditions))
        query = query.order_by(Payment.created_at.desc())

        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        query = query.offset(offset).limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_by_provider(
        self,
        provider_id: UUID,
        status: Optional[PaymentStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Payment], int]:
        """Get payments by provider."""
        conditions = [Payment.provider_id == provider_id]
        if status:
            conditions.append(Payment.status == status)

        query = select(Payment).where(and_(*conditions))
        query = query.order_by(Payment.created_at.desc())

        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        query = query.offset(offset).limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_held_payments(self) -> List[Payment]:
        """Get all held payments."""
        query = select(Payment).where(
            Payment.status == PaymentStatus.HELD
        ).order_by(Payment.held_at.asc())
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_release_pending_payments(self) -> List[Payment]:
        """Get payments pending release."""
        query = select(Payment).where(
            Payment.status == PaymentStatus.HELD
        ).order_by(Payment.held_at.asc())
        result = await self.session.execute(query)
        return result.scalars().all()

    async def update(self, payment_id: UUID, data: dict) -> Optional[Payment]:
        """Update payment."""
        payment = await self.get(payment_id)
        if not payment:
            return None
        for key, value in data.items():
            if value is not None and hasattr(payment, key):
                setattr(payment, key, value)
        await self.session.flush()
        await self.session.refresh(payment)
        return payment

    async def update_status(
        self,
        payment_id: UUID,
        status: PaymentStatus,
        **kwargs
    ) -> Optional[Payment]:
        """Update payment status."""
        data = {"status": status, **kwargs}
        return await self.update(payment_id, data)

    async def authorize(self, payment_id: UUID, gateway_transaction_id: str) -> Optional[Payment]:
        """Authorize a payment."""
        return await self.update_status(
            payment_id,
            PaymentStatus.AUTHORIZED,
            authorized_at=func.now(),
            gateway_transaction_id=gateway_transaction_id
        )

    async def hold(self, payment_id: UUID) -> Optional[Payment]:
        """Hold a payment in escrow."""
        return await self.update_status(
            payment_id,
            PaymentStatus.HELD,
            held_at=func.now()
        )

    async def release(self, payment_id: UUID) -> Optional[Payment]:
        """Release a payment."""
        return await self.update_status(
            payment_id,
            PaymentStatus.RELEASED,
            released_at=func.now()
        )

    async def refund(self, payment_id: UUID, reason: str) -> Optional[Payment]:
        """Refund a payment."""
        return await self.update_status(
            payment_id,
            PaymentStatus.REFUNDED,
            refunded_at=func.now(),
            refund_reason=reason
        )

    async def fail(self, payment_id: UUID, reason: str) -> Optional[Payment]:
        """Fail a payment."""
        return await self.update_status(
            payment_id,
            PaymentStatus.FAILED,
            failed_at=func.now(),
            failure_reason=reason
        )

    async def dispute(self, payment_id: UUID) -> Optional[Payment]:
        """Mark payment as disputed."""
        return await self.update_status(payment_id, PaymentStatus.DISPUTED)

    async def count_by_status(self, status: PaymentStatus) -> int:
        """Count payments by status."""
        query = select(func.count()).select_from(Payment).where(
            Payment.status == status
        )
        result = await self.session.execute(query)
        return result.scalar() or 0

    async def get_total_amount_by_status(self, status: PaymentStatus) -> float:
        """Get total amount by status."""
        query = select(func.sum(Payment.amount)).where(
            Payment.status == status
        )
        result = await self.session.execute(query)
        return float(result.scalar() or 0)
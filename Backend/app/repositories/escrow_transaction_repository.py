"""
Escrow transaction repository.
"""

from typing import Optional, List
from uuid import UUID

from sqlalchemy import select, and_, func, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.escrow_transaction import EscrowTransaction, EscrowStatus


class EscrowTransactionRepository:
    """Repository for EscrowTransaction model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> EscrowTransaction:
        """Create an escrow transaction."""
        escrow = EscrowTransaction(**data)
        self.session.add(escrow)
        await self.session.flush()
        await self.session.refresh(escrow)
        return escrow

    async def get(self, escrow_id: UUID) -> Optional[EscrowTransaction]:
        """Get escrow by ID."""
        query = select(EscrowTransaction).where(EscrowTransaction.id == escrow_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_payment(self, payment_id: UUID) -> Optional[EscrowTransaction]:
        """Get escrow by payment ID."""
        query = select(EscrowTransaction).where(
            EscrowTransaction.payment_id == payment_id
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_booking(self, booking_id: UUID) -> Optional[EscrowTransaction]:
        """Get escrow by booking ID."""
        query = select(EscrowTransaction).where(
            EscrowTransaction.booking_id == booking_id
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_held_escrows(self) -> List[EscrowTransaction]:
        """Get all held escrows."""
        query = select(EscrowTransaction).where(
            EscrowTransaction.status == EscrowStatus.HELD
        )
        result = await self.session.execute(query)
        return result.scalars().all()

    async def update(self, escrow_id: UUID, data: dict) -> Optional[EscrowTransaction]:
        """Update escrow."""
        escrow = await self.get(escrow_id)
        if not escrow:
            return None
        for key, value in data.items():
            if value is not None and hasattr(escrow, key):
                setattr(escrow, key, value)
        await self.session.flush()
        await self.session.refresh(escrow)
        return escrow

    async def update_status(
        self,
        escrow_id: UUID,
        status: EscrowStatus,
        **kwargs
    ) -> Optional[EscrowTransaction]:
        """Update escrow status."""
        data = {"status": status, **kwargs}
        return await self.update(escrow_id, data)

    async def hold(self, escrow_id: UUID, gateway_escrow_id: Optional[str] = None) -> Optional[EscrowTransaction]:
        """Hold funds in escrow."""
        return await self.update_status(
            escrow_id,
            EscrowStatus.HELD,
            held_at=func.now(),
            gateway_escrow_id=gateway_escrow_id
        )

    async def release(self, escrow_id: UUID, release_reference: Optional[str] = None) -> Optional[EscrowTransaction]:
        """Release funds from escrow."""
        return await self.update_status(
            escrow_id,
            EscrowStatus.RELEASED,
            released_at=func.now(),
            release_reference=release_reference
        )

    async def refund(self, escrow_id: UUID, refund_amount: Optional[float] = None,
                    refund_reference: Optional[str] = None) -> Optional[EscrowTransaction]:
        """Refund funds from escrow."""
        status = EscrowStatus.REFUNDED if refund_amount is None else EscrowStatus.PARTIALLY_REFUNDED
        data = {
            "status": status,
            "refunded_at": func.now(),
            "refund_reference": refund_reference
        }
        if refund_amount is not None:
            data["partial_refund_amount"] = refund_amount
        return await self.update(escrow_id, data)

    async def get_total_held_amount(self) -> float:
        """Get total amount held in escrow."""
        query = select(func.sum(EscrowTransaction.amount)).where(
            EscrowTransaction.status == EscrowStatus.HELD
        )
        result = await self.session.execute(query)
        return float(result.scalar() or 0)
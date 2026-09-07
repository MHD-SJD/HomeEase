import logging
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from fastapi import HTTPException, status
from app.models.escrow import EscrowTransaction, EscrowStatus
from app.models.booking import Booking, BookingStatus
from app.core.config import settings

logger = logging.getLogger("homeease.escrow")


async def hold_escrow_payment(
    db: AsyncSession,
    booking_id: str,
    customer_id: str,
    provider_id: str,
    amount: float,
) -> EscrowTransaction:
    """
    Holds booking funds in Escrow upon confirmation.
    Calculates 10% platform commission and 90% provider payout.
    """
    platform_fee = round(amount * (settings.PLATFORM_FEE_PERCENTAGE / 100.0), 2)
    provider_payout = round(amount - platform_fee, 2)

    escrow = EscrowTransaction(
        booking_id=booking_id,
        customer_id=customer_id,
        provider_id=provider_id,
        amount=amount,
        platform_fee=platform_fee,
        provider_payout=provider_payout,
        status=EscrowStatus.HELD,
    )
    db.add(escrow)

    # Update booking status to CONFIRMED
    booking_res = await db.execute(select(Booking).where(Booking.id == booking_id))
    booking = booking_res.scalar_one_or_none()
    if booking:
        booking.status = BookingStatus.CONFIRMED

    await db.commit()
    await db.refresh(escrow)

    logger.info(f"[ESCROW HELD] Booking {booking_id}: Amount LKR {amount} (Platform Fee: {platform_fee}, Payout: {provider_payout})")
    return escrow


async def release_escrow_payment(
    db: AsyncSession,
    booking_id: str,
    customer_id: str,
) -> EscrowTransaction:
    """
    Releases held escrow funds to provider wallet minus platform fee when customer approves completion.
    """
    stmt = select(EscrowTransaction).where(
        EscrowTransaction.booking_id == booking_id,
        EscrowTransaction.customer_id == customer_id,
    )
    res = await db.execute(stmt)
    escrow = res.scalar_one_or_none()

    if not escrow:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Escrow transaction not found")

    if escrow.status == EscrowStatus.RELEASED:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Escrow funds already released")

    if escrow.status == EscrowStatus.DISPUTED:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Cannot release escrow while under dispute")

    escrow.status = EscrowStatus.RELEASED

    # Update booking status to COMPLETED
    booking_res = await db.execute(select(Booking).where(Booking.id == booking_id))
    booking = booking_res.scalar_one_or_none()
    if booking:
        booking.status = BookingStatus.COMPLETED

    await db.commit()
    await db.refresh(escrow)

    logger.info(f"[ESCROW RELEASED] Booking {booking_id}: LKR {escrow.provider_payout} transferred to Provider {escrow.provider_id}")
    return escrow


async def dispute_escrow_payment(
    db: AsyncSession,
    booking_id: str,
    user_id: str,
    reason: str,
) -> EscrowTransaction:
    """
    Freezes escrow funds due to a customer or provider dispute.
    """
    stmt = select(EscrowTransaction).where(EscrowTransaction.booking_id == booking_id)
    res = await db.execute(stmt)
    escrow = res.scalar_one_or_none()

    if not escrow:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Escrow transaction not found")

    escrow.status = EscrowStatus.DISPUTED
    escrow.dispute_reason = reason

    await db.commit()
    await db.refresh(escrow)

    logger.warning(f"[ESCROW DISPUTED] Booking {booking_id} frozen by user {user_id}. Reason: {reason}")
    return escrow

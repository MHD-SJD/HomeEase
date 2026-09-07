from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import get_db
from app.api.v1.endpoints.auth import get_current_user
from app.models.user import User
from app.schemas.escrow import EscrowHoldCreate, EscrowDisputeCreate, EscrowTransactionOut
from app.services.escrow_service import hold_escrow_payment, release_escrow_payment, dispute_escrow_payment

router = APIRouter(prefix="/escrow", tags=["Escrow Payment Protection System"])


@router.post("/hold", response_model=EscrowTransactionOut)
async def create_escrow_hold(
    hold_in: EscrowHoldCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Innovation 4: Holds funds in Escrow Account when booking is confirmed.
    Deducts 10% platform fee and calculates 90% provider payout.
    """
    escrow = await hold_escrow_payment(
        db=db,
        booking_id=hold_in.booking_id,
        customer_id=current_user.id,
        provider_id=hold_in.provider_id,
        amount=hold_in.amount,
    )
    return escrow


@router.post("/{booking_id}/release", response_model=EscrowTransactionOut)
async def release_escrow_funds(
    booking_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Innovation 4: Customer approves job completion -> Escrow funds released to Provider wallet minus platform fee.
    """
    escrow = await release_escrow_payment(
        db=db,
        booking_id=booking_id,
        customer_id=current_user.id,
    )
    return escrow


@router.post("/{booking_id}/dispute", response_model=EscrowTransactionOut)
async def freeze_escrow_dispute(
    booking_id: str,
    dispute_in: EscrowDisputeCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Innovation 4: Freezes escrow transaction funds when a dispute is opened.
    """
    escrow = await dispute_escrow_payment(
        db=db,
        booking_id=booking_id,
        user_id=current_user.id,
        reason=dispute_in.dispute_reason,
    )
    return escrow

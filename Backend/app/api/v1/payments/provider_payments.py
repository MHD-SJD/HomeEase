"""
Provider payment endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import ProviderDep, SessionDep
from app.core.exceptions import bad_request
from app.schemas.payment import PaymentDetailResponse
from app.models.payment import PaymentStatus
from app.services.payment_service import PaymentService

router = APIRouter(prefix="/provider", tags=["Provider Payments"])


@router.get("/payments", response_model=List[PaymentDetailResponse])
async def get_my_provider_payments(
    status: Optional[str] = Query(None, description="Filter by status"),
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: ProviderDep = None,
    session: SessionDep = None
):
    """
    Get all payments for the current provider.
    """
    status_enum = None
    if status:
        try:
            status_enum = PaymentStatus(status.upper())
        except ValueError:
            raise bad_request(f"Invalid status: {status}")

    service = PaymentService(session)
    payments, total = await service.payment_repo.get_by_provider(
        current_user.id,
        status_enum,
        limit,
        offset
    )
    return payments


@router.get("/payments/{payment_id}", response_model=PaymentDetailResponse)
async def get_provider_payment(
    payment_id: UUID,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get a specific payment by ID.
    """
    service = PaymentService(session)
    result = await service.get_payment_status(payment_id, current_user.id, "SERVICE_PROVIDER")
    return result["payment"]
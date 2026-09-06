"""
Admin payment endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import AdminDep, SessionDep
from app.core.exceptions import bad_request
from app.schemas.payment import PaymentDetailResponse, PaymentReleaseRequest, PaymentRefundRequest
from app.models.payment import PaymentStatus
from app.services.payment_service import PaymentService
from app.core.logging import api_logger

router = APIRouter(prefix="/admin", tags=["Payments - Admin"])


@router.get("/payments", response_model=List[PaymentDetailResponse])
async def admin_get_payments(
    status: Optional[str] = Query(None, description="Filter by status"),
    customer_id: Optional[UUID] = None,
    provider_id: Optional[UUID] = None,
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    admin: AdminDep = None,
    session: SessionDep = None
):
    """
    Get all payments. (Admin only)
    """
    service = PaymentService(session)
    # This would need a more comprehensive query
    # For now, return all
    if customer_id:
        payments, total = await service.payment_repo.get_by_customer(customer_id, None, limit, offset)
    elif provider_id:
        payments, total = await service.payment_repo.get_by_provider(provider_id, None, limit, offset)
    else:
        # Get all payments - simplified for now
        payments = []
        total = 0

    return payments


@router.get("/payments/{payment_id}", response_model=PaymentDetailResponse)
async def admin_get_payment(
    payment_id: UUID,
    admin: AdminDep,
    session: SessionDep
):
    """
    Get a specific payment by ID. (Admin only)
    """
    service = PaymentService(session)
    result = await service.get_payment_status(payment_id, admin.id, "ADMIN")
    return result["payment"]


@router.post("/payments/{payment_id}/release", response_model=dict)
async def admin_release_payment(
    payment_id: UUID,
    data: PaymentReleaseRequest,
    admin: AdminDep,
    session: SessionDep
):
    """
    Force release a payment from escrow. (Admin only)
    """
    service = PaymentService(session)
    result = await service.admin_force_release(
        payment_id,
        admin.id,
        data.notes or "Admin forced release"
    )
    await session.commit()

    api_logger.warning(f"Admin forced payment release: {payment_id}")
    return result


@router.post("/payments/{payment_id}/refund", response_model=dict)
async def admin_refund_payment(
    payment_id: UUID,
    data: PaymentRefundRequest,
    admin: AdminDep,
    session: SessionDep
):
    """
    Force refund a payment. (Admin only)
    """
    service = PaymentService(session)
    result = await service.refund_payment(
        payment_id,
        data.amount,
        data.reason,
        data.notes
    )
    await session.commit()

    api_logger.warning(f"Admin forced payment refund: {payment_id}")
    return result


@router.get("/statistics")
async def get_payment_statistics(
    admin: AdminDep,
    session: SessionDep
):
    """
    Get payment statistics. (Admin only)
    """
    service = PaymentService(session)
    stats = await service.get_payment_statistics()
    return {
        "success": True,
        "data": stats
    }
"""
Customer payment endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.core.exceptions import bad_request
from app.schemas.payment import (
    PaymentInitiateRequest,
    PaymentInitiateResponse,
    PaymentDetailResponse,
    PaymentRefundRequest,
    PaymentDisputeRequest
)
from app.models.payment import PaymentStatus
from app.services.payment_service import PaymentService
from app.core.logging import api_logger

router = APIRouter(prefix="/customer", tags=["Customer Payments"])


@router.post("/payments/initiate", response_model=PaymentInitiateResponse)
async def initiate_payment(
    request: PaymentInitiateRequest,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Initiate a payment for a booking.

    Creates a payment record and payment intent with the gateway.
    """
    service = PaymentService(session)
    result = await service.initiate_payment(
        booking_id=request.booking_id,
        payment_method=request.payment_method,
        idempotency_key=request.idempotency_key
    )
    await session.commit()

    api_logger.info(f"Payment initiated by customer: {result['payment_id']}")
    return PaymentInitiateResponse(
        payment_id=result["payment_id"],
        booking_id=result["booking_id"],
        amount=result["amount"],
        status=result["status"],
        gateway_url=result.get("gateway_url"),
        client_secret=result.get("client_secret"),
        requires_action=result.get("requires_action", False),
        message=result["message"]
    )


@router.get("/payments", response_model=List[PaymentDetailResponse])
async def get_my_payments(
    status: Optional[str] = Query(None, description="Filter by status"),
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """
    Get all payments for the current customer.
    """
    status_enum = None
    if status:
        try:
            status_enum = PaymentStatus(status.upper())
        except ValueError:
            raise bad_request(f"Invalid status: {status}")

    service = PaymentService(session)
    payments, total = await service.payment_repo.get_by_customer(
        current_user.id,
        status_enum,
        limit,
        offset
    )
    return payments


@router.get("/payments/{payment_id}", response_model=PaymentDetailResponse)
async def get_customer_payment(
    payment_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get a specific payment by ID.
    """
    service = PaymentService(session)
    result = await service.get_payment_status(payment_id, current_user.id, "CUSTOMER")
    return result["payment"]


@router.post("/payments/{payment_id}/dispute", response_model=PaymentDetailResponse)
async def dispute_payment(
    payment_id: UUID,
    data: PaymentDisputeRequest,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Dispute a payment.

    Customers can dispute payments if there are issues with the service.
    """
    service = PaymentService(session)
    payment = await service.dispute_payment(
        payment_id,
        data.reason,
        data.description,
        data.evidence
    )
    await session.commit()

    api_logger.info(f"Payment disputed by customer: {payment_id}")
    return payment
"""
Customer quotation endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, status, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.core.exceptions import not_found, bad_request, forbidden
from app.schemas.quotation import (
    QuotationDetailResponse,
    QuotationAccept,
    QuotationReject,
    QuotationListResponse,
    QuotationResponse
)
from app.services.quotation_service import QuotationService
from app.core.logging import api_logger

router = APIRouter(tags=["Customer Quotations"])


@router.get("/requests/{request_id}/quotations")
async def get_request_quotations(
    request_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get all quotations for a specific service request.

    Customers can see all quotations for their requests.
    """
    service = QuotationService(session)
    result = await service.get_quotations_for_customer(
        current_user.id,
        request_id
    )
    return {
        "success": True,
        "data": result
    }


@router.get("/my-quotations")
async def get_my_request_quotations(
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get all quotations for all of the customer's requests.
    """
    service = QuotationService(session)
    result = await service.get_quotations_for_customer(
        current_user.id
    )
    return {
        "success": True,
        "data": result
    }


@router.get("/quotations/{quotation_id}", response_model=QuotationDetailResponse)
async def get_customer_quotation(
    quotation_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get a specific quotation by ID.

    Customers can only see quotations for their own requests.
    """
    service = QuotationService(session)
    quotation = await service.get_quotation_for_customer(
        quotation_id,
        current_user.id
    )
    return quotation


@router.post("/quotations/{quotation_id}/accept")
async def accept_quotation(
    quotation_id: UUID,
    data: QuotationAccept,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Accept a quotation.

    When a quotation is accepted:
    1. The quotation is marked as ACCEPTED
    2. All other quotations for the request are REJECTED
    3. The request status becomes ACCEPTED
    4. A booking is created (Phase 9)
    """
    service = QuotationService(session)
    quotation, booking_data = await service.accept_quotation(
        quotation_id,
        current_user.id,
        data.notes
    )
    await session.commit()

    api_logger.info(f"Quotation accepted: {quotation_id} by customer {current_user.id}")

    return {
        "success": True,
        "message": "Quotation accepted successfully",
        "data": {
            "quotation": quotation,
            "booking": booking_data,
            "next_steps": "Please proceed to complete the booking"
        }
    }


@router.post("/quotations/{quotation_id}/reject", response_model=QuotationResponse)
async def reject_quotation(
    quotation_id: UUID,
    data: Optional[QuotationReject] = None,
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """
    Reject a quotation.

    Customers can reject quotations on their requests.
    """
    service = QuotationService(session)
    reason = data.reason if data else None
    quotation = await service.reject_quotation(
        quotation_id,
        current_user.id,
        reason
    )
    await session.commit()

    api_logger.info(f"Quotation rejected: {quotation_id}")
    return quotation


@router.get("/comparison/{request_id}")
async def compare_quotations(
    request_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get a comparison of all quotations for a request.

    Shows prices, provider ratings, and other details side by side.
    """
    service = QuotationService(session)
    result = await service.get_quotation_comparison(request_id, current_user.id)
    return {
        "success": True,
        "data": result
    }
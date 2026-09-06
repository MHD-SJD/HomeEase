"""
Provider quotation endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, status, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import ProviderDep, SessionDep
from app.core.exceptions import not_found, bad_request, forbidden
from app.schemas.quotation import (
    QuotationCreate,
    QuotationUpdate,
    QuotationResponse,
    QuotationDetailResponse,
    QuotationWithdraw
)
from app.models.quotation import QuotationStatus
from app.services.quotation_service import QuotationService
from app.core.logging import api_logger

router = APIRouter(tags=["Provider Quotations"])


@router.post("/quotations", response_model=QuotationResponse, status_code=status.HTTP_201_CREATED)
async def create_quotation(
    data: QuotationCreate,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Create a new quotation for a service request.

    Only eligible providers can create quotations.
    Each provider can only have one active quotation per request.
    """
    service = QuotationService(session)
    quotation = await service.create_quotation(
        provider_id=current_user.provider.id,
        request_id=data.request_id,
        price=data.price,
        message=data.message,
        estimated_duration=data.estimated_duration,
        expires_in_hours=data.expires_in_hours
    )
    await session.commit()

    api_logger.info(f"Quotation created: {quotation.id}")
    return quotation


@router.get("/quotations", response_model=List[QuotationResponse])
async def get_my_quotations(
    status: Optional[str] = Query(None, description="Filter by status"),
    current_user: ProviderDep = None,
    session: SessionDep = None
):
    """
    Get all quotations for the current provider.

    Providers can only see their own quotations.
    """
    status_enum = None
    if status:
        try:
            status_enum = QuotationStatus(status.upper())
        except ValueError:
            raise bad_request(f"Invalid status: {status}")

    service = QuotationService(session)
    quotations = await service.get_quotations_for_provider(
        current_user.provider.id,
        status_enum
    )
    return quotations


@router.get("/quotations/{quotation_id}", response_model=QuotationDetailResponse)
async def get_provider_quotation(
    quotation_id: UUID,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get a specific quotation by ID.

    Providers can only see their own quotations.
    """
    service = QuotationService(session)
    quotation = await service.get_quotation_for_provider(
        quotation_id,
        current_user.provider.id
    )
    return quotation


@router.patch("/quotations/{quotation_id}", response_model=QuotationResponse)
async def update_quotation(
    quotation_id: UUID,
    data: QuotationUpdate,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Update a quotation.

    Only draft or submitted quotations can be updated.
    """
    service = QuotationService(session)
    update_data = data.model_dump(exclude_unset=True)
    quotation = await service.update_quotation(
        quotation_id,
        current_user.provider.id,
        update_data
    )
    await session.commit()

    api_logger.info(f"Quotation updated: {quotation_id}")
    return quotation


@router.post("/quotations/{quotation_id}/withdraw", response_model=QuotationResponse)
async def withdraw_quotation(
    quotation_id: UUID,
    data: Optional[QuotationWithdraw] = None,
    current_user: ProviderDep = None,
    session: SessionDep = None
):
    """
    Withdraw a quotation.

    Providers can withdraw their quotations if they are still in draft or submitted status.
    """
    service = QuotationService(session)
    reason = data.reason if data else None
    quotation = await service.withdraw_quotation(
        quotation_id,
        current_user.provider.id,
        reason
    )
    await session.commit()

    api_logger.info(f"Quotation withdrawn: {quotation_id}")
    return quotation


@router.get("/eligibility/{request_id}")
async def check_eligibility(
    request_id: UUID,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Check if the current provider is eligible to quote on a request.
    """
    service = QuotationService(session)
    result = await service.check_eligibility(
        current_user.provider.id,
        request_id
    )
    return {
        "success": True,
        "data": result
    }
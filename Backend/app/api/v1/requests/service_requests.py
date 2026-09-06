"""
Service request API endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, ProviderDep, SessionDep
from app.core.exceptions import not_found, bad_request
from app.schemas.service_request import (
    ServiceRequestCreate,
    ServiceRequestUpdate,
    ServiceRequestResponse,
    ServiceRequestDetailResponse,
    ServiceRequestPublish,
    ServiceRequestCancel,
    ServiceRequestFilter
)
from app.models.user import UserRole
from app.services.service_request_service import ServiceRequestService
from app.core.logging import api_logger

router = APIRouter(prefix="/requests")


# ----- Customer Endpoints -----

@router.post("/", response_model=ServiceRequestResponse, status_code=status.HTTP_201_CREATED)
async def create_request(
    data: ServiceRequestCreate,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Create a new service request.

    Creates a draft request that can be published later.
    """
    service = ServiceRequestService(session)
    request = await service.create_request(current_user.id, data.model_dump())
    await session.commit()
    api_logger.info(f"Service request created: {request.id}")
    return request


@router.get("/me", response_model=List[ServiceRequestResponse])
async def get_my_requests(
    status: Optional[str] = Query(None, description="Filter by status"),
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """
    Get all requests for the current customer.
    """
    from app.models.service_request import RequestStatus

    status_enum = None
    if status:
        try:
            status_enum = RequestStatus(status.upper())
        except ValueError:
            raise bad_request(f"Invalid status: {status}")

    service = ServiceRequestService(session)
    requests, total = await service.get_customer_requests(
        current_user.id,
        status_enum,
        limit,
        offset
    )

    return requests


@router.get("/available", response_model=List[ServiceRequestResponse])
async def get_available_requests(
    service_id: Optional[UUID] = None,
    category_id: Optional[UUID] = None,
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: ProviderDep = None,
    session: SessionDep = None
):
    """
    Get available requests for the current provider.
    """
    service = ServiceRequestService(session)
    requests, total = await service.get_available_requests(
        current_user.id,
        service_id,
        category_id,
        limit,
        offset
    )
    return requests


@router.get("/public", response_model=List[ServiceRequestResponse])
async def get_public_requests(
    service_id: Optional[UUID] = None,
    category_id: Optional[UUID] = None,
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    session: SessionDep = None
):
    """
    Get public requests (published/quoting).

    Available to anyone, used for provider discovery.
    """
    service = ServiceRequestService(session)
    requests, total = await service.get_public_requests(
        service_id,
        category_id,
        limit,
        offset
    )
    return requests


@router.get("/{request_id}", response_model=ServiceRequestDetailResponse)
async def get_request(
    request_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get a specific request by ID.

    Only the request owner can view details.
    """
    service = ServiceRequestService(session)
    request = await service.get_request(
        request_id,
        current_user.id,
        UserRole.CUSTOMER
    )
    return request


@router.patch("/{request_id}", response_model=ServiceRequestResponse)
async def update_request(
    request_id: UUID,
    data: ServiceRequestUpdate,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Update a service request.

    Only draft requests can be updated.
    """
    service = ServiceRequestService(session)
    update_data = data.model_dump(exclude_unset=True)
    request = await service.update_request(request_id, current_user.id, update_data)
    await session.commit()
    api_logger.info(f"Service request updated: {request_id}")
    return request


@router.post("/{request_id}/publish", response_model=ServiceRequestResponse)
async def publish_request(
    request_id: UUID,
    data: ServiceRequestPublish,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Publish a service request.

    Makes the request visible to providers for bidding.
    """
    service = ServiceRequestService(session)
    request = await service.publish_request(
        request_id,
        current_user.id,
        data.expires_in_hours
    )
    await session.commit()
    api_logger.info(f"Service request published: {request_id}")
    return request


@router.post("/{request_id}/cancel", response_model=ServiceRequestResponse)
async def cancel_request(
    request_id: UUID,
    data: ServiceRequestCancel,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Cancel a service request.

    Cancels the request and notifies all providers.
    """
    service = ServiceRequestService(session)
    request = await service.cancel_request(request_id, current_user.id, data.reason)
    await session.commit()
    api_logger.info(f"Service request cancelled: {request_id}")
    return request


@router.get("/{request_id}/eligibility/{provider_id}")
async def check_eligibility(
    request_id: UUID,
    provider_id: UUID,
    session: SessionDep
):
    """
    Check if a provider is eligible to bid on a request.
    """
    service = ServiceRequestService(session)
    is_eligible = await service.check_eligibility(request_id, provider_id)
    return {
        "success": True,
        "data": {
            "request_id": request_id,
            "provider_id": provider_id,
            "is_eligible": is_eligible
        }
    }
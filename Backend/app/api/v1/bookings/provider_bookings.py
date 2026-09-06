"""
Provider booking endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import ProviderDep, SessionDep
from app.core.exceptions import bad_request
from app.schemas.booking import (
    BookingDetailResponse,
    BookingActionRequest,
    BookingCancelRequest
)
from app.models.booking import BookingStatus
from app.services.booking_service import BookingService
from app.core.logging import api_logger

router = APIRouter(prefix="/provider", tags=["Provider Bookings"])


@router.get("/bookings", response_model=List[BookingDetailResponse])
async def get_my_provider_bookings(
    status: Optional[str] = Query(None, description="Filter by status"),
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: ProviderDep = None,
    session: SessionDep = None
):
    """
    Get all bookings for the current provider.
    """
    status_enum = None
    if status:
        try:
            status_enum = BookingStatus(status.upper())
        except ValueError:
            raise bad_request(f"Invalid status: {status}")

    service = BookingService(session)
    bookings, total = await service.get_provider_bookings(
        current_user.id,
        status_enum,
        limit,
        offset
    )
    return bookings


@router.get("/bookings/{booking_id}", response_model=BookingDetailResponse)
async def get_provider_booking(
    booking_id: UUID,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get a specific booking by ID.
    """
    service = BookingService(session)
    booking = await service.get_booking(booking_id, current_user.id, "SERVICE_PROVIDER")
    return booking


@router.post("/bookings/{booking_id}/accept", response_model=BookingDetailResponse)
async def accept_booking(
    booking_id: UUID,
    data: BookingActionRequest,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Accept a booking.

    Provider accepts the booking and confirms availability.
    """
    service = BookingService(session)
    booking = await service.accept_booking(
        booking_id,
        current_user.provider.id,
        data.notes
    )
    await session.commit()

    api_logger.info(f"Provider accepted booking: {booking_id}")
    return booking


@router.post("/bookings/{booking_id}/reject", response_model=BookingDetailResponse)
async def reject_booking(
    booking_id: UUID,
    data: BookingActionRequest,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Reject a booking.

    Provider rejects the booking request.
    """
    service = BookingService(session)
    booking = await service.reject_booking(
        booking_id,
        current_user.provider.id,
        data.notes or "Booking rejected"
    )
    await session.commit()

    api_logger.info(f"Provider rejected booking: {booking_id}")
    return booking


@router.post("/bookings/{booking_id}/start", response_model=BookingDetailResponse)
async def start_service(
    booking_id: UUID,
    data: BookingActionRequest,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Start the service.

    Provider marks that the service has started.
    """
    service = BookingService(session)
    booking = await service.start_service(
        booking_id,
        current_user.provider.id,
        data.notes
    )
    await session.commit()

    api_logger.info(f"Service started for booking: {booking_id}")
    return booking


@router.post("/bookings/{booking_id}/complete", response_model=BookingDetailResponse)
async def complete_service(
    booking_id: UUID,
    data: BookingActionRequest,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Complete the service.

    Provider marks that the service has been completed.
    Customer must then confirm completion.
    """
    service = BookingService(session)
    booking = await service.complete_service(
        booking_id,
        current_user.provider.id,
        data.notes
    )
    await session.commit()

    api_logger.info(f"Service completed for booking: {booking_id}")
    return booking


@router.post("/bookings/{booking_id}/cancel", response_model=BookingDetailResponse)
async def cancel_booking(
    booking_id: UUID,
    data: BookingCancelRequest,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Cancel a booking.

    Providers can cancel bookings if they are in a cancellable state.
    """
    service = BookingService(session)
    booking = await service.cancel_booking(
        booking_id,
        current_user.id,
        "SERVICE_PROVIDER",
        data.reason,
        data.notes
    )
    await session.commit()

    api_logger.info(f"Provider cancelled booking: {booking_id}")
    return booking


@router.get("/bookings/{booking_id}/history")
async def get_booking_history(
    booking_id: UUID,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get status history for a booking.
    """
    service = BookingService(session)
    history = await service.get_booking_status_history(
        booking_id,
        current_user.id,
        "SERVICE_PROVIDER"
    )
    return {
        "success": True,
        "data": history
    }


@router.get("/bookings/{booking_id}/transitions")
async def get_allowed_transitions(
    booking_id: UUID,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get allowed status transitions for a booking.
    """
    service = BookingService(session)
    transitions = await service.get_allowed_status_transitions(booking_id)
    return {
        "success": True,
        "data": {
            "booking_id": booking_id,
            "allowed_transitions": transitions
        }
    }
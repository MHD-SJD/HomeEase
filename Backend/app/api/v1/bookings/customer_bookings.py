"""
Customer booking endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.core.exceptions import bad_request
from app.schemas.booking import BookingDetailResponse, BookingCancelRequest
from app.models.booking import BookingStatus
from app.services.booking_service import BookingService
from app.core.logging import api_logger

router = APIRouter(prefix="/customer", tags=["Customer Bookings"])


@router.get("/bookings", response_model=List[BookingDetailResponse])
async def get_my_bookings(
    status: Optional[str] = Query(None, description="Filter by status"),
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """
    Get all bookings for the current customer.
    """
    status_enum = None
    if status:
        try:
            status_enum = BookingStatus(status.upper())
        except ValueError:
            raise bad_request(f"Invalid status: {status}")

    service = BookingService(session)
    bookings, total = await service.get_customer_bookings(
        current_user.id,
        status_enum,
        limit,
        offset
    )
    return bookings


@router.get("/bookings/{booking_id}", response_model=BookingDetailResponse)
async def get_customer_booking(
    booking_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get a specific booking by ID.
    """
    service = BookingService(session)
    booking = await service.get_booking(booking_id, current_user.id, "CUSTOMER")
    return booking


@router.post("/bookings/{booking_id}/confirm", response_model=BookingDetailResponse)
async def confirm_completion(
    booking_id: UUID,
    notes: Optional[str] = None,
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """
    Confirm service completion.

    This confirms that the service has been completed successfully.
    After this, the payment will be released and warranty will be generated.
    """
    service = BookingService(session)
    booking = await service.confirm_completion(booking_id, current_user.id, notes)
    await session.commit()

    api_logger.info(f"Customer confirmed completion: {booking_id}")
    return booking


@router.post("/bookings/{booking_id}/cancel", response_model=BookingDetailResponse)
async def cancel_booking(
    booking_id: UUID,
    data: BookingCancelRequest,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Cancel a booking.

    Customers can cancel bookings if they are in a cancellable state.
    """
    service = BookingService(session)
    booking = await service.cancel_booking(
        booking_id,
        current_user.id,
        "CUSTOMER",
        data.reason,
        data.notes
    )
    await session.commit()

    api_logger.info(f"Customer cancelled booking: {booking_id}")
    return booking


@router.get("/bookings/{booking_id}/history")
async def get_booking_history(
    booking_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get status history for a booking.
    """
    service = BookingService(session)
    history = await service.get_booking_status_history(booking_id, current_user.id, "CUSTOMER")
    return {
        "success": True,
        "data": history
    }


@router.get("/bookings/{booking_id}/transitions")
async def get_allowed_transitions(
    booking_id: UUID,
    current_user: CustomerDep,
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
"""
Booking status management endpoints.
"""

from typing import Optional
from uuid import UUID
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import AdminDep, SessionDep
from app.schemas.booking import BookingStatusUpdateRequest, BookingDetailResponse
from app.models.user import UserRole
from app.services.booking_service import BookingService
from app.core.logging import api_logger

router = APIRouter(prefix="/admin", tags=["Booking Status - Admin"])


@router.patch("/bookings/{booking_id}/status", response_model=BookingDetailResponse)
async def admin_update_booking_status(
    booking_id: UUID,
    data: BookingStatusUpdateRequest,
    admin: AdminDep,
    session: SessionDep
):
    """
    Update booking status (Admin only).

    Admins can force status changes even if normally not allowed.
    """
    service = BookingService(session)
    booking = await service.update_booking_status(
        booking_id,
        admin.id,
        UserRole.ADMIN,
        data.status,
        data.notes
    )
    await session.commit()

    api_logger.info(f"Admin updated booking status: {booking_id} -> {data.status.value}")
    return booking


@router.get("/bookings/overdue")
async def get_overdue_bookings(
    hours: int = 24,
    admin: AdminDep = None,
    session: SessionDep = None
):
    """
    Get bookings pending acceptance for too long. (Admin only)
    """
    service = BookingService(session)
    bookings = await service.booking_repo.get_overdue_pending_acceptance(hours)
    return {
        "success": True,
        "data": bookings
    }
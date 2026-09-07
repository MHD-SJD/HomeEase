import random
from typing import List, Optional
from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException, status, BackgroundTasks
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.database import get_db
from app.api.v1.endpoints.auth import get_current_user
from app.models.user import User
from app.models.booking import Booking, BookingStatus
from app.schemas.booking import BookingCreate, BookingStatusUpdate, BookingOut
from app.services.reassignment_service import auto_reassign_canceled_booking

router = APIRouter(prefix="/bookings", tags=["Bookings System"])


@router.post("/create", response_model=BookingOut)
async def create_booking(
    booking_in: BookingCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Creates a new service booking request.
    """
    booking_id = f"BK-{random.randint(1000, 9999)}"
    display_dt = f"{booking_in.booking_date.strftime('%b %d')} • {booking_in.selected_time}"

    booking = Booking(
        id=booking_id,
        customer_id=current_user.id,
        caregiver_name=booking_in.caregiver_name,
        service_title=booking_in.service_title,
        category=booking_in.category,
        booking_date=booking_in.booking_date,
        selected_time=booking_in.selected_time,
        display_date_time=display_dt,
        location=booking_in.location,
        price=booking_in.price or 3500.0,
        latitude=booking_in.latitude or current_user.latitude,
        longitude=booking_in.longitude or current_user.longitude,
        status=BookingStatus.REQUESTED,
    )
    db.add(booking)
    await db.commit()
    await db.refresh(booking)
    return booking


@router.get("/list", response_model=List[BookingOut])
async def list_user_bookings(
    status_filter: Optional[BookingStatus] = None,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Retrieves all active or historical bookings for the current user.
    """
    stmt = select(Booking).where(Booking.customer_id == current_user.id)
    if status_filter:
        stmt = stmt.where(Booking.status == status_filter)
    stmt = stmt.order_by(Booking.created_at.desc())

    res = await db.execute(stmt)
    return res.scalars().all()


@router.put("/{booking_id}/status", response_model=BookingOut)
async def update_booking_status(
    booking_id: str,
    status_in: BookingStatusUpdate,
    background_tasks: BackgroundTasks,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Updates booking status. If cancelled by provider, triggers async Smart Auto-Reassignment engine.
    """
    res = await db.execute(select(Booking).where(Booking.id == booking_id))
    booking = res.scalar_one_or_none()

    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found")

    old_status = booking.status
    booking.status = status_in.status
    await db.commit()
    await db.refresh(booking)

    # Innovation 5: If booking cancelled, invoke background smart auto-reassignment
    if status_in.status == BookingStatus.CANCELLED and old_status in [BookingStatus.REQUESTED, BookingStatus.CONFIRMED]:
        background_tasks.add_task(auto_reassign_canceled_booking, db, booking_id)

    return booking


@router.post("/{booking_id}/check-in")
async def provider_check_in(
    booking_id: str,
    latitude: float,
    longitude: float,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Provider Check-In verification with timestamp & GPS snapshot.
    """
    res = await db.execute(select(Booking).where(Booking.id == booking_id))
    booking = res.scalar_one_or_none()

    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found")

    booking.check_in_time = datetime.utcnow()
    booking.status = BookingStatus.IN_PROGRESS
    booking.latitude = latitude
    booking.longitude = longitude

    await db.commit()
    return {"message": "Check-in successful", "check_in_time": booking.check_in_time, "booking_id": booking_id}


@router.post("/{booking_id}/check-out")
async def provider_check_out(
    booking_id: str,
    latitude: float,
    longitude: float,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Provider Check-Out verification with timestamp & GPS snapshot.
    """
    res = await db.execute(select(Booking).where(Booking.id == booking_id))
    booking = res.scalar_one_or_none()

    if not booking:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found")

    booking.check_out_time = datetime.utcnow()
    booking.latitude = latitude
    booking.longitude = longitude

    await db.commit()
    return {"message": "Check-out recorded", "check_out_time": booking.check_out_time, "booking_id": booking_id}

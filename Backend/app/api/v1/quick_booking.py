"""
Quick booking API endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.schemas.quick_booking import (
    QuickBookingRequest,
    QuickBookingResponse,
    QuickBookingConfirmRequest,
    QuickBookingConfirmResponse,
    ProviderMatchResponse
)
from app.services.quick_booking_service import QuickBookingService
from app.services.location_service import LocationService
from app.core.logging import api_logger
from app.core.exceptions import ValidationError

router = APIRouter(prefix="/quick-booking", tags=["Quick Booking"])


@router.post("/recommend", response_model=QuickBookingResponse)
async def get_recommended_providers(
    request: QuickBookingRequest,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get recommended providers for quick booking.

    This endpoint finds and ranks providers based on:
    - Service relevance
    - Distance from customer
    - Availability at requested time
    - Rating and experience
    - Price competitiveness
    """
    service = QuickBookingService(session)

    # Get recommendations
    providers = await service.find_recommended_providers(
        service_id=request.service_id,
        customer_lat=request.latitude,
        customer_lng=request.longitude,
        scheduled_date=request.scheduled_date,
        scheduled_time=request.scheduled_time,
        max_price=request.max_price,
        preferred_provider_id=request.preferred_provider_id,
        radius=request.radius,
        limit=5
    )

    # Get service name
    from app.repositories.service_repository import ServiceRepository
    service_repo = ServiceRepository(session)
    service_obj = await service_repo.get(request.service_id)

    # Calculate price range
    prices = [p.get("price_estimate") for p in providers if p.get("price_estimate") is not None]
    price_min = min(prices) if prices else None
    price_max = max(prices) if prices else None

    # Determine availability message
    if providers:
        availability_msg = f"Found {len(providers)} providers available"
        if providers[0].get("distance_km"):
            availability_msg += f", nearest is {providers[0]['distance_km']:.1f}km away"
    else:
        availability_msg = "No providers available at this time. Try expanding your search."

    return QuickBookingResponse(
        request_id=UUID(int=1),  # Placeholder
        service_id=request.service_id,
        service_name=service_obj.name if service_obj else "Unknown Service",
        suggested_providers=[
            ProviderMatchResponse(
                provider_id=p["provider_id"],
                display_name=p["display_name"],
                company_name=p.get("company_name"),
                profile_image=p.get("profile_image"),
                rating_avg=p["rating_avg"],
                jobs_completed=p["jobs_completed"],
                hourly_rate=p.get("hourly_rate"),
                distance_km=p.get("distance_km"),
                match_score=p["match_score"],
                match_reasons=p["match_reasons"],
                price_estimate=p.get("price_estimate"),
                estimated_arrival_minutes=p.get("estimated_arrival_minutes")
            )
            for p in providers
        ],
        estimated_price_min=price_min,
        estimated_price_max=price_max,
        availability_message=availability_msg
    )


@router.post("/confirm", response_model=QuickBookingConfirmResponse, status_code=status.HTTP_201_CREATED)
async def confirm_quick_booking(
    request: QuickBookingConfirmRequest,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Confirm a quick booking with a selected provider.

    This creates a booking with the chosen provider.
    """
    service = QuickBookingService(session)

    # Get the original request details (in production, fetch from database)
    # For now, we'll use placeholder data - in Phase 9 this will use stored request data

    booking = await service.create_quick_booking(
        customer_id=current_user.id,
        service_id=UUID(int=1),  # Placeholder - should come from stored request
        provider_id=request.provider_id,
        scheduled_date="2024-01-15",  # Placeholder
        scheduled_time="10:00",  # Placeholder
        customer_notes=request.customer_notes
    )

    await session.commit()

    api_logger.info(f"Quick booking confirmed: {booking['booking_id']}")
    return QuickBookingConfirmResponse(
        booking_id=booking["booking_id"],
        provider_id=booking["provider_id"],
        provider_name=booking["provider_name"],
        service_name=booking["service_name"],
        scheduled_date=booking["scheduled_date"],
        scheduled_time=booking["scheduled_time"],
        agreed_price=booking["agreed_price"],
        status=booking["status"],
        estimated_arrival_minutes=booking.get("estimated_arrival_minutes")
    )


@router.get("/price-estimate")
async def get_price_estimate(
    service_id: UUID,
    provider_id: UUID,
    session: SessionDep
):
    """
    Get price estimate for a service from a provider.
    """
    service = QuickBookingService(session)
    result = await service.get_price_estimate(service_id, provider_id)
    return {
        "success": True,
        "data": result
    }


@router.post("/validate-availability")
async def validate_availability(
    provider_id: UUID,
    date: str,
    time: str,
    session: SessionDep
):
    """
    Validate provider availability for a specific date and time.
    """
    from app.models.provider_availability import ProviderAvailability
    from app.models.service_provider import ServiceProvider
    from datetime import datetime
    from sqlalchemy import select, and_

    # Check provider exists and is eligible
    provider_result = await session.execute(
        select(ServiceProvider).where(ServiceProvider.id == provider_id)
    )
    provider = provider_result.scalar_one_or_none()

    if not provider:
        return {
            "success": False,
            "message": "Provider not found",
            "is_available": False
        }

    if not provider.is_eligible:
        return {
            "success": False,
            "message": "Provider is not available",
            "is_available": False
        }

    try:
        time_obj = datetime.strptime(time, "%H:%M").time()
        date_obj = datetime.strptime(date, "%Y-%m-%d")
        day = date_obj.weekday()
    except ValueError:
        return {
            "success": False,
            "message": "Invalid date or time format",
            "is_available": False
        }

    # Check availability
    availability_result = await session.execute(
        select(ProviderAvailability).where(
            and_(
                ProviderAvailability.provider_id == provider_id,
                ProviderAvailability.day_of_week == day,
                ProviderAvailability.is_available == True,
                ProviderAvailability.start_time <= time_obj,
                ProviderAvailability.end_time > time_obj
            )
        )
    )
    availability = availability_result.scalar_one_or_none()

    return {
        "success": True,
        "data": {
            "provider_id": provider_id,
            "date": date,
            "time": time,
            "is_available": availability is not None,
            "message": "Available" if availability else "Not available at this time"
        }
    }

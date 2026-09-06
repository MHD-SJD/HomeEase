"""
Location API endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, ProviderDep, SessionDep
from app.schemas.location import (
    Coordinates,
    GeocodeRequest,
    GeocodeResponse,
    NearbySearchRequest,
    NearbyProviderResponse,
    LocationUpdateRequest,
    SavedLocationRequest
)
from app.services.location_service import LocationService
from app.services.quick_booking_service import QuickBookingService
from app.core.logging import api_logger

router = APIRouter(prefix="/location", tags=["Location"])


# ----- Customer Location -----

@router.post("/customer/update", status_code=status.HTTP_200_OK)
async def update_customer_location(
    location_data: LocationUpdateRequest,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Update customer's current location.
    """
    from app.models.customer import Customer
    from sqlalchemy import update

    await session.execute(
        update(Customer)
        .where(Customer.user_id == current_user.id)
        .values(
            last_latitude=location_data.latitude,
            last_longitude=location_data.longitude,
            last_location_updated=func.now()
        )
    )
    await session.commit()

    api_logger.info(f"Customer location updated: {current_user.id}")
    return {
        "success": True,
        "message": "Location updated successfully",
        "data": {
            "latitude": location_data.latitude,
            "longitude": location_data.longitude
        }
    }


@router.get("/customer/me", response_model=Optional[dict])
async def get_customer_location(
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get customer's current location.
    """
    from app.models.customer import Customer
    result = await session.execute(
        select(Customer).where(Customer.user_id == current_user.id)
    )
    customer = result.scalar_one_or_none()

    if not customer or not customer.last_latitude:
        return None

    return {
        "latitude": float(customer.last_latitude),
        "longitude": float(customer.last_longitude),
        "last_updated": customer.last_location_updated.isoformat() if customer.last_location_updated else None
    }


@router.post("/customer/home", status_code=status.HTTP_200_OK)
async def save_home_location(
    location_data: SavedLocationRequest,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Save customer's home location.
    """
    service = LocationService(session)
    result = await service.save_home_location(current_user.id, location_data.latitude, location_data.longitude)
    await session.commit()

    return {
        "success": True,
        "message": "Home location saved",
        "data": result
    }


# ----- Provider Location -----

@router.post("/provider/update", status_code=status.HTTP_200_OK)
async def update_provider_location(
    location_data: LocationUpdateRequest,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Update provider's current location.
    """
    from app.models.provider_location import ProviderLocation
    from app.models.service_provider import ServiceProvider

    # Get provider
    provider_result = await session.execute(
        select(ServiceProvider).where(ServiceProvider.user_id == current_user.id)
    )
    provider = provider_result.scalar_one_or_none()

    if not provider:
        return {"success": False, "message": "Provider profile not found"}

    # Update or create location
    location_result = await session.execute(
        select(ProviderLocation).where(ProviderLocation.provider_id == provider.id)
    )
    location = location_result.scalar_one_or_none()

    if location:
        location.latitude = location_data.latitude
        location.longitude = location_data.longitude
        location.accuracy = location_data.accuracy
        location.last_updated = func.now()
    else:
        location = ProviderLocation(
            provider_id=provider.id,
            latitude=location_data.latitude,
            longitude=location_data.longitude,
            accuracy=location_data.accuracy
        )
        session.add(location)

    await session.commit()

    api_logger.info(f"Provider location updated: {provider.id}")
    return {
        "success": True,
        "message": "Location updated successfully",
        "data": {
            "latitude": location_data.latitude,
            "longitude": location_data.longitude,
            "accuracy": location_data.accuracy
        }
    }


@router.get("/provider/{provider_id}/location", response_model=Optional[dict])
async def get_provider_location(
    provider_id: UUID,
    session: SessionDep
):
    """
    Get provider's current location (public).
    """
    service = LocationService(session)
    location = await service.get_provider_location(provider_id)
    return location


# ----- Nearby Search -----

@router.post("/nearby/providers", response_model=List[NearbyProviderResponse])
async def find_nearby_providers(
    request: NearbySearchRequest,
    session: SessionDep
):
    """
    Find providers near a location.
    """
    service = LocationService(session)
    providers, meta = await service.find_nearby_providers(
        latitude=request.latitude,
        longitude=request.longitude,
        radius_km=request.radius,
        service_id=request.service_id,
        limit=request.limit
    )

    results = []
    for provider in providers:
        provider_id = provider.id
        distance = meta.get("distances", {}).get(str(provider_id))

        results.append(NearbyProviderResponse(
            provider_id=provider.id,
            display_name=provider.display_name,
            company_name=provider.company_name,
            profile_image=provider.profile_image,
            rating_avg=float(provider.rating_avg) if provider.rating_avg else 0,
            jobs_completed=provider.jobs_completed,
            hourly_rate=float(provider.hourly_rate) if provider.hourly_rate else None,
            distance_km=round(distance, 1) if distance else None,
            is_available=provider.is_available,
            is_verified=provider.is_verified
        ))

    return results


# ----- Geocoding -----

@router.post("/geocode", response_model=GeocodeResponse)
async def geocode_address(
    request: GeocodeRequest,
    session: SessionDep
):
    """
    Geocode an address to coordinates.
    """
    service = LocationService(session)
    result = await service.geocode_address(request.address, request.city)
    return GeocodeResponse(
        latitude=result["latitude"],
        longitude=result["longitude"],
        formatted_address=result["formatted_address"],
        place_id=result.get("place_id"),
        accuracy=result.get("accuracy", "APPROXIMATE")
    )


@router.get("/reverse-geocode", response_model=dict)
async def reverse_geocode(
    latitude: float = Query(..., ge=-90, le=90),
    longitude: float = Query(..., ge=-180, le=180),
    session: SessionDep = None
):
    """
    Reverse geocode coordinates to an address.
    """
    service = LocationService(session)
    result = await service.reverse_geocode(latitude, longitude)
    return result


# ----- Distance Calculation -----

@router.post("/distance", response_model=dict)
async def calculate_distance(
    origin: Coordinates,
    destination: Coordinates,
    session: SessionDep = None
):
    """
    Calculate distance between two points.
    """
    distance = LocationService.calculate_distance(
        origin.latitude,
        origin.longitude,
        destination.latitude,
        destination.longitude
    )

    return {
        "origin": origin.model_dump(),
        "destination": destination.model_dump(),
        "distance_km": round(distance, 2),
        "distance_miles": round(distance * 0.621371, 2),
        "formatted_distance": LocationService.format_distance(distance)
    }
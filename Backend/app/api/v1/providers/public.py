"""
Public provider endpoints (for customers).
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import SessionDep
from app.schemas.provider import ProviderSearchFilter, ProviderSearchResponse, ProviderDetailResponse
from app.services.provider_service import ProviderService
from app.core.exceptions import not_found

router = APIRouter(prefix="/public")


@router.get("/search", response_model=List[ProviderSearchResponse])
async def search_providers(
    service_id: Optional[UUID] = None,
    category_id: Optional[UUID] = None,
    latitude: Optional[float] = Query(None, ge=-90, le=90),
    longitude: Optional[float] = Query(None, ge=-180, le=180),
    radius: Optional[int] = Query(10, ge=1, le=100),
    rating_min: Optional[float] = Query(None, ge=0, le=5),
    experience_min: Optional[int] = Query(None, ge=0),
    price_min: Optional[float] = Query(None, ge=0),
    price_max: Optional[float] = Query(None, ge=0),
    query: Optional[str] = None,
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    session: SessionDep = None
):
    """
    Search for providers.

    Returns eligible providers matching the search criteria.
    """
    service = ProviderService(session)

    providers, total = await service.search_public_providers(
        service_id=service_id,
        category_id=category_id,
        latitude=latitude,
        longitude=longitude,
        radius=radius,
        rating_min=rating_min,
        experience_min=experience_min,
        price_min=price_min,
        price_max=price_max,
        query=query,
        limit=limit,
        offset=offset
    )

    # Convert to response format
    results = []
    for provider in providers:
        # Calculate distance if coordinates provided
        distance = None
        if latitude and longitude and provider.locations:
            loc = provider.locations[0] if provider.locations else None
            if loc:
                # Simple distance calculation
                from math import radians, sin, cos, sqrt, atan2
                R = 6371  # Earth's radius in km
                lat1, lon1 = radians(latitude), radians(longitude)
                lat2, lon2 = radians(float(loc.latitude)), radians(float(loc.longitude))
                dlat = lat2 - lat1
                dlon = lon2 - lon1
                a = sin(dlat/2)**2 + cos(lat1) * cos(lat2) * sin(dlon/2)**2
                c = 2 * atan2(sqrt(a), sqrt(1-a))
                distance = R * c

        results.append(ProviderSearchResponse(
            id=provider.id,
            display_name=provider.display_name,
            company_name=provider.company_name,
            profile_image=provider.profile_image,
            rating_avg=float(provider.rating_avg) if provider.rating_avg else 0,
            jobs_completed=provider.jobs_completed,
            hourly_rate=float(provider.hourly_rate) if provider.hourly_rate else None,
            distance_km=round(distance, 1) if distance else None,
            is_available=provider.is_available,
            is_verified=provider.is_verified,
        ))

    # Add pagination headers (handled by FastAPI)
    return results


@router.get("/{provider_id}", response_model=ProviderDetailResponse)
async def get_provider_details(
    provider_id: UUID,
    session: SessionDep = None
):
    """
    Get detailed provider information.

    Returns the provider's full public profile.
    """
    service = ProviderService(session)
    provider = await service.get_public_provider_profile(provider_id)

    return ProviderDetailResponse(
        id=provider.id,
        user_id=provider.user_id,
        company_name=provider.company_name,
        description=provider.description,
        profile_image=provider.profile_image,
        experience_years=provider.experience_years,
        rating_avg=float(provider.rating_avg) if provider.rating_avg else 0,
        rating_count=provider.rating_count,
        jobs_completed=provider.jobs_completed,
        verification_status=provider.verification_status,
        is_available=provider.is_available,
        hourly_rate=float(provider.hourly_rate) if provider.hourly_rate else None,
        service_area_radius=provider.service_area_radius,
        response_time_avg=provider.response_time_avg,
        created_at=provider.created_at,
        updated_at=provider.updated_at,
        email=provider.email,
        phone=provider.phone,
        full_name=provider.user.full_name if provider.user else "",
        is_verified=provider.is_verified,
        is_eligible=provider.is_eligible,
        services=[
            {
                "id": ps.id,
                "service_id": ps.service_id,
                "price": float(ps.price) if ps.price else None,
                "estimated_duration": ps.estimated_duration,
                "is_active": ps.is_active,
                "service_name": ps.service.name if ps.service else None,
                "service_category": ps.service.category.name if ps.service and ps.service.category else None
            }
            for ps in provider.provider_services
            if ps.is_active
        ],
        availability=[
            {
                "id": a.id,
                "day_of_week": a.day_of_week,
                "start_time": a.start_time.strftime("%H:%M"),
                "end_time": a.end_time.strftime("%H:%M"),
                "is_available": a.is_available,
                "day_name": ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"][a.day_of_week]
            }
            for a in provider.availability
            if a.is_available
        ]
    )


@router.get("/{provider_id}/availability", response_model=List[dict])
async def get_provider_availability(
    provider_id: UUID,
    session: SessionDep = None
):
    """
    Get provider's availability schedule.
    """
    service = ProviderService(session)
    availability = await service.get_public_availability(provider_id)

    return [
        {
            "id": a.id,
            "day": a.day_of_week,
            "day_name": ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"][a.day_of_week],
            "start_time": a.start_time.strftime("%H:%M"),
            "end_time": a.end_time.strftime("%H:%M"),
            "is_available": a.is_available
        }
        for a in availability
    ]
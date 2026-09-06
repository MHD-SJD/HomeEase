"""
Provider availability management endpoints.
"""

from typing import List
from uuid import UUID
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import ProviderDep, SessionDep
from app.schemas.provider_availability import (
    ProviderAvailabilityCreate,
    ProviderAvailabilityUpdate,
    ProviderAvailabilityResponse
)
from app.services.provider_service import ProviderService
from app.core.logging import api_logger

router = APIRouter(prefix="/availability")


@router.get("/", response_model=List[ProviderAvailabilityResponse])
async def get_availability(
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get all availability slots for the current provider.
    """
    service = ProviderService(session)
    availability = await service.get_availability(current_user.id)

    # Add day names
    day_names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    for a in availability:
        a.day_name = day_names[a.day_of_week]

    return availability


@router.post("/", response_model=ProviderAvailabilityResponse, status_code=status.HTTP_201_CREATED)
async def add_availability(
    data: ProviderAvailabilityCreate,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Add an availability slot for the current provider.
    """
    service = ProviderService(session)
    availability = await service.add_availability(
        current_user.id,
        data.model_dump()
    )
    await session.commit()
    api_logger.info(f"Availability added for provider: {availability.id}")
    return availability


@router.post("/bulk", response_model=List[ProviderAvailabilityResponse])
async def bulk_update_availability(
    availabilities: List[ProviderAvailabilityCreate],
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Bulk update availability slots (replaces all existing).
    """
    service = ProviderService(session)
    data_list = [a.model_dump() for a in availabilities]
    created = await service.bulk_update_availability(current_user.id, data_list)
    await session.commit()
    api_logger.info(f"Bulk availability updated for provider: {current_user.id}")
    return created


@router.patch("/{availability_id}", response_model=ProviderAvailabilityResponse)
async def update_availability(
    availability_id: UUID,
    update_data: ProviderAvailabilityUpdate,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Update an availability slot.
    """
    service = ProviderService(session)
    data = update_data.model_dump(exclude_unset=True)
    availability = await service.update_availability(
        current_user.id,
        availability_id,
        data
    )
    await session.commit()
    api_logger.info(f"Availability updated: {availability_id}")
    return availability


@router.delete("/{availability_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_availability(
    availability_id: UUID,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Remove an availability slot.
    """
    service = ProviderService(session)
    await service.remove_availability(current_user.id, availability_id)
    await session.commit()
    api_logger.info(f"Availability removed: {availability_id}")
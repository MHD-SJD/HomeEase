"""
Customer property endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.schemas.property import PropertyCreate, PropertyUpdate, PropertyResponse, PropertyDetailResponse
from app.services.property_service import PropertyService

router = APIRouter(prefix="/properties", tags=["Customer Properties"])


@router.get("/", response_model=List[PropertyResponse])
async def get_my_properties(
    active_only: bool = Query(True),
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """Get all properties for the current customer."""
    service = PropertyService(session)
    properties, total = await service.get_customer_properties(
        current_user.id,
        active_only,
        limit,
        offset
    )
    return properties


@router.post("/", response_model=PropertyResponse, status_code=status.HTTP_201_CREATED)
async def create_property(
    data: PropertyCreate,
    current_user: CustomerDep,
    session: SessionDep
):
    """Create a new property."""
    service = PropertyService(session)
    property = await service.create_property(current_user.id, data.model_dump())
    await session.commit()
    return property


@router.get("/{property_id}", response_model=PropertyDetailResponse)
async def get_property(
    property_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """Get a specific property by ID."""
    service = PropertyService(session)
    property = await service.get_property(property_id, current_user.id)
    return property


@router.patch("/{property_id}", response_model=PropertyResponse)
async def update_property(
    property_id: UUID,
    data: PropertyUpdate,
    current_user: CustomerDep,
    session: SessionDep
):
    """Update a property."""
    service = PropertyService(session)
    property = await service.update_property(
        property_id,
        current_user.id,
        data.model_dump(exclude_unset=True)
    )
    await session.commit()
    return property


@router.delete("/{property_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_property(
    property_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """Delete a property (soft delete)."""
    service = PropertyService(session)
    await service.delete_property(property_id, current_user.id)
    await session.commit()


@router.post("/{property_id}/default", response_model=PropertyResponse)
async def set_default_property(
    property_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """Set a property as default."""
    service = PropertyService(session)
    property = await service.set_default_property(property_id, current_user.id)
    await session.commit()
    return property
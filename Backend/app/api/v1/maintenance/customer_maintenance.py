"""
Customer maintenance endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.schemas.maintenance_record import (
    MaintenanceRecordResponse,
    MaintenanceRecordUpdate,
    MaintenanceTimelineItem
)
from app.services.maintenance_service import MaintenanceService

router = APIRouter(prefix="/maintenance", tags=["Customer Maintenance"])


@router.get("/records", response_model=List[MaintenanceRecordResponse])
async def get_my_maintenance_records(
    limit: int = Query(50, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """Get all maintenance records for the current customer."""
    service = MaintenanceService(session)
    records, total = await service.get_customer_maintenance(
        current_user.id,
        limit,
        offset
    )
    return records


@router.get("/records/{record_id}", response_model=MaintenanceRecordResponse)
async def get_maintenance_record(
    record_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """Get a specific maintenance record by ID."""
    service = MaintenanceService(session)
    record = await service.get_maintenance_record(record_id, current_user.id, "CUSTOMER")
    return record


@router.get("/properties/{property_id}/timeline", response_model=List[MaintenanceTimelineItem])
async def get_property_timeline(
    property_id: UUID,
    limit: int = Query(50, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """Get maintenance timeline for a property."""
    service = MaintenanceService(session)
    timeline = await service.get_maintenance_timeline(
        property_id,
        current_user.id,
        limit,
        offset
    )
    return timeline


@router.patch("/records/{record_id}", response_model=MaintenanceRecordResponse)
async def update_maintenance_record(
    record_id: UUID,
    data: MaintenanceRecordUpdate,
    current_user: CustomerDep,
    session: SessionDep
):
    """Update a maintenance record."""
    service = MaintenanceService(session)
    record = await service.update_maintenance_record(
        record_id,
        current_user.id,
        data.model_dump(exclude_unset=True)
    )
    await session.commit()
    return record
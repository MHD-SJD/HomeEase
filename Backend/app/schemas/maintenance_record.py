"""
Maintenance record schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict


class MaintenanceRecordBase(BaseModel):
    """Base maintenance record schema."""
    description: str = Field(..., max_length=500)
    parts_used: Optional[str] = Field(None, max_length=500)
    cost: Optional[float] = Field(None, ge=0)
    performed_date: Optional[datetime] = None
    evidence_paths: Optional[List[str]] = Field(default=[])
    notes: Optional[str] = Field(None, max_length=500)


class MaintenanceRecordCreate(MaintenanceRecordBase):
    """Schema for creating a maintenance record."""
    property_id: UUID
    booking_id: UUID
    service_id: UUID
    provider_id: UUID
    warranty_id: Optional[UUID] = None


class MaintenanceRecordUpdate(BaseModel):
    """Schema for updating a maintenance record."""
    description: Optional[str] = Field(None, max_length=500)
    parts_used: Optional[str] = Field(None, max_length=500)
    cost: Optional[float] = Field(None, ge=0)
    performed_date: Optional[datetime] = None
    evidence_paths: Optional[List[str]] = None
    notes: Optional[str] = Field(None, max_length=500)
    is_active: Optional[bool] = None


class MaintenanceRecordResponse(MaintenanceRecordBase):
    """Schema for maintenance record response."""
    id: UUID
    property_id: UUID
    booking_id: UUID
    service_id: UUID
    provider_id: UUID
    warranty_id: Optional[UUID]
    is_active: bool
    created_at: datetime
    updated_at: datetime
    service_name: Optional[str] = None
    provider_name: Optional[str] = None
    warranty_qr: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)


class MaintenanceTimelineItem(BaseModel):
    """Schema for maintenance timeline item."""
    id: UUID
    date: datetime
    service_name: str
    provider_name: str
    description: str
    cost: Optional[float]
    warranty_id: Optional[UUID]
    warranty_qr: Optional[str]
    type: str = "maintenance"
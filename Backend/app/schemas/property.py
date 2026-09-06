"""
Property schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict

from app.models.property import PropertyType


class PropertyBase(BaseModel):
    """Base property schema."""
    name: str = Field(..., max_length=100)
    address: str = Field(..., max_length=500)
    latitude: Optional[float] = Field(None, ge=-90, le=90)
    longitude: Optional[float] = Field(None, ge=-180, le=180)
    property_type: PropertyType = PropertyType.HOUSE
    rooms: Optional[int] = Field(None, ge=0)
    floor_area: Optional[float] = Field(None, ge=0)
    year_built: Optional[int] = Field(None, ge=1800, le=datetime.now().year)
    is_default: bool = False
    notes: Optional[str] = Field(None, max_length=500)


class PropertyCreate(PropertyBase):
    """Schema for creating a property."""
    pass


class PropertyUpdate(BaseModel):
    """Schema for updating a property."""
    name: Optional[str] = Field(None, max_length=100)
    address: Optional[str] = Field(None, max_length=500)
    latitude: Optional[float] = Field(None, ge=-90, le=90)
    longitude: Optional[float] = Field(None, ge=-180, le=180)
    property_type: Optional[PropertyType] = None
    rooms: Optional[int] = Field(None, ge=0)
    floor_area: Optional[float] = Field(None, ge=0)
    year_built: Optional[int] = Field(None, ge=1800, le=datetime.now().year)
    is_default: Optional[bool] = None
    is_active: Optional[bool] = None
    notes: Optional[str] = Field(None, max_length=500)


class PropertyResponse(PropertyBase):
    """Schema for property response."""
    id: UUID
    customer_id: UUID
    is_active: bool
    created_at: datetime
    updated_at: datetime
    maintenance_count: int = 0
    last_maintenance_date: Optional[datetime] = None

    model_config = ConfigDict(from_attributes=True)


class PropertyDetailResponse(PropertyResponse):
    """Detailed property response."""
    maintenance_records: List["MaintenanceRecordResponse"] = []
"""
Provider availability schemas.
"""

from datetime import datetime, time
from typing import Optional
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict, field_validator


class ProviderAvailabilityBase(BaseModel):
    """Base provider availability schema."""
    day_of_week: int = Field(..., ge=0, le=6, description="0=Monday, 6=Sunday")
    start_time: str = Field(..., pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    end_time: str = Field(..., pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    is_available: bool = True
    notes: Optional[str] = Field(None, max_length=255)

    @field_validator("end_time")
    @classmethod
    def validate_end_time(cls, v, info):
        """Validate end time is after start time."""
        if info.data.get("start_time") and v <= info.data["start_time"]:
            raise ValueError("End time must be after start time")
        return v


class ProviderAvailabilityCreate(ProviderAvailabilityBase):
    """Schema for creating provider availability."""
    pass


class ProviderAvailabilityUpdate(BaseModel):
    """Schema for updating provider availability."""
    day_of_week: Optional[int] = Field(None, ge=0, le=6)
    start_time: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    end_time: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    is_available: Optional[bool] = None
    notes: Optional[str] = Field(None, max_length=255)


class ProviderAvailabilityResponse(ProviderAvailabilityBase):
    """Schema for provider availability response."""
    id: UUID
    provider_id: UUID
    created_at: datetime
    updated_at: datetime
    day_name: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)

    @field_validator("start_time", "end_time", mode="before")
    @classmethod
    def convert_time(cls, v):
        """Convert time to string."""
        if isinstance(v, time):
            return v.strftime("%H:%M")
        return v
"""
Emergency contact schemas.
"""

from typing import Optional
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict, field_validator


class EmergencyContactBase(BaseModel):
    """Base emergency contact schema."""
    full_name: str = Field(..., max_length=100)
    relationship: str = Field(..., max_length=50)
    phone: str = Field(..., max_length=20)
    email: Optional[str] = Field(None, max_length=255)
    is_primary: bool = False
    notes: Optional[str] = Field(None, max_length=255)


class EmergencyContactCreate(EmergencyContactBase):
    """Schema for creating an emergency contact."""
    pass


class EmergencyContactUpdate(BaseModel):
    """Schema for updating an emergency contact."""
    full_name: Optional[str] = Field(None, max_length=100)
    relationship: Optional[str] = Field(None, max_length=50)
    phone: Optional[str] = Field(None, max_length=20)
    email: Optional[str] = Field(None, max_length=255)
    is_primary: Optional[bool] = None
    is_active: Optional[bool] = None
    notes: Optional[str] = Field(None, max_length=255)


class EmergencyContactResponse(EmergencyContactBase):
    """Schema for emergency contact response."""
    id: UUID
    customer_id: UUID
    is_active: bool
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)
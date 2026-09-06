"""
Customer schemas for profile management.
"""

from datetime import datetime, date
from typing import Optional
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict, field_validator

from app.schemas.address import AddressResponse
from app.schemas.emergency_contact import EmergencyContactResponse
from app.schemas.notification_preference import NotificationPreferenceResponse


class CustomerBase(BaseModel):
    """Base customer schema."""
    date_of_birth: Optional[date] = Field(None, description="Customer date of birth")
    preferred_language: str = Field("en", description="Preferred language", max_length=10)
    timezone: str = Field("Asia/Colombo", description="Timezone")
    bio: Optional[str] = Field(None, description="Customer bio", max_length=500)


class CustomerCreate(CustomerBase):
    """Schema for creating a customer."""
    pass


class CustomerUpdate(BaseModel):
    """Schema for updating a customer."""
    full_name: Optional[str] = Field(None, min_length=1, max_length=100)
    date_of_birth: Optional[date] = None
    preferred_language: Optional[str] = Field(None, min_length=2, max_length=10)
    timezone: Optional[str] = Field(None, min_length=3, max_length=50)
    bio: Optional[str] = Field(None, max_length=500)
    profile_image: Optional[str] = None

    @field_validator("full_name")
    @classmethod
    def validate_full_name(cls, v: Optional[str]) -> Optional[str]:
        """Validate full name."""
        if v and len(v.strip()) < 1:
            raise ValueError("Full name cannot be empty")
        return v.strip() if v else v


class CustomerResponse(CustomerBase):
    """Schema for customer response."""
    id: UUID
    user_id: UUID
    profile_image: Optional[str]
    profile_completed: bool
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class CustomerProfileResponse(CustomerResponse):
    """Extended customer profile response with related data."""
    email: Optional[str] = None
    phone: Optional[str] = None
    full_name: str
    role: str
    is_active: bool
    is_verified: bool
    addresses: list[AddressResponse] = []
    emergency_contacts: list[EmergencyContactResponse] = []
    notification_preferences: Optional[NotificationPreferenceResponse] = None
    default_address: Optional[AddressResponse] = None

    model_config = ConfigDict(from_attributes=True)
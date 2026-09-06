"""
Provider schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID
from decimal import Decimal

from pydantic import BaseModel, Field, ConfigDict, field_validator

from app.models.service_provider import VerificationStatus
from app.schemas.service import ServiceResponse
from app.schemas.provider_service import ProviderServiceResponse
from app.schemas.provider_availability import ProviderAvailabilityResponse


class ProviderBase(BaseModel):
    """Base provider schema."""
    company_name: Optional[str] = Field(None, max_length=100)
    description: Optional[str] = Field(None, max_length=1000)
    experience_years: int = Field(0, ge=0)
    hourly_rate: Optional[float] = Field(None, ge=0)
    service_area_radius: int = Field(10, ge=1, le=100)


class ProviderCreate(ProviderBase):
    """Schema for creating a provider."""
    pass


class ProviderUpdate(BaseModel):
    """Schema for updating a provider."""
    company_name: Optional[str] = Field(None, max_length=100)
    description: Optional[str] = Field(None, max_length=1000)
    experience_years: Optional[int] = Field(None, ge=0)
    profile_image: Optional[str] = None
    hourly_rate: Optional[float] = Field(None, ge=0)
    service_area_radius: Optional[int] = Field(None, ge=1, le=100)
    is_available: Optional[bool] = None


class ProviderResponse(ProviderBase):
    """Schema for provider response."""
    id: UUID
    user_id: UUID
    profile_image: Optional[str]
    rating_avg: float
    rating_count: int
    jobs_completed: int
    verification_status: VerificationStatus
    is_available: bool
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)

    @property
    def display_name(self) -> str:
        """Get provider display name."""
        return self.company_name or "Provider"


class ProviderDetailResponse(ProviderResponse):
    """Detailed provider response with related data."""
    email: Optional[str] = None
    phone: Optional[str] = None
    full_name: str
    response_time_avg: Optional[int] = None
    services: List["ProviderServiceResponse"] = []
    availability: List["ProviderAvailabilityResponse"] = []
    is_verified: bool
    is_eligible: bool

    model_config = ConfigDict(from_attributes=True)


class ProviderSearchFilter(BaseModel):
    """Provider search filter schema."""
    service_id: Optional[UUID] = None
    category_id: Optional[UUID] = None
    latitude: Optional[float] = Field(None, ge=-90, le=90)
    longitude: Optional[float] = Field(None, ge=-180, le=180)
    radius: Optional[int] = Field(None, ge=1, le=100)
    rating_min: Optional[float] = Field(None, ge=0, le=5)
    experience_min: Optional[int] = Field(None, ge=0)
    price_min: Optional[float] = Field(None, ge=0)
    price_max: Optional[float] = Field(None, ge=0)
    is_available: Optional[bool] = True
    is_verified: Optional[bool] = True
    query: Optional[str] = Field(None, max_length=100)


class ProviderSearchResponse(BaseModel):
    """Provider search response."""
    id: UUID
    display_name: str
    company_name: Optional[str]
    profile_image: Optional[str]
    rating_avg: float
    jobs_completed: int
    hourly_rate: Optional[float]
    distance_km: Optional[float]
    is_available: bool
    is_verified: bool
    match_score: Optional[float] = None
    match_reasons: Optional[List[str]] = None


# Forward references
ProviderDetailResponse.model_rebuild()
"""
Provider service schemas.
"""

from datetime import datetime
from typing import Optional
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict


class ProviderServiceBase(BaseModel):
    """Base provider service schema."""
    service_id: UUID
    price: Optional[float] = Field(None, ge=0)
    estimated_duration: Optional[int] = Field(None, ge=1)


class ProviderServiceCreate(ProviderServiceBase):
    """Schema for adding a service to a provider."""
    pass


class ProviderServiceUpdate(BaseModel):
    """Schema for updating a provider service."""
    price: Optional[float] = Field(None, ge=0)
    estimated_duration: Optional[int] = Field(None, ge=1)
    is_active: Optional[bool] = None


class ProviderServiceResponse(ProviderServiceBase):
    """Schema for provider service response."""
    id: UUID
    provider_id: UUID
    is_active: bool
    created_at: datetime
    updated_at: datetime
    service_name: Optional[str] = None
    service_category: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)


class ProviderServiceWithDetailsResponse(ProviderServiceResponse):
    """Provider service with full service details."""
    service: Optional["ServiceResponse"] = None
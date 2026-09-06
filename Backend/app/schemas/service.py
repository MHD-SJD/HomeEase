"""
Service schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict


class ServiceBase(BaseModel):
    """Base service schema."""
    category_id: UUID
    name: str = Field(..., max_length=150)
    description: Optional[str] = Field(None, max_length=500)
    base_price: Optional[float] = Field(None, ge=0)
    estimated_duration: Optional[int] = Field(None, ge=1, description="Duration in minutes")
    is_active: bool = True
    requires_quote: bool = False
    display_order: int = 0


class ServiceCreate(ServiceBase):
    """Schema for creating a service."""
    pass


class ServiceUpdate(BaseModel):
    """Schema for updating a service."""
    category_id: Optional[UUID] = None
    name: Optional[str] = Field(None, max_length=150)
    description: Optional[str] = Field(None, max_length=500)
    base_price: Optional[float] = Field(None, ge=0)
    estimated_duration: Optional[int] = Field(None, ge=1)
    is_active: Optional[bool] = None
    requires_quote: Optional[bool] = None
    display_order: Optional[int] = None


class ServiceResponse(ServiceBase):
    """Schema for service response."""
    id: UUID
    slug: str
    category_name: Optional[str] = None
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class ServiceWithCategoryResponse(ServiceResponse):
    """Service response with category details."""
    category: Optional["ServiceCategoryResponse"] = None


# Forward references
from app.schemas.service_category import ServiceCategoryResponse
ServiceWithCategoryResponse.model_rebuild()
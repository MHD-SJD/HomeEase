"""
Service request schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict, field_validator

from app.models.service_request import RequestUrgency, RequestStatus
from app.schemas.request_image import RequestImageResponse


class ServiceRequestBase(BaseModel):
    """Base service request schema."""
    service_id: UUID
    description: Optional[str] = Field(None, max_length=1000)
    location_lat: Optional[float] = Field(None, ge=-90, le=90)
    location_lng: Optional[float] = Field(None, ge=-180, le=180)
    address: Optional[str] = Field(None, max_length=500)
    preferred_date: Optional[datetime] = None
    preferred_time: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    duration_estimate: Optional[int] = Field(None, ge=1)
    urgency: RequestUrgency = RequestUrgency.MEDIUM
    estimated_budget: Optional[float] = Field(None, ge=0)
    metadata: Optional[dict] = Field(default={})

    @field_validator("preferred_date")
    @classmethod
    def validate_date(cls, v: Optional[datetime]) -> Optional[datetime]:
        """Ensure date is not in the past."""
        if v and v.date() < datetime.now().date():
            raise ValueError("Preferred date cannot be in the past")
        return v


class ServiceRequestCreate(ServiceRequestBase):
    """Schema for creating a service request."""
    pass


class ServiceRequestUpdate(BaseModel):
    """Schema for updating a service request."""
    service_id: Optional[UUID] = None
    description: Optional[str] = Field(None, max_length=1000)
    location_lat: Optional[float] = Field(None, ge=-90, le=90)
    location_lng: Optional[float] = Field(None, ge=-180, le=180)
    address: Optional[str] = Field(None, max_length=500)
    preferred_date: Optional[datetime] = None
    preferred_time: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    duration_estimate: Optional[int] = Field(None, ge=1)
    urgency: Optional[RequestUrgency] = None
    estimated_budget: Optional[float] = Field(None, ge=0)

    @field_validator("preferred_date")
    @classmethod
    def validate_date(cls, v: Optional[datetime]) -> Optional[datetime]:
        if v and v.date() < datetime.now().date():
            raise ValueError("Preferred date cannot be in the past")
        return v


class ServiceRequestResponse(ServiceRequestBase):
    """Schema for service request response."""
    id: UUID
    customer_id: UUID
    status: RequestStatus
    published_at: Optional[datetime]
    expires_at: Optional[datetime]
    accepted_at: Optional[datetime]
    cancelled_at: Optional[datetime]
    cancellation_reason: Optional[str]
    created_at: datetime
    updated_at: datetime
    images: List[RequestImageResponse] = []
    service_name: Optional[str] = None
    category_name: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)


class ServiceRequestDetailResponse(ServiceRequestResponse):
    """Detailed service request response with related data."""
    customer_name: Optional[str] = None
    customer_email: Optional[str] = None
    customer_phone: Optional[str] = None
    quotation_count: int = 0
    has_booking: bool = False
    booking_id: Optional[UUID] = None
    is_editable: bool = True
    can_cancel: bool = True
    can_accept_quotation: bool = False


class ServiceRequestPublish(BaseModel):
    """Schema for publishing a service request."""
    expires_in_hours: int = Field(48, ge=1, le=168, description="Hours until expiration (1-168)")


class ServiceRequestCancel(BaseModel):
    """Schema for cancelling a service request."""
    reason: str = Field(..., max_length=500)


class ServiceRequestFilter(BaseModel):
    """Schema for filtering service requests."""
    status: Optional[RequestStatus] = None
    service_id: Optional[UUID] = None
    category_id: Optional[UUID] = None
    urgency: Optional[RequestUrgency] = None
    from_date: Optional[datetime] = None
    to_date: Optional[datetime] = None
    is_active: Optional[bool] = None
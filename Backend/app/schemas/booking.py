"""
Booking schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict, field_validator

from app.models.booking import BookingStatus, BookingType


class BookingBase(BaseModel):
    """Base booking schema."""
    service_id: UUID
    scheduled_date: datetime
    scheduled_time: str = Field(..., pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    location_lat: Optional[float] = Field(None, ge=-90, le=90)
    location_lng: Optional[float] = Field(None, ge=-180, le=180)
    address: Optional[str] = Field(None, max_length=500)
    agreed_price: float = Field(..., ge=0)
    customer_notes: Optional[str] = Field(None, max_length=500)
    booking_type: BookingType = BookingType.DIRECT_SELECTION

    @field_validator("scheduled_date")
    @classmethod
    def validate_date(cls, v: datetime) -> datetime:
        """Ensure date is not in the past."""
        if v.date() < datetime.now().date():
            raise ValueError("Scheduled date cannot be in the past")
        return v


class BookingCreate(BookingBase):
    """Schema for creating a booking from direct selection."""
    customer_id: UUID
    provider_id: UUID
    service_request_id: Optional[UUID] = None
    quotation_id: Optional[UUID] = None


class BookingFromQuickBooking(BookingBase):
    """Schema for creating a booking from quick booking."""
    customer_id: UUID
    provider_id: UUID
    quick_booking_request_id: UUID


class BookingFromQuotation(BookingBase):
    """Schema for creating a booking from accepted quotation."""
    customer_id: UUID
    provider_id: UUID
    quotation_id: UUID
    service_request_id: UUID


class BookingUpdate(BaseModel):
    """Schema for updating a booking."""
    scheduled_date: Optional[datetime] = None
    scheduled_time: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    address: Optional[str] = Field(None, max_length=500)
    customer_notes: Optional[str] = Field(None, max_length=500)
    provider_notes: Optional[str] = Field(None, max_length=500)


class BookingResponse(BaseModel):
    """Schema for booking response."""
    id: UUID
    customer_id: UUID
    provider_id: UUID
    service_id: UUID
    service_request_id: Optional[UUID]
    quotation_id: Optional[UUID]
    booking_type: BookingType
    scheduled_date: datetime
    scheduled_time: str
    location_lat: Optional[float]
    location_lng: Optional[float]
    address: Optional[str]
    agreed_price: float
    status: BookingStatus
    customer_notes: Optional[str]
    provider_notes: Optional[str]
    started_at: Optional[datetime]
    completed_at: Optional[datetime]
    cancelled_at: Optional[datetime]
    cancellation_reason: Optional[str]
    confirmed_at: Optional[datetime]
    customer_confirmed_at: Optional[datetime]
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class BookingDetailResponse(BookingResponse):
    """Detailed booking response."""
    customer_name: Optional[str] = None
    customer_phone: Optional[str] = None
    provider_name: Optional[str] = None
    provider_company: Optional[str] = None
    provider_phone: Optional[str] = None
    service_name: Optional[str] = None
    service_category: Optional[str] = None
    status_history: List["BookingStatusHistoryResponse"] = []
    can_cancel: bool = False
    can_accept: bool = False
    can_start: bool = False
    can_complete: bool = False
    can_confirm: bool = False
    next_statuses: List[str] = []
    has_payment: bool = False
    has_review: bool = False
    has_complaint: bool = False


class BookingActionRequest(BaseModel):
    """Schema for booking action request."""
    notes: Optional[str] = Field(None, max_length=500)


class BookingCancelRequest(BaseModel):
    """Schema for booking cancellation request."""
    reason: str = Field(..., max_length=500)
    notes: Optional[str] = Field(None, max_length=500)


class BookingStatusUpdateRequest(BaseModel):
    """Schema for status update request."""
    status: BookingStatus
    notes: Optional[str] = Field(None, max_length=500)


# Forward references
from app.schemas.booking_status import BookingStatusHistoryResponse
BookingDetailResponse.model_rebuild()
"""
Booking status schemas.
"""

from datetime import datetime
from typing import Optional
from uuid import UUID

from pydantic import BaseModel, ConfigDict

from app.models.booking import BookingStatus


class BookingStatusHistoryResponse(BaseModel):
    """Schema for booking status history response."""
    id: UUID
    booking_id: UUID
    status: BookingStatus
    changed_by: Optional[UUID]
    changed_by_role: Optional[str]
    notes: Optional[str]
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class BookingStatusTransitionRequest(BaseModel):
    """Schema for status transition request."""
    notes: Optional[str] = None
    force: bool = False  # Admin override
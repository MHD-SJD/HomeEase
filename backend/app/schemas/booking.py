from pydantic import BaseModel
from typing import Optional
from datetime import date, datetime


class BookingCreate(BaseModel):
    provider_profile_id: Optional[str] = None
    caregiver_name: str
    service_title: str
    category_name: Optional[str] = "General Care"
    scheduled_date: date
    scheduled_time: Optional[str] = "08:00 AM - 10:00 AM"
    address_line: Optional[str] = "Colombo, Sri Lanka"
    city: Optional[str] = "Colombo"
    notes: Optional[str] = None


class BookingStatusUpdate(BaseModel):
    reason: Optional[str] = None


class BookingUpdate(BaseModel):
    scheduled_date: Optional[date] = None
    scheduled_time: Optional[str] = None
    address_line: Optional[str] = None
    city: Optional[str] = None
    notes: Optional[str] = None


class BookingReviewCreate(BaseModel):
    rating: Optional[float] = None
    comment: Optional[str] = None
    skip: bool = False


class BookingResponse(BaseModel):
    id: str
    provider_profile_id: Optional[str] = None
    caregiver_name: str
    service_title: str
    category: str
    status: str
    scheduled_date: str
    scheduled_start_time: Optional[str] = None
    address_line: Optional[str] = "Colombo, Sri Lanka"
    city: Optional[str] = "Colombo"
    notes: Optional[str] = None
    amount: Optional[float] = None
    customer_rating: Optional[float] = None
    customer_feedback: Optional[str] = None
    review_skipped: bool = False
    created_at: Optional[datetime] = None

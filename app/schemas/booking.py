from typing import Optional, List
from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.models.booking import BookingStatus


class BookingCreate(BaseModel):
    caregiver_name: str
    service_title: str
    category: str
    booking_date: datetime
    selected_time: Optional[str] = "10:00 AM"
    location: str
    price: Optional[float] = 3500.0
    latitude: Optional[float] = 6.9271
    longitude: Optional[float] = 79.8612


class BookingStatusUpdate(BaseModel):
    status: BookingStatus


class BookingOut(BaseModel):
    id: str
    customer_id: str
    provider_id: Optional[str] = None
    caregiver_name: str
    service_title: str
    category: str
    booking_date: datetime
    selected_time: Optional[str] = None
    display_date_time: Optional[str] = None
    location: str
    latitude: float
    longitude: float
    status: BookingStatus
    price: float
    icon: str
    avatar_gradient: List[str]
    check_in_time: Optional[datetime] = None
    check_out_time: Optional[datetime] = None

    model_config = ConfigDict(from_attributes=True)

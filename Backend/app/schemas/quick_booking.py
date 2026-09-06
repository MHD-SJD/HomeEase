"""
Quick booking schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

from app.schemas.location import Coordinates


class QuickBookingRequest(BaseModel):
    """Quick booking request schema."""
    service_id: UUID
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    scheduled_date: str = Field(..., description="YYYY-MM-DD")
    scheduled_time: str = Field(..., description="HH:MM (24-hour format)")
    address: Optional[str] = None
    description: Optional[str] = Field(None, max_length=500)
    urgency: str = Field("MEDIUM", description="LOW, MEDIUM, HIGH, EMERGENCY")
    max_price: Optional[float] = Field(None, ge=0)
    preferred_provider_id: Optional[UUID] = None
    radius: int = Field(10, ge=1, le=50, description="Search radius in kilometers")

    @field_validator("scheduled_date")
    @classmethod
    def validate_date(cls, v: str) -> str:
        """Validate date format and ensure it's not in the past."""
        from datetime import datetime
        try:
            date_obj = datetime.strptime(v, "%Y-%m-%d")
            if date_obj.date() < datetime.now().date():
                raise ValueError("Scheduled date cannot be in the past")
        except ValueError:
            raise ValueError("Invalid date format. Use YYYY-MM-DD")
        return v

    @field_validator("scheduled_time")
    @classmethod
    def validate_time(cls, v: str) -> str:
        """Validate time format."""
        try:
            datetime.strptime(v, "%H:%M")
        except ValueError:
            raise ValueError("Invalid time format. Use HH:MM (24-hour format)")
        return v


class QuickBookingResponse(BaseModel):
    """Quick booking response schema."""
    request_id: UUID
    service_id: UUID
    service_name: str
    suggested_providers: List["ProviderMatchResponse"]
    estimated_price_min: Optional[float] = None
    estimated_price_max: Optional[float] = None
    availability_message: str


class ProviderMatchResponse(BaseModel):
    """Provider match response schema."""
    provider_id: UUID
    display_name: str
    company_name: Optional[str]
    profile_image: Optional[str]
    rating_avg: float
    jobs_completed: int
    hourly_rate: Optional[float]
    distance_km: float
    match_score: float
    match_reasons: List[str]
    price_estimate: Optional[float] = None
    estimated_arrival_minutes: Optional[int] = None


class QuickBookingConfirmRequest(BaseModel):
    """Quick booking confirmation request."""
    request_id: UUID
    provider_id: UUID
    customer_notes: Optional[str] = Field(None, max_length=500)


class QuickBookingConfirmResponse(BaseModel):
    """Quick booking confirmation response."""
    booking_id: UUID
    provider_id: UUID
    provider_name: str
    service_name: str
    scheduled_date: str
    scheduled_time: str
    agreed_price: float
    status: str
    estimated_arrival_minutes: Optional[int] = None


class MatchingScoreBreakdown(BaseModel):
    """Matching score breakdown for debugging."""
    service_relevance: float
    distance_score: float
    availability_score: float
    rating_score: float
    experience_score: float
    response_time_score: float
    price_score: float
    total_score: float
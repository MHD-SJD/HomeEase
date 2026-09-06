"""
Location schemas for geocoding and distance calculations.
"""

from typing import Optional
from uuid import UUID
from pydantic import BaseModel, Field, field_validator


class Coordinates(BaseModel):
    """Coordinates schema."""
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)


class AddressLocation(BaseModel):
    """Address with location schema."""
    address: str
    latitude: Optional[float] = Field(None, ge=-90, le=90)
    longitude: Optional[float] = Field(None, ge=-180, le=180)


class GeocodeRequest(BaseModel):
    """Geocoding request schema."""
    address: str
    city: Optional[str] = None
    district: Optional[str] = None
    country: str = "Sri Lanka"


class GeocodeResponse(BaseModel):
    """Geocoding response schema."""
    latitude: float
    longitude: float
    formatted_address: str
    place_id: Optional[str] = None
    accuracy: str  # ROOFTOP, RANGE_INTERPOLATED, GEOMETRIC_CENTER, APPROXIMATE


class DistanceResponse(BaseModel):
    """Distance calculation response."""
    distance_km: float
    distance_miles: float
    duration_minutes: Optional[int] = None
    duration_text: Optional[str] = None


class NearbySearchRequest(BaseModel):
    """Nearby search request schema."""
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    radius: int = Field(10, ge=1, le=100, description="Radius in kilometers")
    service_id: Optional[UUID] = None
    category_id: Optional[UUID] = None
    limit: int = Field(20, ge=1, le=100)


class NearbyProviderResponse(BaseModel):
    """Nearby provider response schema."""
    provider_id: UUID
    display_name: str
    company_name: Optional[str]
    profile_image: Optional[str]
    rating_avg: float
    jobs_completed: int
    hourly_rate: Optional[float]
    distance_km: float
    is_available: bool
    is_verified: bool
    match_score: Optional[float] = None
    match_reasons: Optional[list[str]] = None


class LocationUpdateRequest(BaseModel):
    """Location update request schema."""
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    accuracy: Optional[float] = Field(None, ge=0, le=100)


class SavedLocationRequest(BaseModel):
    """Saved location request schema."""
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    label: str = Field(..., max_length=50)
    address: Optional[str] = None
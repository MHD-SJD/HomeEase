from pydantic import BaseModel
from typing import Optional, List
from datetime import datetime


class EmergencyContact(BaseModel):
    id: Optional[str] = None
    name: str
    phone: str
    relationship: Optional[str] = "Family"


class ProfileUpdate(BaseModel):
    profile_type: Optional[str] = "customer"
    service_area: Optional[str] = None
    bio: Optional[str] = None
    street_no: Optional[str] = None
    city: Optional[str] = None
    hometown: Optional[str] = None
    full_address: Optional[str] = None
    avatar_url: Optional[str] = None
    emergency_contacts: Optional[List[EmergencyContact]] = None


class ProfileResponse(BaseModel):
    id: str
    user_id: str
    service_area: Optional[str] = "Colombo"
    bio: Optional[str] = ""
    street_no: Optional[str] = None
    city: Optional[str] = "Colombo"
    hometown: Optional[str] = None
    full_address: Optional[str] = None
    avatar_url: Optional[str] = None
    emergency_contacts: Optional[List[EmergencyContact]] = []
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None


UserProfileUpdate = ProfileUpdate
UserProfileResponse = ProfileResponse


class ReviewCreate(BaseModel):
    rating: float
    comment: Optional[str] = None


class ReviewResponse(BaseModel):
    id: str
    provider_profile_id: str
    customer_id: str
    customer_name: str
    rating: float
    comment: Optional[str] = None
    created_at: Optional[datetime] = None

from pydantic import BaseModel
from typing import Optional, List


class ProviderResponse(BaseModel):
    profile_id: str
    first_name: str
    last_name: str
    headline: str
    category: str
    city: str = "Colombo"
    rating: float = 5.0
    review_count: int = 0
    years_of_experience: int = 3
    hourly_rate: float = 3500.0
    bio: Optional[str] = None
    qualifications: Optional[str] = None
    specializations: Optional[str] = None
    district: Optional[str] = None
    verification_status: Optional[str] = None
    avatar_url: Optional[str] = None
    kyc_skills: Optional[List[str]] = None
    is_available: bool = True
    tags: List[str] = []
    is_busy: bool = False
    busy_reason: Optional[str] = None
    availability_status: str = "Free"


class ProviderQuery(BaseModel):
    search: Optional[str] = None
    category: Optional[str] = None
    city: Optional[str] = None
    date: Optional[str] = None

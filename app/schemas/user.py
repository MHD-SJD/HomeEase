from typing import Optional, List
from pydantic import BaseModel, EmailStr, ConfigDict
from app.models.user import UserRole
from app.models.provider import VerificationStatus


class UserBase(BaseModel):
    email: EmailStr
    full_name: str
    phone: Optional[str] = None
    role: UserRole = UserRole.CUSTOMER
    street_no: Optional[str] = None
    city: Optional[str] = None
    hometown: Optional[str] = None
    full_address: Optional[str] = None
    latitude: Optional[float] = 6.9271
    longitude: Optional[float] = 79.8612


class UserCreate(UserBase):
    password: str


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"
    role: str
    full_name: str


class ProviderProfileOut(BaseModel):
    id: str
    role_title: str
    category: str
    bio: Optional[str] = None
    experience_years: int
    hourly_rate: Optional[str] = None
    rating: float
    reviews_count: int
    is_available: bool
    verification_status: VerificationStatus
    nic_document_url: Optional[str] = None
    police_report_url: Optional[str] = None
    tags: List[str] = []
    avatar_icon: str
    avatar_gradient: List[str]

    model_config = ConfigDict(from_attributes=True)


class UserOut(UserBase):
    id: str
    is_active: bool
    is_verified: bool
    provider_profile: Optional[ProviderProfileOut] = None

    model_config = ConfigDict(from_attributes=True)


class ProviderVerificationUpload(BaseModel):
    nic_document_url: str
    police_report_url: str
    category: str
    role_title: str
    bio: Optional[str] = None
    experience_years: int = 1
    hourly_rate: str = "LKR 3,500/session"

"""
Pydantic schemas initialization.
"""

from app.schemas.user import (
    UserBase,
    UserCreate,
    UserUpdate,
    UserResponse,
    UserLogin,
    TokenResponse,
    TokenRefresh,
    TokenRevoke,
    PasswordResetRequest,
    PasswordResetConfirm,
    EmailVerification,
    PhoneVerification,
)
from app.schemas.auth import AuthResponse, MeResponse
from app.schemas.customer import (
    CustomerBase,
    CustomerCreate,
    CustomerUpdate,
    CustomerResponse,
    CustomerProfileResponse,
)
from app.schemas.address import (
    AddressBase,
    AddressCreate,
    AddressUpdate,
    AddressResponse,
)
from app.schemas.emergency_contact import (
    EmergencyContactBase,
    EmergencyContactCreate,
    EmergencyContactUpdate,
    EmergencyContactResponse,
)
from app.schemas.notification_preference import (
    NotificationPreferenceBase,
    NotificationPreferenceUpdate,
    NotificationPreferenceResponse,
)

__all__ = [
    # User
    "UserBase",
    "UserCreate",
    "UserUpdate",
    "UserResponse",
    "UserLogin",
    "TokenResponse",
    "TokenRefresh",
    "TokenRevoke",
    "PasswordResetRequest",
    "PasswordResetConfirm",
    "EmailVerification",
    "PhoneVerification",
    # Auth
    "AuthResponse",
    "MeResponse",
    # Customer
    "CustomerBase",
    "CustomerCreate",
    "CustomerUpdate",
    "CustomerResponse",
    "CustomerProfileResponse",
    # Address
    "AddressBase",
    "AddressCreate",
    "AddressUpdate",
    "AddressResponse",
    # Emergency Contact
    "EmergencyContactBase",
    "EmergencyContactCreate",
    "EmergencyContactUpdate",
    "EmergencyContactResponse",
    # Notification Preference
    "NotificationPreferenceBase",
    "NotificationPreferenceUpdate",
    "NotificationPreferenceResponse",
]
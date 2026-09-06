"""
Authentication schemas for login/registration responses.
"""

from typing import Optional, Dict, Any

from pydantic import BaseModel

from app.schemas.user import UserResponse


class AuthResponse(BaseModel):
    """Schema for authentication response."""
    user: UserResponse
    tokens: Optional[Dict[str, Any]] = None


class MeResponse(BaseModel):
    """Schema for current user response."""
    user: UserResponse
    customer_id: Optional[str] = None
    provider_id: Optional[str] = None
    permissions: list[str] = []
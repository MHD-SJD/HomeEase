"""
Request image schemas.
"""

from datetime import datetime
from typing import Optional
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict


class RequestImageBase(BaseModel):
    """Base request image schema."""
    file_path: str
    file_name: str
    file_size: int = Field(..., ge=1)
    mime_type: str
    is_primary: bool = False


class RequestImageCreate(BaseModel):
    """Schema for creating a request image."""
    file_path: str
    file_name: str
    file_size: int = Field(..., ge=1)
    mime_type: str
    is_primary: bool = False


class RequestImageResponse(BaseModel):
    """Schema for request image response."""
    id: UUID
    request_id: UUID
    file_path: str
    file_name: str
    file_size: int
    mime_type: str
    is_primary: bool
    uploaded_at: datetime

    model_config = ConfigDict(from_attributes=True)


class RequestImageUploadResponse(BaseModel):
    """Schema for image upload response."""
    id: UUID
    file_path: str
    file_name: str
    is_primary: bool
    message: str
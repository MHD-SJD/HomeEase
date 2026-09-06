"""
Service category schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict


class ServiceCategoryBase(BaseModel):
    """Base service category schema."""
    name: str = Field(..., max_length=100)
    description: Optional[str] = Field(None, max_length=500)
    parent_id: Optional[UUID] = None
    icon: Optional[str] = Field(None, max_length=50)
    display_order: int = 0
    is_active: bool = True


class ServiceCategoryCreate(ServiceCategoryBase):
    """Schema for creating a service category."""
    pass


class ServiceCategoryUpdate(BaseModel):
    """Schema for updating a service category."""
    name: Optional[str] = Field(None, max_length=100)
    description: Optional[str] = Field(None, max_length=500)
    parent_id: Optional[UUID] = None
    icon: Optional[str] = Field(None, max_length=50)
    display_order: Optional[int] = None
    is_active: Optional[bool] = None


class ServiceCategoryResponse(ServiceCategoryBase):
    """Schema for service category response."""
    id: UUID
    slug: str
    created_at: datetime
    updated_at: datetime
    children: List["ServiceCategoryResponse"] = []

    model_config = ConfigDict(from_attributes=True)

    @property
    def full_name(self) -> str:
        """Get full hierarchical name."""
        # This would need the parent name, handled in service
        return self.name


class ServiceCategoryHierarchyResponse(ServiceCategoryResponse):
    """Hierarchical service category response."""
    children: List["ServiceCategoryHierarchyResponse"] = []
    services: List["ServiceResponse"] = []


# Forward references
from app.schemas.service import ServiceResponse
ServiceCategoryResponse.model_rebuild()
ServiceCategoryHierarchyResponse.model_rebuild()
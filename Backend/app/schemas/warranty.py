"""
Warranty schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict, field_validator

from app.models.warranty import WarrantyStatus


class WarrantyBase(BaseModel):
    """Base warranty schema."""
    booking_id: UUID
    service_description: str = Field(..., max_length=500)
    parts_replaced: Optional[str] = Field(None, max_length=500)
    warranty_duration_days: int = Field(90, ge=1, le=365)
    terms: Optional[str] = Field(None, max_length=1000)


class WarrantyCreate(WarrantyBase):
    """Schema for creating a warranty."""
    customer_id: UUID
    provider_id: UUID
    start_date: Optional[datetime] = None
    expiry_date: Optional[datetime] = None


class WarrantyUpdate(BaseModel):
    """Schema for updating a warranty."""
    status: Optional[WarrantyStatus] = None
    terms: Optional[str] = Field(None, max_length=1000)
    voided_reason: Optional[str] = Field(None, max_length=500)


class WarrantyResponse(WarrantyBase):
    """Schema for warranty response."""
    id: UUID
    customer_id: UUID
    provider_id: UUID
    qr_code_identifier: str
    status: WarrantyStatus
    start_date: datetime
    expiry_date: datetime
    claimed_at: Optional[datetime]
    voided_at: Optional[datetime]
    voided_reason: Optional[str]
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)

    @property
    def is_active(self) -> bool:
        return self.status == WarrantyStatus.ACTIVE and self.expiry_date > datetime.utcnow()

    @property
    def days_remaining(self) -> int:
        if not self.is_active:
            return 0
        delta = self.expiry_date - datetime.utcnow()
        return max(0, delta.days)


class WarrantyDetailResponse(WarrantyResponse):
    """Detailed warranty response."""
    customer_name: Optional[str] = None
    customer_email: Optional[str] = None
    provider_name: Optional[str] = None
    provider_company: Optional[str] = None
    booking_status: Optional[str] = None
    service_name: Optional[str] = None
    qr_data: Optional[dict] = None
    maintenance_records: List["MaintenanceRecordResponse"] = []


class WarrantyVerifyResponse(BaseModel):
    """Schema for warranty verification response."""
    warranty_id: UUID
    booking_id: UUID
    customer_name: str
    provider_name: str
    service_description: str
    start_date: datetime
    expiry_date: datetime
    status: WarrantyStatus
    is_active: bool
    days_remaining: int
    is_valid: bool
    message: str


# Forward references
from app.schemas.maintenance_record import MaintenanceRecordResponse
WarrantyDetailResponse.model_rebuild()
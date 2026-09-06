"""
Quotation schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict, field_validator

from app.models.quotation import QuotationStatus
from app.schemas.provider import ProviderResponse


class QuotationBase(BaseModel):
    """Base quotation schema."""
    price: float = Field(..., ge=0, description="Quoted price")
    message: Optional[str] = Field(None, max_length=500)
    estimated_duration: Optional[int] = Field(None, ge=1, description="Estimated duration in minutes")


class QuotationCreate(QuotationBase):
    """Schema for creating a quotation."""
    request_id: UUID
    expires_in_hours: int = Field(48, ge=1, le=168, description="Hours until expiration")


class QuotationUpdate(BaseModel):
    """Schema for updating a quotation."""
    price: Optional[float] = Field(None, ge=0)
    message: Optional[str] = Field(None, max_length=500)
    estimated_duration: Optional[int] = Field(None, ge=1)


class QuotationResponse(BaseModel):
    """Schema for quotation response."""
    id: UUID
    request_id: UUID
    provider_id: UUID
    price: float
    message: Optional[str]
    estimated_duration: Optional[int]
    status: QuotationStatus
    accepted_at: Optional[datetime]
    rejected_at: Optional[datetime]
    expires_at: Optional[datetime]
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class QuotationDetailResponse(QuotationResponse):
    """Detailed quotation response."""
    provider_name: Optional[str] = None
    provider_company: Optional[str] = None
    provider_rating: Optional[float] = None
    provider_jobs_completed: Optional[int] = None
    request_service_name: Optional[str] = None
    request_description: Optional[str] = None
    status_history: List["QuotationStatusHistoryResponse"] = []
    is_editable: bool = True
    can_accept: bool = False
    can_withdraw: bool = False
    is_private: bool = True


class QuotationAccept(BaseModel):
    """Schema for accepting a quotation."""
    notes: Optional[str] = Field(None, max_length=500)


class QuotationReject(BaseModel):
    """Schema for rejecting a quotation."""
    reason: Optional[str] = Field(None, max_length=500)


class QuotationWithdraw(BaseModel):
    """Schema for withdrawing a quotation."""
    reason: Optional[str] = Field(None, max_length=500)


class QuotationListResponse(BaseModel):
    """Schema for quotation list response."""
    id: UUID
    request_id: UUID
    provider_id: UUID
    price: float
    status: QuotationStatus
    created_at: datetime
    provider_name: Optional[str] = None
    request_service_name: Optional[str] = None
    is_visible_to_customer: bool = True

    model_config = ConfigDict(from_attributes=True)


class CustomerQuotationViewResponse(BaseModel):
    """Schema for customer viewing quotations."""
    quotations: List["QuotationDetailResponse"]
    service_request: dict
    can_accept: bool = False
    total_quotations: int = 0
    lowest_price: Optional[float] = None
    highest_price: Optional[float] = None
    average_price: Optional[float] = None


# Forward references
from app.schemas.quotation_status_history import QuotationStatusHistoryResponse
QuotationDetailResponse.model_rebuild()
CustomerQuotationViewResponse.model_rebuild()
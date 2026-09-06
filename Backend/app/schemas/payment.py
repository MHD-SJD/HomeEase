"""
Payment schemas.
"""

from datetime import datetime
from typing import Optional, List
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict, field_validator

from app.models.payment import PaymentStatus, PaymentMethod, PaymentGateway


class PaymentBase(BaseModel):
    """Base payment schema."""
    booking_id: UUID
    amount: float = Field(..., ge=0)
    payment_method: PaymentMethod = PaymentMethod.OTHER
    payment_gateway: PaymentGateway = PaymentGateway.OTHER


class PaymentCreate(PaymentBase):
    """Schema for creating a payment."""
    customer_id: UUID
    provider_id: UUID
    idempotency_key: Optional[str] = Field(None, max_length=255)


class PaymentInitiateRequest(BaseModel):
    """Schema for initiating a payment."""
    booking_id: UUID
    payment_method: PaymentMethod = PaymentMethod.OTHER
    idempotency_key: Optional[str] = Field(None, max_length=255)


class PaymentResponse(PaymentBase):
    """Schema for payment response."""
    id: UUID
    customer_id: UUID
    provider_id: UUID
    status: PaymentStatus
    gateway_transaction_id: Optional[str]
    idempotency_key: Optional[str]
    initiated_at: datetime
    authorized_at: Optional[datetime]
    held_at: Optional[datetime]
    released_at: Optional[datetime]
    refunded_at: Optional[datetime]
    failed_at: Optional[datetime]
    failure_reason: Optional[str]
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class PaymentDetailResponse(PaymentResponse):
    """Detailed payment response."""
    booking_status: Optional[str] = None
    customer_name: Optional[str] = None
    provider_name: Optional[str] = None
    service_name: Optional[str] = None
    escrow_status: Optional[str] = None
    transactions: List["PaymentTransactionResponse"] = []
    can_hold: bool = False
    can_release: bool = False
    can_refund: bool = False
    can_dispute: bool = False


class PaymentInitiateResponse(BaseModel):
    """Response for payment initiation."""
    payment_id: UUID
    booking_id: UUID
    amount: float
    status: PaymentStatus
    gateway_url: Optional[str] = None
    client_secret: Optional[str] = None
    requires_action: bool = False
    message: str


class PaymentReleaseRequest(BaseModel):
    """Schema for releasing a payment."""
    notes: Optional[str] = Field(None, max_length=500)
    release_reference: Optional[str] = Field(None, max_length=255)


class PaymentRefundRequest(BaseModel):
    """Schema for refunding a payment."""
    amount: Optional[float] = Field(None, ge=0, description="Full refund if not specified")
    reason: str = Field(..., max_length=500)
    notes: Optional[str] = Field(None, max_length=500)


class PaymentDisputeRequest(BaseModel):
    """Schema for disputing a payment."""
    reason: str = Field(..., max_length=500)
    description: str = Field(..., max_length=1000)
    evidence: Optional[List[str]] = Field(None, max_length=5)


class PaymentTransactionResponse(BaseModel):
    """Schema for payment transaction response."""
    id: UUID
    payment_id: UUID
    transaction_type: str
    status: str
    amount: Optional[float]
    gateway_transaction_id: Optional[str]
    error_message: Optional[str]
    initiated_at: datetime
    completed_at: Optional[datetime]

    model_config = ConfigDict(from_attributes=True)


# Forward references
PaymentDetailResponse.model_rebuild()
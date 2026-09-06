"""
Escrow schemas.
"""

from datetime import datetime
from typing import Optional
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict

from app.models.escrow_transaction import EscrowStatus


class EscrowResponse(BaseModel):
    """Schema for escrow response."""
    id: UUID
    payment_id: UUID
    booking_id: UUID
    amount: float
    status: EscrowStatus
    gateway_escrow_id: Optional[str]
    held_at: Optional[datetime]
    released_at: Optional[datetime]
    refunded_at: Optional[datetime]
    partial_refund_amount: Optional[float]
    notes: Optional[str]
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class EscrowReleaseResponse(BaseModel):
    """Schema for escrow release response."""
    escrow_id: UUID
    payment_id: UUID
    booking_id: UUID
    amount: float
    status: EscrowStatus
    released_at: datetime
    release_reference: Optional[str]
    message: str


class EscrowRefundResponse(BaseModel):
    """Schema for escrow refund response."""
    escrow_id: UUID
    payment_id: UUID
    booking_id: UUID
    amount: float
    refunded_amount: float
    status: EscrowStatus
    refunded_at: datetime
    refund_reference: Optional[str]
    message: str
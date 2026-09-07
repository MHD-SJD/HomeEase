from typing import Optional
from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.models.escrow import EscrowStatus


class EscrowHoldCreate(BaseModel):
    booking_id: str
    provider_id: str
    amount: float


class EscrowDisputeCreate(BaseModel):
    dispute_reason: str


class EscrowTransactionOut(BaseModel):
    id: str
    booking_id: str
    customer_id: str
    provider_id: str
    amount: float
    platform_fee: float
    provider_payout: float
    status: EscrowStatus
    dispute_reason: Optional[str] = None
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)

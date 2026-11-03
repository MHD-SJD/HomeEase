from pydantic import BaseModel, Field
from typing import Optional, List, Dict, Any


class ProviderVerifyRequest(BaseModel):
    status: str = Field(..., description="'Verified', 'Rejected', 'Suspended', 'Pending Verification'")
    notes: Optional[str] = None


class ComplaintResolveRequest(BaseModel):
    status: str = Field("Resolved", description="'Resolved', 'Refunded', 'Dismissed'")
    resolution_notes: Optional[str] = None


class AdminSettingsUpdate(BaseModel):
    commission_rate: Optional[float] = None
    platform_fee_fixed: Optional[float] = None
    escrow_holding_days: Optional[int] = None
    min_topup_amount: Optional[float] = None
    max_topup_amount: Optional[float] = None


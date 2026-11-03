from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime


class TopUpCreate(BaseModel):
    amount: float = Field(..., gt=0)
    payment_method: str = Field(..., description="e.g. 'Dialog eZ Cash', 'Mobile Reload', 'Bank Card', 'Bank Transfer (Slip Upload)'")
    bank_name: Optional[str] = None
    account_number: Optional[str] = None
    reference_number: Optional[str] = None
    slip_url: Optional[str] = None
    slip_file_name: Optional[str] = None
    notes: Optional[str] = None
    provider_id: Optional[str] = None


class TopUpApproval(BaseModel):
    approved_by: Optional[str] = "Admin"
    notes: Optional[str] = None


class TopUpRejection(BaseModel):
    reason: str = Field(..., min_length=2)


class PayoutRequestCreate(BaseModel):
    amount: float = Field(..., gt=0)
    bank_name: str
    account_number: str
    account_name: str
    branch: Optional[str] = "Main"
    notes: Optional[str] = None


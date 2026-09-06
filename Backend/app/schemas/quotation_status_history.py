"""
Quotation status history schemas.
"""

from datetime import datetime
from typing import Optional
from uuid import UUID

from pydantic import BaseModel, ConfigDict

from app.models.quotation import QuotationStatus


class QuotationStatusHistoryResponse(BaseModel):
    """Schema for quotation status history response."""
    id: UUID
    quotation_id: UUID
    status: QuotationStatus
    changed_by: Optional[UUID]
    notes: Optional[str]
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)
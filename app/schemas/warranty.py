from typing import Optional, List
from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.models.warranty import WarrantyStatus


class DigitalWarrantyCreate(BaseModel):
    booking_id: str
    household_address: str
    component_name: str
    provider_name: str
    cost: float
    warranty_months: int = 12


class DigitalWarrantyOut(BaseModel):
    id: str
    booking_id: str
    household_address: str
    component_name: str
    provider_name: str
    cost: float
    warranty_start: datetime
    warranty_end: datetime
    qr_code_token: str
    status: WarrantyStatus
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class MaintenanceHistoryRecord(BaseModel):
    id: str
    date: datetime
    service_title: str
    component_name: str
    provider_name: str
    cost: float
    has_warranty: bool
    warranty_end: Optional[datetime] = None
    qr_code_token: Optional[str] = None


class MaintenancePassportOut(BaseModel):
    household_address: str
    total_services_count: int
    total_spent: float
    active_warranties_count: int
    history: List[MaintenanceHistoryRecord]

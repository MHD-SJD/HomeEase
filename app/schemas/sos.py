from typing import Optional
from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.models.sos import SOSStatus


class SOSTriggerRequest(BaseModel):
    booking_id: Optional[str] = None
    latitude: float
    longitude: float


class SOSLogOut(BaseModel):
    id: str
    booking_id: Optional[str] = None
    triggered_by_user_id: str
    user_name: str
    latitude: float
    longitude: float
    status: SOSStatus
    admin_notes: Optional[str] = None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)

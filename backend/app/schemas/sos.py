from pydantic import BaseModel
from typing import Optional


class SosTriggerRequest(BaseModel):
    booking_id: str
    service_title: str
    provider_id: Optional[str] = None
    provider_name: str
    provider_phone: Optional[str] = None
    provider_category: Optional[str] = None
    customer_name: Optional[str] = None
    customer_phone: Optional[str] = None
    location_address: Optional[str] = "Colombo, Sri Lanka"
    gps_coordinates: Optional[str] = "6.9271° N, 79.8612° E"
    emergency_contacts_notified: Optional[str] = None


class SosResolveRequest(BaseModel):
    notes: Optional[str] = "Incident marked resolved by safety administrator"


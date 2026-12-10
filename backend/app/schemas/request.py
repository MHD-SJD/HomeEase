from pydantic import BaseModel
from typing import Optional
from datetime import date, datetime


class ServiceRequestCreate(BaseModel):
    category_id: Optional[str] = None
    title: str
    description: Optional[str] = None
    who_need: Optional[str] = None
    preferred_date: Optional[date] = None
    preferred_start_time: Optional[str] = None
    address_line: Optional[str] = "Colombo"
    city: Optional[str] = "Colombo"
    contact_number: Optional[str] = None
    additional_contact_number: Optional[str] = None
    contact_email: Optional[str] = None


class ServiceRequestUpdate(BaseModel):
    title: Optional[str] = None
    description: Optional[str] = None
    who_need: Optional[str] = None
    preferred_date: Optional[date] = None
    preferred_start_time: Optional[str] = None
    address_line: Optional[str] = None
    city: Optional[str] = None


class ServiceRequestResponse(BaseModel):
    id: str
    customer_id: str
    category_id: Optional[str] = None
    category_name: Optional[str] = None
    title: str
    description: Optional[str] = None
    who_need: Optional[str] = None
    preferred_date: Optional[str] = None
    preferred_start_time: Optional[str] = None
    address_line: Optional[str] = "Colombo"
    city: Optional[str] = "Colombo"
    contact_number: Optional[str] = None
    additional_contact_number: Optional[str] = None
    contact_email: Optional[str] = None
    status: str = "open"
    is_custom_category: Optional[bool] = False
    selected_provider_name: Optional[str] = None
    selected_at: Optional[datetime] = None
    created_at: Optional[datetime] = None


class QuotationCreate(BaseModel):
    price: float
    note: Optional[str] = None
    provider_name: Optional[str] = "Care Provider"
    provider_id: Optional[str] = None


class QuotationResponse(BaseModel):
    id: str
    request_id: str
    provider_id: Optional[str] = None
    provider_name: str
    provider_phone: Optional[str] = None
    provider_category: Optional[str] = None
    provider_avatar: Optional[str] = None
    price: float
    note: Optional[str] = None
    status: str = "pending"
    created_at: Optional[datetime] = None

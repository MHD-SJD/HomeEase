"""
Notification preference schemas.
"""

from typing import Optional
from uuid import UUID

from pydantic import BaseModel, Field, ConfigDict, field_validator


class NotificationPreferenceBase(BaseModel):
    """Base notification preference schema."""
    booking_updates: bool = True
    quotes: bool = True
    promotions: bool = False
    sos_alerts: bool = True
    warranty_reminders: bool = True
    payment_updates: bool = True
    email_notifications: bool = True
    sms_notifications: bool = True
    push_notifications: bool = True
    quiet_hours_start: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    quiet_hours_end: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")


class NotificationPreferenceUpdate(BaseModel):
    """Schema for updating notification preferences."""
    booking_updates: Optional[bool] = None
    quotes: Optional[bool] = None
    promotions: Optional[bool] = None
    sos_alerts: Optional[bool] = None
    warranty_reminders: Optional[bool] = None
    payment_updates: Optional[bool] = None
    email_notifications: Optional[bool] = None
    sms_notifications: Optional[bool] = None
    push_notifications: Optional[bool] = None
    quiet_hours_start: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    quiet_hours_end: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")


class NotificationPreferenceResponse(NotificationPreferenceBase):
    """Schema for notification preference response."""
    id: UUID
    customer_id: UUID
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)
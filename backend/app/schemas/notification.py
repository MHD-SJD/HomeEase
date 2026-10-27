from pydantic import BaseModel
from typing import Optional
from datetime import datetime


class NotificationResponse(BaseModel):
    id: str
    user_id: str
    title: str
    body: str
    type: str = "system"
    reference_id: Optional[str] = None
    is_read: bool = False
    created_at: Optional[datetime] = None


class UnreadCountResponse(BaseModel):
    unread_count: int

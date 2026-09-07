import uuid
from datetime import datetime
from sqlalchemy import Column, String, Boolean, DateTime, Text, ForeignKey
from app.core.database import Base


class InboxMessage(Base):
    __tablename__ = "inbox_messages"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    sender_name = Column(String(255), nullable=False)
    sender_role = Column(String(255), nullable=False)
    category = Column(String(100), nullable=False)
    message = Column(Text, nullable=False)
    display_time = Column(String(50), default="Just now")
    is_read = Column(Boolean, default=False)
    icon = Column(String(100), default="chat_bubble_outline_rounded")
    icon_bg = Column(String(20), default="#E8F8F8")
    icon_fg = Column(String(20), default="#2BAAAA")
    created_at = Column(DateTime, default=datetime.utcnow)

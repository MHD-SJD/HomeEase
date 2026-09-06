"""
Notification preference model.
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import String, Boolean, DateTime, ForeignKey, JSON
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func

from app.core.database import Base


class NotificationPreference(Base):
    """Notification preference model."""

    __tablename__ = "notification_preferences"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    customer_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("customers.id", ondelete="CASCADE"),
        nullable=False,
        unique=True,
        index=True
    )
    booking_updates: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    quotes: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    promotions: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False
    )
    sos_alerts: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    warranty_reminders: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    payment_updates: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    email_notifications: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    sms_notifications: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    push_notifications: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    quiet_hours_start: Mapped[Optional[str]] = mapped_column(
        String(5),
        nullable=True  # Format: HH:MM (24-hour)
    )
    quiet_hours_end: Mapped[Optional[str]] = mapped_column(
        String(5),
        nullable=True  # Format: HH:MM (24-hour)
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now()
    )

    # Relationships
    customer: Mapped["Customer"] = relationship(
        "Customer",
        back_populates="notification_preference"
    )

    def __repr__(self) -> str:
        return f"NotificationPreference(id={self.id}, customer_id={self.customer_id})"
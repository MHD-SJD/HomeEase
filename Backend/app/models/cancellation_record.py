"""
Cancellation record model.
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import String, DateTime, ForeignKey, Text, Boolean
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func

from app.core.database import Base


class CancellationRecord(Base):
    """Cancellation record model for tracking booking cancellations."""

    __tablename__ = "cancellation_records"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    booking_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("bookings.id", ondelete="CASCADE"),
        nullable=False,
        unique=True,
        index=True
    )
    cancelled_by: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        nullable=False,
        comment="User ID who cancelled"
    )
    cancelled_by_role: Mapped[str] = mapped_column(
        String(20),
        nullable=False,
        comment="Role of user who cancelled"
    )
    reason: Mapped[str] = mapped_column(
        Text,
        nullable=False
    )
    initiated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now()
    )
    confirmed_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    is_automatic: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False,
        comment="True if system-auto-cancelled"
    )
    refund_processed: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False
    )
    refund_amount: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True
    )
    notes: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now()
    )

    # Relationships
    booking: Mapped["Booking"] = relationship(
        "Booking",
        back_populates="cancellation_record"
    )

    def __repr__(self) -> str:
        return f"CancellationRecord(id={self.id}, booking_id={self.booking_id}, cancelled_by={self.cancelled_by})"
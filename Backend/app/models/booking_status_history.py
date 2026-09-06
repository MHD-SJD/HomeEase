"""
Booking status history model.
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import String, DateTime, ForeignKey, Text, Enum as SQLEnum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base
from app.models.booking import BookingStatus


class BookingStatusHistory(Base):
    """Booking status history model for audit trail."""

    __tablename__ = "booking_status_history"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    booking_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("bookings.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    status: Mapped[BookingStatus] = mapped_column(
        SQLEnum(BookingStatus),
        nullable=False
    )
    changed_by: Mapped[Optional[UUID]] = mapped_column(
        UUID(as_uuid=True),
        nullable=True,
        comment="User ID who changed the status"
    )
    changed_by_role: Mapped[Optional[str]] = mapped_column(
        String(20),
        nullable=True,
        comment="Role of the user who changed status"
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
        back_populates="status_history"
    )

    __table_args__ = (
        Index("ix_booking_status_history_booking", "booking_id"),
        Index("ix_booking_status_history_created", "created_at"),
    )

    def __repr__(self) -> str:
        return f"BookingStatusHistory(id={self.id}, booking_id={self.booking_id}, status={self.status})"
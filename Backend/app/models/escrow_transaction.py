"""
Escrow transaction model.
"""

import uuid
from datetime import datetime
from typing import Optional
from enum import Enum

from sqlalchemy import String, DateTime, ForeignKey, DECIMAL, Text, Enum as SQLEnum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class EscrowStatus(str, Enum):
    """Escrow status types."""
    PENDING = "PENDING"
    AUTHORIZED = "AUTHORIZED"
    HELD = "HELD"
    RELEASED = "RELEASED"
    REFUNDED = "REFUNDED"
    PARTIALLY_REFUNDED = "PARTIALLY_REFUNDED"


class EscrowTransaction(Base):
    """Escrow transaction model for holding funds."""

    __tablename__ = "escrow_transactions"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    payment_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("payments.id", ondelete="CASCADE"),
        nullable=False,
        unique=True,
        index=True
    )
    booking_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("bookings.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    amount: Mapped[float] = mapped_column(
        DECIMAL(10, 2),
        nullable=False
    )
    status: Mapped[EscrowStatus] = mapped_column(
        SQLEnum(EscrowStatus),
        nullable=False,
        default=EscrowStatus.PENDING
    )
    gateway_escrow_id: Mapped[Optional[str]] = mapped_column(
        String(255),
        nullable=True
    )
    held_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    released_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    refunded_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    partial_refund_amount: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True
    )
    release_reference: Mapped[Optional[str]] = mapped_column(
        String(255),
        nullable=True
    )
    refund_reference: Mapped[Optional[str]] = mapped_column(
        String(255),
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
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now()
    )

    # Relationships
    payment: Mapped["Payment"] = relationship(
        "Payment",
        back_populates="escrow_transactions"
    )
    booking: Mapped["Booking"] = relationship(
        "Booking",
        foreign_keys=[booking_id]
    )

    __table_args__ = (
        Index("ix_escrow_transactions_payment", "payment_id", unique=True),
        Index("ix_escrow_transactions_booking", "booking_id"),
        Index("ix_escrow_transactions_status", "status"),
    )

    def __repr__(self) -> str:
        return f"EscrowTransaction(id={self.id}, payment_id={self.payment_id}, amount={self.amount}, status={self.status})"

    @property
    def is_held(self) -> bool:
        """Check if funds are held."""
        return self.status == EscrowStatus.HELD

    @property
    def is_released(self) -> bool:
        """Check if funds are released."""
        return self.status == EscrowStatus.RELEASED

    @property
    def can_release(self) -> bool:
        """Check if funds can be released."""
        return self.status == EscrowStatus.HELD

    @property
    def can_refund(self) -> bool:
        """Check if funds can be refunded."""
        return self.status in [EscrowStatus.HELD, EscrowStatus.RELEASED]
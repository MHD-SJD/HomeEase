"""
Payment model for transaction management.
"""

import uuid
from datetime import datetime
from typing import Optional, List
from enum import Enum

from sqlalchemy import String, Boolean, DateTime, ForeignKey, DECIMAL, Integer, Text, Enum as SQLEnum, JSON
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class PaymentStatus(str, Enum):
    """Payment status types."""
    PENDING = "PENDING"
    AUTHORIZED = "AUTHORIZED"
    HELD = "HELD"
    RELEASED = "RELEASED"
    REFUNDED = "REFUNDED"
    FAILED = "FAILED"
    DISPUTED = "DISPUTED"
    CANCELLED = "CANCELLED"


class PaymentMethod(str, Enum):
    """Payment method types."""
    CREDIT_CARD = "CREDIT_CARD"
    DEBIT_CARD = "DEBIT_CARD"
    BANK_TRANSFER = "BANK_TRANSFER"
    DIGITAL_WALLET = "DIGITAL_WALLET"
    CASH = "CASH"
    OTHER = "OTHER"


class PaymentGateway(str, Enum):
    """Supported payment gateways."""
    STRIPE = "STRIPE"
    PAYHERE = "PAYHERE"
    IPAY = "IPAY"
    OTHER = "OTHER"


class Payment(Base):
    """Payment model for transaction management."""

    __tablename__ = "payments"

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
    customer_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("customers.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    provider_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_providers.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    amount: Mapped[float] = mapped_column(
        DECIMAL(10, 2),
        nullable=False
    )
    status: Mapped[PaymentStatus] = mapped_column(
        SQLEnum(PaymentStatus),
        nullable=False,
        default=PaymentStatus.PENDING
    )
    payment_method: Mapped[PaymentMethod] = mapped_column(
        SQLEnum(PaymentMethod),
        nullable=False,
        default=PaymentMethod.OTHER
    )
    payment_gateway: Mapped[PaymentGateway] = mapped_column(
        SQLEnum(PaymentGateway),
        nullable=False,
        default=PaymentGateway.OTHER
    )
    gateway_transaction_id: Mapped[Optional[str]] = mapped_column(
        String(255),
        nullable=True,
        index=True
    )
    gateway_customer_id: Mapped[Optional[str]] = mapped_column(
        String(255),
        nullable=True
    )
    idempotency_key: Mapped[Optional[str]] = mapped_column(
        String(255),
        nullable=True,
        unique=True,
        index=True
    )
    initiated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now()
    )
    authorized_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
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
    failed_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    failure_reason: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    refund_reason: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    metadata: Mapped[Optional[dict]] = mapped_column(
        JSON,
        nullable=True,
        default={}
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
    booking: Mapped["Booking"] = relationship(
        "Booking",
        back_populates="payments"
    )
    customer: Mapped["Customer"] = relationship(
        "Customer",
        foreign_keys=[customer_id]
    )
    provider: Mapped["ServiceProvider"] = relationship(
        "ServiceProvider",
        foreign_keys=[provider_id]
    )
    escrow_transactions: Mapped[List["EscrowTransaction"]] = relationship(
        "EscrowTransaction",
        back_populates="payment",
        cascade="all, delete-orphan"
    )
    transactions: Mapped[List["PaymentTransaction"]] = relationship(
        "PaymentTransaction",
        back_populates="payment",
        cascade="all, delete-orphan"
    )

    __table_args__ = (
        Index("ix_payments_booking", "booking_id", unique=True),
        Index("ix_payments_customer_status", "customer_id", "status"),
        Index("ix_payments_provider_status", "provider_id", "status"),
        Index("ix_payments_gateway_transaction", "gateway_transaction_id"),
        Index("ix_payments_status", "status"),
    )

    def __repr__(self) -> str:
        return f"Payment(id={self.id}, booking_id={self.booking_id}, amount={self.amount}, status={self.status})"

    @property
    def is_successful(self) -> bool:
        """Check if payment is successful."""
        return self.status in [PaymentStatus.RELEASED, PaymentStatus.HELD]

    @property
    def is_completed(self) -> bool:
        """Check if payment process is complete."""
        return self.status in [PaymentStatus.RELEASED, PaymentStatus.REFUNDED, PaymentStatus.FAILED]

    @property
    def can_hold(self) -> bool:
        """Check if payment can be held in escrow."""
        return self.status == PaymentStatus.AUTHORIZED

    @property
    def can_release(self) -> bool:
        """Check if payment can be released."""
        return self.status == PaymentStatus.HELD

    @property
    def can_refund(self) -> bool:
        """Check if payment can be refunded."""
        return self.status in [PaymentStatus.HELD, PaymentStatus.RELEASED]

    @property
    def can_dispute(self) -> bool:
        """Check if payment can be disputed."""
        return self.status in [PaymentStatus.HELD, PaymentStatus.RELEASED]

    @property
    def display_amount(self) -> str:
        """Get formatted amount."""
        return f"Rs. {self.amount:,.2f}"
"""
Payment transaction model for detailed transaction records.
"""

import uuid
from datetime import datetime
from typing import Optional
from enum import Enum

from sqlalchemy import String, DateTime, ForeignKey, DECIMAL, Text, Enum as SQLEnum, JSON
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class TransactionType(str, Enum):
    """Transaction type enum."""
    AUTHORIZATION = "AUTHORIZATION"
    CAPTURE = "CAPTURE"
    RELEASE = "RELEASE"
    REFUND = "REFUND"
    PARTIAL_REFUND = "PARTIAL_REFUND"
    VOID = "VOID"
    FAILURE = "FAILURE"


class TransactionStatus(str, Enum):
    """Transaction status enum."""
    PENDING = "PENDING"
    SUCCESS = "SUCCESS"
    FAILED = "FAILED"
    PENDING_REVIEW = "PENDING_REVIEW"


class PaymentTransaction(Base):
    """Payment transaction model for detailed transaction records."""

    __tablename__ = "payment_transactions"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    payment_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("payments.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    transaction_type: Mapped[TransactionType] = mapped_column(
        SQLEnum(TransactionType),
        nullable=False
    )
    status: Mapped[TransactionStatus] = mapped_column(
        SQLEnum(TransactionStatus),
        nullable=False,
        default=TransactionStatus.PENDING
    )
    amount: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True
    )
    gateway_transaction_id: Mapped[Optional[str]] = mapped_column(
        String(255),
        nullable=True
    )
    gateway_response: Mapped[Optional[dict]] = mapped_column(
        JSON,
        nullable=True
    )
    error_message: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    metadata: Mapped[Optional[dict]] = mapped_column(
        JSON,
        nullable=True,
        default={}
    )
    initiated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now()
    )
    completed_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now()
    )

    # Relationships
    payment: Mapped["Payment"] = relationship(
        "Payment",
        back_populates="transactions"
    )

    __table_args__ = (
        Index("ix_payment_transactions_payment", "payment_id"),
        Index("ix_payment_transactions_gateway", "gateway_transaction_id"),
        Index("ix_payment_transactions_type", "transaction_type"),
        Index("ix_payment_transactions_status", "status"),
    )

    def __repr__(self) -> str:
        return f"PaymentTransaction(id={self.id}, payment_id={self.payment_id}, type={self.transaction_type}, status={self.status})"
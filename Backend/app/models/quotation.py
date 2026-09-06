"""
Quotation model for reverse marketplace.
"""

import uuid
from datetime import datetime
from typing import Optional, List
from enum import Enum

from sqlalchemy import String, Boolean, DateTime, ForeignKey, DECIMAL, Integer, Text, Enum as SQLEnum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class QuotationStatus(str, Enum):
    """Quotation status types."""
    DRAFT = "DRAFT"
    SUBMITTED = "SUBMITTED"
    ACCEPTED = "ACCEPTED"
    REJECTED = "REJECTED"
    EXPIRED = "EXPIRED"
    WITHDRAWN = "WITHDRAWN"


class Quotation(Base):
    """Quotation model for provider quotes on service requests."""

    __tablename__ = "quotations"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    request_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_requests.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    provider_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_providers.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    price: Mapped[float] = mapped_column(
        DECIMAL(10, 2),
        nullable=False
    )
    message: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    estimated_duration: Mapped[Optional[int]] = mapped_column(
        Integer,
        nullable=True,
        comment="Estimated duration in minutes"
    )
    status: Mapped[QuotationStatus] = mapped_column(
        SQLEnum(QuotationStatus),
        nullable=False,
        default=QuotationStatus.DRAFT
    )
    is_private: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True,
        comment="True = only customer can see this quote, providers cannot see competitor prices"
    )
    accepted_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    rejected_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    expires_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    withdrawn_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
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
    service_request: Mapped["ServiceRequest"] = relationship(
        "ServiceRequest",
        back_populates="quotations"
    )
    provider: Mapped["ServiceProvider"] = relationship(
        "ServiceProvider",
        back_populates="quotations"
    )
    status_history: Mapped[List["QuotationStatusHistory"]] = relationship(
        "QuotationStatusHistory",
        back_populates="quotation",
        cascade="all, delete-orphan"
    )
    booking: Mapped[Optional["Booking"]] = relationship(
        "Booking",
        back_populates="quotation",
        uselist=False
    )

    __table_args__ = (
        Index("ix_quotations_request_provider", "request_id", "provider_id", unique=True),
        Index("ix_quotations_status", "status"),
        Index("ix_quotations_expires_at", "expires_at"),
        Index("ix_quotations_request_status", "request_id", "status"),
    )

    def __repr__(self) -> str:
        return f"Quotation(id={self.id}, request_id={self.request_id}, provider_id={self.provider_id}, price={self.price})"

    @property
    def is_active(self) -> bool:
        """Check if quotation is active (submitted and not expired)."""
        return self.status == QuotationStatus.SUBMITTED and not self.is_expired

    @property
    def is_expired(self) -> bool:
        """Check if quotation has expired."""
        if not self.expires_at:
            return False
        return datetime.utcnow() > self.expires_at

    @property
    def can_accept(self) -> bool:
        """Check if quotation can be accepted."""
        return self.status == QuotationStatus.SUBMITTED and not self.is_expired

    @property
    def can_withdraw(self) -> bool:
        """Check if quotation can be withdrawn."""
        return self.status in [QuotationStatus.DRAFT, QuotationStatus.SUBMITTED]

    @property
    def display_price(self) -> str:
        """Get formatted price."""
        return f"Rs. {self.price:,.2f}"
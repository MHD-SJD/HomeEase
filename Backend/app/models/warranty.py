"""
Warranty model for digital warranties.
"""

import uuid
from datetime import datetime, timedelta
from typing import Optional

from sqlalchemy import String, Boolean, DateTime, ForeignKey, DECIMAL, Integer, Text, Enum as SQLEnum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class WarrantyStatus(str, Enum):
    """Warranty status types."""
    ACTIVE = "ACTIVE"
    EXPIRED = "EXPIRED"
    CLAIMED = "CLAIMED"
    VOIDED = "VOIDED"


class Warranty(Base):
    """Warranty model for digital warranties."""

    __tablename__ = "warranties"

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
    service_description: Mapped[str] = mapped_column(
        Text,
        nullable=False
    )
    parts_replaced: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    start_date: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False,
        server_default=func.now()
    )
    expiry_date: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False
    )
    terms: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    qr_code_identifier: Mapped[str] = mapped_column(
        String(100),
        nullable=False,
        unique=True,
        index=True
    )
    status: Mapped[WarrantyStatus] = mapped_column(
        SQLEnum(WarrantyStatus),
        nullable=False,
        default=WarrantyStatus.ACTIVE
    )
    claimed_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    voided_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    voided_reason: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    warranty_duration_days: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        default=90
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
        back_populates="warranty"
    )
    customer: Mapped["Customer"] = relationship(
        "Customer",
        foreign_keys=[customer_id]
    )
    provider: Mapped["ServiceProvider"] = relationship(
        "ServiceProvider",
        foreign_keys=[provider_id]
    )
    maintenance_records: Mapped[List["MaintenanceRecord"]] = relationship(
        "MaintenanceRecord",
        back_populates="warranty"
    )

    __table_args__ = (
        Index("ix_warranties_customer", "customer_id"),
        Index("ix_warranties_provider", "provider_id"),
        Index("ix_warranties_status", "status"),
        Index("ix_warranties_expiry", "expiry_date"),
        Index("ix_warranties_qr", "qr_code_identifier", unique=True),
    )

    def __repr__(self) -> str:
        return f"Warranty(id={self.id}, booking_id={self.booking_id}, status={self.status})"

    @property
    def is_active(self) -> bool:
        """Check if warranty is active."""
        return self.status == WarrantyStatus.ACTIVE and self.expiry_date > datetime.utcnow()

    @property
    def is_expired(self) -> bool:
        """Check if warranty has expired."""
        return self.expiry_date <= datetime.utcnow()

    @property
    def days_remaining(self) -> int:
        """Get days remaining until expiry."""
        if self.is_expired:
            return 0
        delta = self.expiry_date - datetime.utcnow()
        return max(0, delta.days)

    @property
    def qr_data(self) -> dict:
        """Get QR code data."""
        return {
            "warranty_id": str(self.id),
            "qr_code": self.qr_code_identifier,
            "booking_id": str(self.booking_id),
            "customer_id": str(self.customer_id),
            "provider_id": str(self.provider_id),
            "service": self.service_description,
            "expiry_date": self.expiry_date.isoformat(),
            "verification_url": f"/api/v1/warranties/verify/{self.qr_code_identifier}"
        }
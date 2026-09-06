"""
Customer address model.
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import String, Boolean, DateTime, ForeignKey, Text, DECIMAL, Integer
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class CustomerAddress(Base):
    """Customer address model."""

    __tablename__ = "customer_addresses"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    customer_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("customers.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    address_line1: Mapped[str] = mapped_column(
        String(255),
        nullable=False
    )
    address_line2: Mapped[Optional[str]] = mapped_column(
        String(255),
        nullable=True
    )
    city: Mapped[str] = mapped_column(
        String(100),
        nullable=False
    )
    district: Mapped[Optional[str]] = mapped_column(
        String(100),
        nullable=True
    )
    state: Mapped[Optional[str]] = mapped_column(
        String(100),
        nullable=True
    )
    postal_code: Mapped[Optional[str]] = mapped_column(
        String(20),
        nullable=True
    )
    country: Mapped[str] = mapped_column(
        String(100),
        nullable=False,
        default="Sri Lanka"
    )
    latitude: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 8),
        nullable=True
    )
    longitude: Mapped[Optional[float]] = mapped_column(
        DECIMAL(11, 8),
        nullable=True
    )
    place_id: Mapped[Optional[str]] = mapped_column(
        String(255),
        nullable=True
    )
    formatted_address: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    geocoding_accuracy: Mapped[Optional[str]] = mapped_column(
        String(50),
        nullable=True
    )
    address_type: Mapped[str] = mapped_column(
        String(50),
        nullable=False,
        default="HOME"  # HOME, WORK, OTHER
    )
    is_default: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False
    )
    is_active: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    label: Mapped[Optional[str]] = mapped_column(
        String(50),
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
    customer: Mapped["Customer"] = relationship(
        "Customer",
        back_populates="addresses"
    )

    __table_args__ = (
        Index("ix_customer_addresses_location", "latitude", "longitude"),
        Index("ix_customer_addresses_customer_default", "customer_id", "is_default"),
    )

    def __repr__(self) -> str:
        return f"CustomerAddress(id={self.id}, customer_id={self.customer_id}, is_default={self.is_default})"

    @property
    def full_address(self) -> str:
        """Get formatted full address."""
        parts = [self.address_line1]
        if self.address_line2:
            parts.append(self.address_line2)
        parts.append(self.city)
        if self.district:
            parts.append(self.district)
        if self.postal_code:
            parts.append(self.postal_code)
        parts.append(self.country)
        return ", ".join(parts)

    @property
    def short_address(self) -> str:
        """Get short address for display."""
        parts = [self.address_line1.split(",")[0] if "," in self.address_line1 else self.address_line1]
        parts.append(self.city)
        return ", ".join(parts)

    @property
    def has_coordinates(self) -> bool:
        """Check if address has coordinates."""
        return self.latitude is not None and self.longitude is not None
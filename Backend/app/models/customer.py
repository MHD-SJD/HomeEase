"""
Customer model for customer-specific data.
"""

import uuid
from datetime import datetime
from typing import Optional, List

from sqlalchemy import String, Boolean, DateTime, JSON, ForeignKey, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func

from app.core.database import Base


class Customer(Base):
    """Customer model extending User."""

    __tablename__ = "customers"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    user_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        unique=True,
        index=True
    )
    profile_image: Mapped[Optional[str]] = mapped_column(
        String(500),
        nullable=True
    )
    date_of_birth: Mapped[Optional[datetime]] = mapped_column(
        DateTime,
        nullable=True
    )
    preferred_language: Mapped[str] = mapped_column(
        String(10),
        nullable=False,
        default="en"
    )
    timezone: Mapped[str] = mapped_column(
        String(50),
        nullable=False,
        default="Asia/Colombo"
    )
    bio: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    profile_completed: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False
    )

    last_latitude: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 8),
        nullable=True
    )
    last_longitude: Mapped[Optional[float]] = mapped_column(
        DECIMAL(11, 8),
        nullable=True
    )
    last_location_updated: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    saved_home_location_lat: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 8),
        nullable=True
    )
    saved_home_location_lng: Mapped[Optional[float]] = mapped_column(
        DECIMAL(11, 8),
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
    user: Mapped["User"] = relationship(
        "User",
        back_populates="customer"
    )
    addresses: Mapped[List["CustomerAddress"]] = relationship(
        "CustomerAddress",
        back_populates="customer",
        cascade="all, delete-orphan"
    )
    emergency_contacts: Mapped[List["EmergencyContact"]] = relationship(
        "EmergencyContact",
        back_populates="customer",
        cascade="all, delete-orphan"
    )
    notification_preference: Mapped[Optional["NotificationPreference"]] = relationship(
        "NotificationPreference",
        back_populates="customer",
        cascade="all, delete-orphan",
        uselist=False
    )

    def __repr__(self) -> str:
        return f"Customer(id={self.id}, user_id={self.user_id})"

    @property
    def display_name(self) -> str:
        """Get customer's display name from user."""
        return self.user.full_name if self.user else "Unknown"

    @property
    def email(self) -> Optional[str]:
        """Get customer's email from user."""
        return self.user.email if self.user else None

    @property
    def phone(self) -> Optional[str]:
        """Get customer's phone from user."""
        return self.user.phone if self.user else None

    @property
    def default_address(self) -> Optional["CustomerAddress"]:
        """Get customer's default address."""
        if self.addresses:
            default = next((a for a in self.addresses if a.is_default), None)
            return default or self.addresses[0] if self.addresses else None
        return None

    @property
    def primary_emergency_contact(self) -> Optional["EmergencyContact"]:
        """Get customer's primary emergency contact."""
        if self.emergency_contacts:
            primary = next((c for c in self.emergency_contacts if c.is_primary), None)
            return primary or self.emergency_contacts[0] if self.emergency_contacts else None
        return None

    @property
    def is_profile_complete(self) -> bool:
        """Check if customer profile is complete."""
        required_fields = [
            self.user.full_name,
            self.user.email or self.user.phone,
        ]
        return all(required_fields) and self.profile_completed
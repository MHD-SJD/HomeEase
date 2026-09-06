"""
Service provider model.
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


class VerificationStatus(str, Enum):
    """Provider verification status."""
    PENDING = "PENDING"
    UNDER_REVIEW = "UNDER_REVIEW"
    VERIFIED = "VERIFIED"
    REJECTED = "REJECTED"
    SUSPENDED = "SUSPENDED"


class ServiceProvider(Base):
    """Service provider model extending User."""

    __tablename__ = "service_providers"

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
    company_name: Mapped[Optional[str]] = mapped_column(
        String(100),
        nullable=True
    )
    description: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    profile_image: Mapped[Optional[str]] = mapped_column(
        String(500),
        nullable=True
    )
    experience_years: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        default=0
    )
    rating_avg: Mapped[float] = mapped_column(
        DECIMAL(3, 2),
        nullable=False,
        default=0.00
    )
    rating_count: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        default=0
    )
    jobs_completed: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        default=0
    )
    verification_status: Mapped[VerificationStatus] = mapped_column(
        SQLEnum(VerificationStatus),
        nullable=False,
        default=VerificationStatus.PENDING
    )
    verified_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    verified_by: Mapped[Optional[UUID]] = mapped_column(
        UUID(as_uuid=True),
        nullable=True
    )
    rejection_reason: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    is_available: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    hourly_rate: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True
    )
    service_area_radius: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        default=10,
        comment="Service radius in kilometers"
    )
    service_latitude: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 8),
        nullable=True
    )
    service_longitude: Mapped[Optional[float]] = mapped_column(
        DECIMAL(11, 8),
        nullable=True
    )
    service_address: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    response_time_avg: Mapped[Optional[int]] = mapped_column(
        Integer,
        nullable=True,
        comment="Average response time in minutes"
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
        back_populates="provider"
    )
    caregiver: Mapped[Optional["Caregiver"]] = relationship(
        "Caregiver",
        back_populates="provider",
        uselist=False,
        cascade="all, delete-orphan"
    )
    provider_services: Mapped[List["ProviderService"]] = relationship(
        "ProviderService",
        back_populates="provider",
        cascade="all, delete-orphan"
    )
    availability: Mapped[List["ProviderAvailability"]] = relationship(
        "ProviderAvailability",
        back_populates="provider",
        cascade="all, delete-orphan"
    )
    documents: Mapped[List["ProviderDocument"]] = relationship(
        "ProviderDocument",
        back_populates="provider",
        cascade="all, delete-orphan"
    )
    locations: Mapped[List["ProviderLocation"]] = relationship(
        "ProviderLocation",
        back_populates="provider",
        cascade="all, delete-orphan"
    )

    __table_args__ = (
        Index("ix_providers_verification_status", "verification_status"),
        Index("ix_providers_rating", "rating_avg", "rating_count"),
        Index("ix_providers_availability", "is_available", "verification_status"),
    )

    def __repr__(self) -> str:
        return f"ServiceProvider(id={self.id}, user_id={self.user_id}, status={self.verification_status})"

    @property
    def display_name(self) -> str:
        """Get provider's display name."""
        return self.company_name or self.user.full_name if self.user else "Unknown"

    @property
    def email(self) -> Optional[str]:
        """Get provider's email."""
        return self.user.email if self.user else None

    @property
    def phone(self) -> Optional[str]:
        """Get provider's phone."""
        return self.user.phone if self.user else None

    @property
    def is_verified(self) -> bool:
        """Check if provider is verified."""
        return self.verification_status == VerificationStatus.VERIFIED

    @property
    def is_suspended(self) -> bool:
        """Check if provider is suspended."""
        return self.verification_status == VerificationStatus.SUSPENDED

    @property
    def is_eligible(self) -> bool:
        """Check if provider is eligible for bookings."""
        return (
            self.is_verified and
            self.is_available and
            not self.is_suspended and
            self.user.is_active
        )

    @property
    def completion_rate(self) -> float:
        """Calculate completion rate."""
        if self.jobs_completed == 0:
            return 0.0
        # This would need total jobs count - for now, return 100% if any completed
        return 100.0 if self.jobs_completed > 0 else 0.0
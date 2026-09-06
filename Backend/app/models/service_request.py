"""
Service request model for customer requests.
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


class RequestUrgency(str, Enum):
    """Request urgency levels."""
    LOW = "LOW"
    MEDIUM = "MEDIUM"
    HIGH = "HIGH"
    EMERGENCY = "EMERGENCY"


class RequestStatus(str, Enum):
    """Request status types."""
    DRAFT = "DRAFT"
    PUBLISHED = "PUBLISHED"
    QUOTING = "QUOTING"  # Providers are submitting quotations
    ACCEPTED = "ACCEPTED"  # Customer accepted a quotation
    BOOKED = "BOOKED"  # Booking created from this request
    EXPIRED = "EXPIRED"
    CANCELLED = "CANCELLED"


class ServiceRequest(Base):
    """Service request model."""

    __tablename__ = "service_requests"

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
    service_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("services.id", ondelete="RESTRICT"),
        nullable=False,
        index=True
    )
    description: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    location_lat: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 8),
        nullable=True
    )
    location_lng: Mapped[Optional[float]] = mapped_column(
        DECIMAL(11, 8),
        nullable=True
    )
    address: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    preferred_date: Mapped[Optional[datetime]] = mapped_column(
        DateTime,
        nullable=True
    )
    preferred_time: Mapped[Optional[str]] = mapped_column(
        String(10),
        nullable=True,
        comment="HH:MM format"
    )
    duration_estimate: Mapped[Optional[int]] = mapped_column(
        Integer,
        nullable=True,
        comment="Estimated duration in minutes"
    )
    urgency: Mapped[RequestUrgency] = mapped_column(
        SQLEnum(RequestUrgency),
        nullable=False,
        default=RequestUrgency.MEDIUM
    )
    estimated_budget: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True
    )
    status: Mapped[RequestStatus] = mapped_column(
        SQLEnum(RequestStatus),
        nullable=False,
        default=RequestStatus.DRAFT
    )
    published_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    expires_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    accepted_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    cancelled_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    cancellation_reason: Mapped[Optional[str]] = mapped_column(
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
    customer: Mapped["Customer"] = relationship(
        "Customer",
        back_populates="service_requests"
    )
    service: Mapped["Service"] = relationship(
        "Service",
        back_populates="service_requests"
    )
    images: Mapped[List["RequestImage"]] = relationship(
        "RequestImage",
        back_populates="request",
        cascade="all, delete-orphan"
    )
    quotations: Mapped[List["Quotation"]] = relationship(
        "Quotation",
        back_populates="service_request",
        cascade="all, delete-orphan"
    )
    booking: Mapped[Optional["Booking"]] = relationship(
        "Booking",
        back_populates="service_request",
        uselist=False
    )

    __table_args__ = (
        Index("ix_service_requests_customer_status", "customer_id", "status"),
        Index("ix_service_requests_service_status", "service_id", "status"),
        Index("ix_service_requests_status_published", "status", "published_at"),
        Index("ix_service_requests_location", "location_lat", "location_lng"),
    )

    def __repr__(self) -> str:
        return f"ServiceRequest(id={self.id}, customer_id={self.customer_id}, status={self.status})"

    @property
    def is_active(self) -> bool:
        """Check if request is active (published, quoting, or accepted)."""
        return self.status in [RequestStatus.PUBLISHED, RequestStatus.QUOTING, RequestStatus.ACCEPTED]

    @property
    def is_editable(self) -> bool:
        """Check if request can be edited."""
        return self.status == RequestStatus.DRAFT

    @property
    def can_accept_quotation(self) -> bool:
        """Check if request can accept a quotation."""
        return self.status in [RequestStatus.PUBLISHED, RequestStatus.QUOTING]

    @property
    def can_cancel(self) -> bool:
        """Check if request can be cancelled."""
        return self.status not in [RequestStatus.BOOKED, RequestStatus.EXPIRED, RequestStatus.CANCELLED]

    @property
    def is_expired(self) -> bool:
        """Check if request has expired."""
        if not self.expires_at:
            return False
        return datetime.utcnow() > self.expires_at
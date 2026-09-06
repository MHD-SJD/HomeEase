"""
Booking model for service bookings.
"""

import uuid
from datetime import datetime
from typing import Optional, List
from enum import Enum

from sqlalchemy import String, Boolean, DateTime, ForeignKey, DECIMAL, Integer, Text, Enum as SQLEnum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index, CheckConstraint

from app.core.database import Base


class BookingStatus(str, Enum):
    """Booking status types with controlled transitions."""
    PENDING_PROVIDER_ACCEPTANCE = "PENDING_PROVIDER_ACCEPTANCE"
    CONFIRMED = "CONFIRMED"
    PROVIDER_ON_THE_WAY = "PROVIDER_ON_THE_WAY"
    PROVIDER_ARRIVED = "PROVIDER_ARRIVED"
    SERVICE_IN_PROGRESS = "SERVICE_IN_PROGRESS"
    SERVICE_COMPLETED = "SERVICE_COMPLETED"
    CUSTOMER_CONFIRMED = "CUSTOMER_CONFIRMED"
    CANCELLED = "CANCELLED"
    REASSIGNMENT_IN_PROGRESS = "REASSIGNMENT_IN_PROGRESS"
    DISPUTED = "DISPUTED"


class BookingType(str, Enum):
    """Booking type enum."""
    DIRECT_SELECTION = "DIRECT_SELECTION"
    QUICK_BOOKING = "QUICK_BOOKING"
    REVERSE_BIDDING = "REVERSE_BIDDING"


class Booking(Base):
    """Booking model for service bookings."""

    __tablename__ = "bookings"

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
    provider_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_providers.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    service_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("services.id", ondelete="RESTRICT"),
        nullable=False,
        index=True
    )
    service_request_id: Mapped[Optional[UUID]] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_requests.id", ondelete="SET NULL"),
        nullable=True,
        index=True
    )
    quotation_id: Mapped[Optional[UUID]] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("quotations.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
        unique=True
    )
    booking_type: Mapped[BookingType] = mapped_column(
        SQLEnum(BookingType),
        nullable=False,
        default=BookingType.DIRECT_SELECTION
    )
    scheduled_date: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False
    )
    scheduled_time: Mapped[str] = mapped_column(
        String(10),
        nullable=False,
        comment="HH:MM format"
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
    agreed_price: Mapped[float] = mapped_column(
        DECIMAL(10, 2),
        nullable=False
    )
    status: Mapped[BookingStatus] = mapped_column(
        SQLEnum(BookingStatus),
        nullable=False,
        default=BookingStatus.PENDING_PROVIDER_ACCEPTANCE
    )
    customer_notes: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    provider_notes: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    started_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    completed_at: Mapped[Optional[datetime]] = mapped_column(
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
    cancelled_by: Mapped[Optional[UUID]] = mapped_column(
        UUID(as_uuid=True),
        nullable=True
    )
    confirmed_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    customer_confirmed_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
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
        back_populates="bookings"
    )
    provider: Mapped["ServiceProvider"] = relationship(
        "ServiceProvider",
        back_populates="bookings"
    )
    service: Mapped["Service"] = relationship(
        "Service",
        back_populates="bookings"
    )
    service_request: Mapped[Optional["ServiceRequest"]] = relationship(
        "ServiceRequest",
        back_populates="booking"
    )
    quotation: Mapped[Optional["Quotation"]] = relationship(
        "Quotation",
        back_populates="booking"
    )
    status_history: Mapped[List["BookingStatusHistory"]] = relationship(
        "BookingStatusHistory",
        back_populates="booking",
        cascade="all, delete-orphan"
    )
    cancellation_record: Mapped[Optional["CancellationRecord"]] = relationship(
        "CancellationRecord",
        back_populates="booking",
        cascade="all, delete-orphan",
        uselist=False
    )
    payments: Mapped[List["Payment"]] = relationship(
        "Payment",
        back_populates="booking",
        cascade="all, delete-orphan"
    )
    conversation: Mapped[Optional["Conversation"]] = relationship(
        "Conversation",
        back_populates="booking",
        uselist=False
    )
    review: Mapped[Optional["Review"]] = relationship(
        "Review",
        back_populates="booking",
        uselist=False
    )
    complaint: Mapped[Optional["Complaint"]] = relationship(
        "Complaint",
        back_populates="booking",
        uselist=False
    )
    warranty: Mapped[Optional["Warranty"]] = relationship(
        "Warranty",
        back_populates="booking",
        uselist=False
    )
    maintenance_record: Mapped[Optional["MaintenanceRecord"]] = relationship(
        "MaintenanceRecord",
        back_populates="booking",
        uselist=False
    )
    sos_incidents: Mapped[List["SOSIncident"]] = relationship(
        "SOSIncident",
        back_populates="booking"
    )
    reassignment_attempts: Mapped[List["ReassignmentAttempt"]] = relationship(
        "ReassignmentAttempt",
        back_populates="booking"
    )

    __table_args__ = (
        Index("ix_bookings_customer_status", "customer_id", "status"),
        Index("ix_bookings_provider_status", "provider_id", "status"),
        Index("ix_bookings_service", "service_id"),
        Index("ix_bookings_scheduled_date", "scheduled_date"),
        Index("ix_bookings_status", "status"),
        CheckConstraint(
            "scheduled_date >= CURRENT_DATE",
            name="ck_bookings_scheduled_date_not_past"
        ),
    )

    def __repr__(self) -> str:
        return f"Booking(id={self.id}, customer_id={self.customer_id}, provider_id={self.provider_id}, status={self.status})"

    @property
    def is_active(self) -> bool:
        """Check if booking is active."""
        return self.status not in [
            BookingStatus.CANCELLED,
            BookingStatus.CUSTOMER_CONFIRMED
        ]

    @property
    def is_cancellable(self) -> bool:
        """Check if booking can be cancelled."""
        return self.status in [
            BookingStatus.PENDING_PROVIDER_ACCEPTANCE,
            BookingStatus.CONFIRMED,
            BookingStatus.PROVIDER_ON_THE_WAY,
            BookingStatus.PROVIDER_ARRIVED,
        ]

    @property
    def is_acceptance_pending(self) -> bool:
        """Check if booking is pending provider acceptance."""
        return self.status == BookingStatus.PENDING_PROVIDER_ACCEPTANCE

    @property
    def is_in_progress(self) -> bool:
        """Check if service is in progress."""
        return self.status in [
            BookingStatus.CONFIRMED,
            BookingStatus.PROVIDER_ON_THE_WAY,
            BookingStatus.PROVIDER_ARRIVED,
            BookingStatus.SERVICE_IN_PROGRESS,
        ]

    @property
    def is_completed(self) -> bool:
        """Check if booking is completed."""
        return self.status in [
            BookingStatus.SERVICE_COMPLETED,
            BookingStatus.CUSTOMER_CONFIRMED,
        ]

    @property
    def can_start_service(self) -> bool:
        """Check if service can be started."""
        return self.status in [
            BookingStatus.CONFIRMED,
            BookingStatus.PROVIDER_ON_THE_WAY,
            BookingStatus.PROVIDER_ARRIVED,
        ]

    @property
    def can_complete_service(self) -> bool:
        """Check if service can be marked as completed."""
        return self.status == BookingStatus.SERVICE_IN_PROGRESS

    @property
    def can_confirm_completion(self) -> bool:
        """Check if customer can confirm completion."""
        return self.status == BookingStatus.SERVICE_COMPLETED

    @property
    def can_update_status(self) -> List[BookingStatus]:
        """Get allowed next statuses based on current status."""
        transitions = {
            BookingStatus.PENDING_PROVIDER_ACCEPTANCE: [
                BookingStatus.CONFIRMED,
                BookingStatus.CANCELLED,
            ],
            BookingStatus.CONFIRMED: [
                BookingStatus.PROVIDER_ON_THE_WAY,
                BookingStatus.CANCELLED,
                BookingStatus.REASSIGNMENT_IN_PROGRESS,
            ],
            BookingStatus.PROVIDER_ON_THE_WAY: [
                BookingStatus.PROVIDER_ARRIVED,
                BookingStatus.CANCELLED,
            ],
            BookingStatus.PROVIDER_ARRIVED: [
                BookingStatus.SERVICE_IN_PROGRESS,
                BookingStatus.CANCELLED,
            ],
            BookingStatus.SERVICE_IN_PROGRESS: [
                BookingStatus.SERVICE_COMPLETED,
                BookingStatus.CANCELLED,
            ],
            BookingStatus.SERVICE_COMPLETED: [
                BookingStatus.CUSTOMER_CONFIRMED,
                BookingStatus.DISPUTED,
            ],
            BookingStatus.CUSTOMER_CONFIRMED: [],
            BookingStatus.CANCELLED: [],
            BookingStatus.REASSIGNMENT_IN_PROGRESS: [
                BookingStatus.CONFIRMED,
                BookingStatus.CANCELLED,
            ],
            BookingStatus.DISPUTED: [
                BookingStatus.CUSTOMER_CONFIRMED,
                BookingStatus.CANCELLED,
            ],
        }
        return transitions.get(self.status, [])
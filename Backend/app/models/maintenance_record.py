"""
Maintenance record model for service history.
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import String, Boolean, DateTime, ForeignKey, DECIMAL, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class MaintenanceRecord(Base):
    """Maintenance record model for service history."""

    __tablename__ = "maintenance_records"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    property_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("properties.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    booking_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("bookings.id", ondelete="CASCADE"),
        nullable=False,
        unique=True,
        index=True
    )
    service_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("services.id", ondelete="RESTRICT"),
        nullable=False,
        index=True
    )
    provider_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_providers.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    warranty_id: Mapped[Optional[UUID]] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("warranties.id", ondelete="SET NULL"),
        nullable=True,
        index=True
    )
    description: Mapped[str] = mapped_column(
        Text,
        nullable=False
    )
    parts_used: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    cost: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True
    )
    performed_date: Mapped[datetime] = mapped_column(
        DateTime,
        nullable=False,
        server_default=func.now()
    )
    evidence_paths: Mapped[Optional[list]] = mapped_column(
        JSON,
        nullable=True,
        default=[]
    )
    notes: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    is_active: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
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
    property: Mapped["Property"] = relationship(
        "Property",
        back_populates="maintenance_records"
    )
    booking: Mapped["Booking"] = relationship(
        "Booking",
        back_populates="maintenance_record"
    )
    service: Mapped["Service"] = relationship(
        "Service",
        foreign_keys=[service_id]
    )
    provider: Mapped["ServiceProvider"] = relationship(
        "ServiceProvider",
        foreign_keys=[provider_id]
    )
    warranty: Mapped[Optional["Warranty"]] = relationship(
        "Warranty",
        back_populates="maintenance_records"
    )

    __table_args__ = (
        Index("ix_maintenance_records_property", "property_id"),
        Index("ix_maintenance_records_booking", "booking_id", unique=True),
        Index("ix_maintenance_records_service", "service_id"),
        Index("ix_maintenance_records_provider", "provider_id"),
        Index("ix_maintenance_records_performed", "performed_date"),
        Index("ix_maintenance_records_warranty", "warranty_id"),
    )

    def __repr__(self) -> str:
        return f"MaintenanceRecord(id={self.id}, property_id={self.property_id}, booking_id={self.booking_id})"

    @property
    def service_name(self) -> str:
        """Get service name."""
        return self.service.name if self.service else "Unknown Service"

    @property
    def provider_name(self) -> str:
        """Get provider name."""
        return self.provider.display_name if self.provider else "Unknown Provider"
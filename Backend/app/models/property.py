"""
Property model for customer properties.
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


class PropertyType(str, Enum):
    """Property type enum."""
    APARTMENT = "APARTMENT"
    HOUSE = "HOUSE"
    COMMERCIAL = "COMMERCIAL"
    VILLA = "VILLA"
    OFFICE = "OFFICE"
    OTHER = "OTHER"


class Property(Base):
    """Property model for customer properties."""

    __tablename__ = "properties"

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
    name: Mapped[str] = mapped_column(
        String(100),
        nullable=False
    )
    address: Mapped[str] = mapped_column(
        Text,
        nullable=False
    )
    latitude: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 8),
        nullable=True
    )
    longitude: Mapped[Optional[float]] = mapped_column(
        DECIMAL(11, 8),
        nullable=True
    )
    property_type: Mapped[PropertyType] = mapped_column(
        SQLEnum(PropertyType),
        nullable=False,
        default=PropertyType.HOUSE
    )
    rooms: Mapped[Optional[int]] = mapped_column(
        Integer,
        nullable=True
    )
    floor_area: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True,
        comment="Square meters"
    )
    year_built: Mapped[Optional[int]] = mapped_column(
        Integer,
        nullable=True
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
    notes: Mapped[Optional[str]] = mapped_column(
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
        foreign_keys=[customer_id]
    )
    maintenance_records: Mapped[List["MaintenanceRecord"]] = relationship(
        "MaintenanceRecord",
        back_populates="property",
        cascade="all, delete-orphan"
    )

    __table_args__ = (
        Index("ix_properties_customer", "customer_id"),
        Index("ix_properties_customer_default", "customer_id", "is_default"),
        Index("ix_properties_type", "property_type"),
        Index("ix_properties_location", "latitude", "longitude"),
    )

    def __repr__(self) -> str:
        return f"Property(id={self.id}, name={self.name}, customer_id={self.customer_id})"

    @property
    def full_address(self) -> str:
        """Get full address."""
        return self.address

    @property
    def maintenance_count(self) -> int:
        """Get count of maintenance records."""
        return len(self.maintenance_records)

    @property
    def last_maintenance_date(self) -> Optional[datetime]:
        """Get date of last maintenance."""
        if self.maintenance_records:
            return max(r.performed_date for r in self.maintenance_records if r.performed_date)
        return None
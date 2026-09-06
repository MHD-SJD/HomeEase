"""
Provider location model.
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import String, DateTime, ForeignKey, DECIMAL
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class ProviderLocation(Base):
    """Provider location model for live tracking."""

    __tablename__ = "provider_locations"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    provider_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_providers.id", ondelete="CASCADE"),
        nullable=False,
        unique=True,
        index=True
    )
    latitude: Mapped[float] = mapped_column(
        DECIMAL(10, 8),
        nullable=False
    )
    longitude: Mapped[float] = mapped_column(
        DECIMAL(11, 8),
        nullable=False
    )
    accuracy: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True
    )
    last_updated: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now()
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now()
    )

    # Relationships
    provider: Mapped["ServiceProvider"] = relationship(
        "ServiceProvider",
        back_populates="locations"
    )

    __table_args__ = (
        Index("ix_provider_locations_coordinates", "latitude", "longitude"),
        Index("ix_provider_locations_last_updated", "last_updated"),
    )

    def __repr__(self) -> str:
        return f"ProviderLocation(provider_id={self.provider_id}, lat={self.latitude}, lng={self.longitude})"
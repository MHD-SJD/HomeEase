"""
Provider availability model.
"""

import uuid
from datetime import datetime, time
from typing import Optional

from sqlalchemy import String, Boolean, DateTime, ForeignKey, Integer, Time
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index, UniqueConstraint

from app.core.database import Base


class ProviderAvailability(Base):
    """Provider availability model."""

    __tablename__ = "provider_availability"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    provider_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_providers.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    day_of_week: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        comment="0=Monday, 6=Sunday"
    )
    start_time: Mapped[time] = mapped_column(
        Time,
        nullable=False
    )
    end_time: Mapped[time] = mapped_column(
        Time,
        nullable=False
    )
    is_available: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    notes: Mapped[Optional[str]] = mapped_column(
        String(255),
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
    provider: Mapped["ServiceProvider"] = relationship(
        "ServiceProvider",
        back_populates="availability"
    )

    __table_args__ = (
        UniqueConstraint("provider_id", "day_of_week", name="uq_provider_day"),
        Index("ix_provider_availability_day", "day_of_week"),
        Index("ix_provider_availability_available", "is_available"),
    )

    def __repr__(self) -> str:
        return f"ProviderAvailability(provider_id={self.provider_id}, day={self.day_of_week})"
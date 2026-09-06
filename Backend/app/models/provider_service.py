"""
Provider service mapping model.
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import String, Boolean, DateTime, ForeignKey, DECIMAL, Integer
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class ProviderService(Base):
    """Provider service mapping model."""

    __tablename__ = "provider_services"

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
    service_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("services.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    price: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True,
        comment="Custom price for this service"
    )
    estimated_duration: Mapped[Optional[int]] = mapped_column(
        Integer,
        nullable=True,
        comment="Custom duration in minutes"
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
    provider: Mapped["ServiceProvider"] = relationship(
        "ServiceProvider",
        back_populates="provider_services"
    )
    service: Mapped["Service"] = relationship(
        "Service",
        back_populates="provider_services"
    )

    __table_args__ = (
        Index("ix_provider_services_provider_service", "provider_id", "service_id", unique=True),
        Index("ix_provider_services_active", "is_active"),
    )

    def __repr__(self) -> str:
        return f"ProviderService(provider_id={self.provider_id}, service_id={self.service_id})"
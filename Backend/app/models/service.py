"""
Service model.
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import String, Boolean, DateTime, ForeignKey, DECIMAL, Integer, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class Service(Base):
    """Service model."""

    __tablename__ = "services"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    category_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_categories.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    name: Mapped[str] = mapped_column(
        String(150),
        nullable=False
    )
    slug: Mapped[str] = mapped_column(
        String(150),
        nullable=False,
        unique=True,
        index=True
    )
    description: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    base_price: Mapped[Optional[float]] = mapped_column(
        DECIMAL(10, 2),
        nullable=True
    )
    estimated_duration: Mapped[Optional[int]] = mapped_column(
        Integer,
        nullable=True,
        comment="Estimated duration in minutes"
    )
    is_active: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=True
    )
    requires_quote: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False,
        comment="True if service requires custom quotation"
    )
    display_order: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        default=0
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
    category: Mapped["ServiceCategory"] = relationship(
        "ServiceCategory",
        back_populates="services"
    )

    # Provider services (many-to-many via ProviderService)
    provider_services: Mapped[List["ProviderService"]] = relationship(
        "ProviderService",
        back_populates="service"
    )

    __table_args__ = (
        Index("ix_services_category_active", "category_id", "is_active"),
        Index("ix_services_name", "name"),
    )

    def __repr__(self) -> str:
        return f"Service(id={self.id}, name={self.name}, category_id={self.category_id})"

    @property
    def category_name(self) -> str:
        """Get category name."""
        return self.category.name if self.category else "Unknown"

    @property
    def full_name(self) -> str:
        """Get full service name with category."""
        return f"{self.category_name} - {self.name}"
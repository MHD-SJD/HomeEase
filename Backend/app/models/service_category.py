"""
Service category model.
"""

import uuid
from datetime import datetime
from typing import Optional, List

from sqlalchemy import String, Boolean, DateTime, ForeignKey, Integer, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class ServiceCategory(Base):
    """Service category model with hierarchical support."""

    __tablename__ = "service_categories"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    name: Mapped[str] = mapped_column(
        String(100),
        nullable=False,
        unique=True
    )
    slug: Mapped[str] = mapped_column(
        String(100),
        nullable=False,
        unique=True,
        index=True
    )
    description: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    parent_id: Mapped[Optional[UUID]] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("service_categories.id"),
        nullable=True
    )
    icon: Mapped[Optional[str]] = mapped_column(
        String(50),
        nullable=True
    )
    display_order: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        default=0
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
    parent: Mapped[Optional["ServiceCategory"]] = relationship(
        "ServiceCategory",
        remote_side=[id],
        back_populates="children"
    )
    children: Mapped[List["ServiceCategory"]] = relationship(
        "ServiceCategory",
        back_populates="parent"
    )
    services: Mapped[List["Service"]] = relationship(
        "Service",
        back_populates="category"
    )

    __table_args__ = (
        Index("ix_service_categories_parent", "parent_id"),
        Index("ix_service_categories_active", "is_active"),
    )

    def __repr__(self) -> str:
        return f"ServiceCategory(id={self.id}, name={self.name})"

    @property
    def full_name(self) -> str:
        """Get full hierarchical name."""
        if self.parent:
            return f"{self.parent.full_name} > {self.name}"
        return self.name

    @property
    def is_parent(self) -> bool:
        """Check if category has children."""
        return len(self.children) > 0

    @property
    def level(self) -> int:
        """Get category level in hierarchy."""
        if self.parent:
            return self.parent.level + 1
        return 1
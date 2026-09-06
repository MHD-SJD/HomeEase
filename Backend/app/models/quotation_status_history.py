"""
Quotation status history model.
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import String, DateTime, ForeignKey, Text, Enum as SQLEnum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base
from app.models.quotation import QuotationStatus


class QuotationStatusHistory(Base):
    """Quotation status history model for audit trail."""

    __tablename__ = "quotation_status_history"

    id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4
    )
    quotation_id: Mapped[UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("quotations.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )
    status: Mapped[QuotationStatus] = mapped_column(
        SQLEnum(QuotationStatus),
        nullable=False
    )
    changed_by: Mapped[Optional[UUID]] = mapped_column(
        UUID(as_uuid=True),
        nullable=True,
        comment="User ID who changed the status"
    )
    notes: Mapped[Optional[str]] = mapped_column(
        Text,
        nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now()
    )

    # Relationships
    quotation: Mapped["Quotation"] = relationship(
        "Quotation",
        back_populates="status_history"
    )

    __table_args__ = (
        Index("ix_quotation_status_history_quotation", "quotation_id"),
        Index("ix_quotation_status_history_created", "created_at"),
    )

    def __repr__(self) -> str:
        return f"QuotationStatusHistory(id={self.id}, quotation_id={self.quotation_id}, status={self.status})"
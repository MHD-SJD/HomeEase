"""
Provider document model.
"""

import uuid
from datetime import datetime
from typing import Optional
from enum import Enum

from sqlalchemy import String, Boolean, DateTime, ForeignKey, Text, Enum as SQLEnum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class DocumentType(str, Enum):
    """Provider document types."""
    ID_PROOF = "ID_PROOF"
    BUSINESS_LICENSE = "BUSINESS_LICENSE"
    INSURANCE = "INSURANCE"
    CERTIFICATION = "CERTIFICATION"
    QUALIFICATION = "QUALIFICATION"
    PROFILE_PHOTO = "PROFILE_PHOTO"
    OTHER = "OTHER"


class DocumentStatus(str, Enum):
    """Document verification status."""
    PENDING = "PENDING"
    UNDER_REVIEW = "UNDER_REVIEW"
    VERIFIED = "VERIFIED"
    REJECTED = "REJECTED"


class ProviderDocument(Base):
    """Provider document model."""

    __tablename__ = "provider_documents"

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
    document_type: Mapped[DocumentType] = mapped_column(
        SQLEnum(DocumentType),
        nullable=False
    )
    file_path: Mapped[str] = mapped_column(
        String(500),
        nullable=False
    )
    file_name: Mapped[str] = mapped_column(
        String(255),
        nullable=False
    )
    file_size: Mapped[int] = mapped_column(
        nullable=False,
        comment="File size in bytes"
    )
    mime_type: Mapped[str] = mapped_column(
        String(100),
        nullable=False
    )
    status: Mapped[DocumentStatus] = mapped_column(
        SQLEnum(DocumentStatus),
        nullable=False,
        default=DocumentStatus.PENDING
    )
    verified_by: Mapped[Optional[UUID]] = mapped_column(
        UUID(as_uuid=True),
        nullable=True
    )
    verified_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )
    rejection_reason: Mapped[Optional[str]] = mapped_column(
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
    provider: Mapped["ServiceProvider"] = relationship(
        "ServiceProvider",
        back_populates="documents"
    )

    __table_args__ = (
        Index("ix_provider_documents_type", "document_type"),
        Index("ix_provider_documents_status", "status"),
    )

    def __repr__(self) -> str:
        return f"ProviderDocument(id={self.id}, type={self.document_type}, status={self.status})"
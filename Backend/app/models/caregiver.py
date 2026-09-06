"""
Caregiver model extending ServiceProvider.
"""

import uuid
from datetime import datetime
from typing import Optional, List
from enum import Enum

from sqlalchemy import String, Boolean, DateTime, ForeignKey, Integer, JSON, Enum as SQLEnum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy import func, Index

from app.core.database import Base


class CaregiverSpecialization(str, Enum):
    """Caregiver specialization types."""
    ELDER_CARE = "ELDER_CARE"
    CHILDCARE = "CHILDCARE"
    HOME_NURSING = "HOME_NURSING"
    DISABILITY_CARE = "DISABILITY_CARE"
    PALLIATIVE_CARE = "PALLIATIVE_CARE"
    RESPITE_CARE = "RESPITE_CARE"


class Caregiver(Base):
    """Caregiver model extending ServiceProvider."""

    __tablename__ = "caregivers"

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
    specialization: Mapped[CaregiverSpecialization] = mapped_column(
        SQLEnum(CaregiverSpecialization),
        nullable=False
    )
    qualifications: Mapped[Optional[List[str]]] = mapped_column(
        JSON,
        nullable=True
    )
    certifications: Mapped[Optional[List[str]]] = mapped_column(
        JSON,
        nullable=True
    )
    experience_years: Mapped[int] = mapped_column(
        Integer,
        nullable=False,
        default=0
    )
    is_verified: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        default=False
    )
    verified_at: Mapped[Optional[datetime]] = mapped_column(
        DateTime(timezone=True),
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
        back_populates="caregiver"
    )

    def __repr__(self) -> str:
        return f"Caregiver(id={self.id}, provider_id={self.provider_id}, specialization={self.specialization})"
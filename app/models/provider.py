import uuid
from datetime import datetime
from enum import Enum
from sqlalchemy import Column, String, Boolean, Float, Integer, DateTime, Enum as SQLEnum, ForeignKey, JSON
from sqlalchemy.orm import relationship
from app.core.database import Base


class VerificationStatus(str, Enum):
    PENDING_VERIFICATION = "PENDING_VERIFICATION"
    VERIFIED = "VERIFIED"
    REJECTED = "REJECTED"


class ProviderProfile(Base):
    __tablename__ = "provider_profiles"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, unique=True)
    role_title = Column(String(255), nullable=False)
    category = Column(String(100), nullable=False)
    bio = Column(String(1000), nullable=True)
    experience_years = Column(Integer, default=0)
    hourly_rate = Column(String(100), nullable=True)
    rating = Column(Float, default=5.0)
    reviews_count = Column(Integer, default=0)
    is_available = Column(Boolean, default=True)
    verification_status = Column(SQLEnum(VerificationStatus), default=VerificationStatus.PENDING_VERIFICATION)
    nic_document_url = Column(String(500), nullable=True)
    police_report_url = Column(String(500), nullable=True)
    tags = Column(JSON, default=list)  # JSON array of strings e.g. ["Verified", "Dusting"]
    avatar_icon = Column(String(100), default="handyman_rounded")
    avatar_gradient = Column(JSON, default=lambda: ["#2BAAAA", "#1A3C5E"])
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    # Relationships
    user = relationship("User", back_populates="provider_profile")

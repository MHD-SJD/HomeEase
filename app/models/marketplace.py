import uuid
from datetime import datetime
from enum import Enum
from sqlalchemy import Column, String, Float, Integer, DateTime, Text, Enum as SQLEnum, ForeignKey
from app.core.database import Base


class QuoteStatus(str, Enum):
    PENDING = "PENDING"
    ACCEPTED = "ACCEPTED"
    REJECTED = "REJECTED"
    CANCELLED = "CANCELLED"


class MarketplaceRequest(Base):
    __tablename__ = "marketplace_requests"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    customer_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    title = Column(String(255), nullable=False)
    description = Column(Text, nullable=False)
    who_need = Column(String(100), nullable=False)
    location = Column(String(255), nullable=False)
    latitude = Column(Float, default=6.9271)
    longitude = Column(Float, default=79.8612)
    target_date = Column(DateTime, nullable=False)
    target_time = Column(String(50), nullable=False)
    status = Column(String(50), default="OPEN")
    created_at = Column(DateTime, default=datetime.utcnow)


class MarketplaceQuote(Base):
    __tablename__ = "marketplace_quotes"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    request_id = Column(String(36), ForeignKey("marketplace_requests.id", ondelete="CASCADE"), nullable=False)
    provider_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    provider_name = Column(String(255), nullable=False)
    proposed_price = Column(Float, nullable=False)
    estimated_hours = Column(Integer, default=2)
    proposal_terms = Column(Text, nullable=True)
    response_time_minutes = Column(Integer, default=15)
    rating = Column(Float, default=5.0)
    experience_years = Column(Integer, default=3)
    distance_km = Column(Float, default=2.5)
    status = Column(SQLEnum(QuoteStatus), default=QuoteStatus.PENDING)
    created_at = Column(DateTime, default=datetime.utcnow)

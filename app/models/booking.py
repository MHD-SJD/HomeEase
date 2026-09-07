import uuid
from datetime import datetime
from enum import Enum
from sqlalchemy import Column, String, Float, DateTime, Enum as SQLEnum, ForeignKey, JSON
from app.core.database import Base


class BookingStatus(str, Enum):
    REQUESTED = "REQUESTED"
    CONFIRMED = "CONFIRMED"
    IN_PROGRESS = "IN_PROGRESS"
    COMPLETED = "COMPLETED"
    CANCELLED = "CANCELLED"


class Booking(Base):
    __tablename__ = "bookings"

    id = Column(String(50), primary_key=True)  # e.g., BK-1001
    customer_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    provider_id = Column(String(36), ForeignKey("users.id", ondelete="SET NULL"), nullable=True)
    caregiver_name = Column(String(255), nullable=False)
    service_title = Column(String(255), nullable=False)
    category = Column(String(100), nullable=False)
    booking_date = Column(DateTime, nullable=False)
    selected_time = Column(String(50), nullable=True)
    display_date_time = Column(String(255), nullable=True)
    location = Column(String(255), nullable=False)
    latitude = Column(Float, default=6.9271)
    longitude = Column(Float, default=79.8612)
    status = Column(SQLEnum(BookingStatus), default=BookingStatus.REQUESTED)
    price = Column(Float, default=0.0)
    icon = Column(String(100), default="cleaning_services_rounded")
    avatar_gradient = Column(JSON, default=lambda: ["#2BAAAA", "#1A3C5E"])
    check_in_time = Column(DateTime, nullable=True)
    check_out_time = Column(DateTime, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

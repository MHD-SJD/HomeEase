import uuid
from datetime import datetime
from enum import Enum
from sqlalchemy import Column, String, Float, DateTime, Enum as SQLEnum, ForeignKey
from app.core.database import Base


class WarrantyStatus(str, Enum):
    ACTIVE = "ACTIVE"
    EXPIRED = "EXPIRED"
    CLAIMED = "CLAIMED"


class DigitalWarranty(Base):
    __tablename__ = "digital_warranties"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    booking_id = Column(String(50), ForeignKey("bookings.id", ondelete="CASCADE"), nullable=False)
    household_address = Column(String(255), nullable=False)
    component_name = Column(String(255), nullable=False)
    provider_name = Column(String(255), nullable=False)
    cost = Column(Float, nullable=False)
    warranty_start = Column(DateTime, nullable=False)
    warranty_end = Column(DateTime, nullable=False)
    qr_code_token = Column(String(255), unique=True, nullable=False)
    status = Column(SQLEnum(WarrantyStatus), default=WarrantyStatus.ACTIVE)
    created_at = Column(DateTime, default=datetime.utcnow)

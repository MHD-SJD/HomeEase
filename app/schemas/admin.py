from typing import List, Optional
from pydantic import BaseModel, ConfigDict
from app.schemas.user import UserOut, ProviderProfileOut
from app.schemas.sos import SOSLogOut
from app.models.provider import VerificationStatus


class DashboardAnalytics(BaseModel):
    total_users: int
    total_customers: int
    total_providers: int
    active_bookings: int
    completed_bookings: int
    total_revenue_lkr: float
    platform_earnings_lkr: float
    pending_verifications_count: int
    active_sos_alerts_count: int
    active_disputes_count: int


class VerifyProviderRequest(BaseModel):
    status: VerificationStatus
    admin_notes: Optional[str] = None

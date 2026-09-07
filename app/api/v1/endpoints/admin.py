from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from app.core.database import get_db
from app.api.v1.endpoints.auth import get_current_user
from app.models.user import User, UserRole
from app.models.provider import ProviderProfile, VerificationStatus
from app.models.booking import Booking, BookingStatus
from app.models.escrow import EscrowTransaction, EscrowStatus
from app.models.sos import SOSLog, SOSStatus
from app.schemas.admin import DashboardAnalytics, VerifyProviderRequest
from app.schemas.user import ProviderProfileOut

router = APIRouter(prefix="/admin", tags=["Admin Dashboard API"])


async def require_admin(current_user: User = Depends(get_current_user)) -> User:
    if current_user.role != UserRole.ADMIN:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Admin access required")
    return current_user


@router.get("/dashboard-analytics", response_model=DashboardAnalytics)
async def get_dashboard_analytics(
    admin_user: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    """
    Module 8: Returns comprehensive aggregated platform metrics & analytics for Admin Web Dashboard.
    """
    # Total Users
    users_res = await db.execute(select(func.count(User.id)))
    total_users = users_res.scalar() or 0

    # Role counts
    customers_res = await db.execute(select(func.count(User.id)).where(User.role == UserRole.CUSTOMER))
    total_customers = customers_res.scalar() or 0

    providers_res = await db.execute(select(func.count(User.id)).where(User.role.in_([UserRole.SERVICE_PROVIDER, UserRole.CAREGIVER])))
    total_providers = providers_res.scalar() or 0

    # Active Bookings
    active_b_res = await db.execute(select(func.count(Booking.id)).where(Booking.status.in_([BookingStatus.REQUESTED, BookingStatus.CONFIRMED, BookingStatus.IN_PROGRESS])))
    active_bookings = active_b_res.scalar() or 0

    # Completed Bookings
    comp_b_res = await db.execute(select(func.count(Booking.id)).where(Booking.status == BookingStatus.COMPLETED))
    completed_bookings = comp_b_res.scalar() or 0

    # Revenue
    rev_res = await db.execute(select(func.sum(EscrowTransaction.amount)))
    total_revenue_lkr = rev_res.scalar() or 0.0

    fee_res = await db.execute(select(func.sum(EscrowTransaction.platform_fee)))
    platform_earnings_lkr = fee_res.scalar() or 0.0

    # Queues & Alerts
    verif_res = await db.execute(select(func.count(ProviderProfile.id)).where(ProviderProfile.verification_status == VerificationStatus.PENDING_VERIFICATION))
    pending_verifications_count = verif_res.scalar() or 0

    sos_res = await db.execute(select(func.count(SOSLog.id)).where(SOSLog.status == SOSStatus.ACTIVE))
    active_sos_alerts_count = sos_res.scalar() or 0

    disp_res = await db.execute(select(func.count(EscrowTransaction.id)).where(EscrowTransaction.status == EscrowStatus.DISPUTED))
    active_disputes_count = disp_res.scalar() or 0

    return DashboardAnalytics(
        total_users=total_users,
        total_customers=total_customers,
        total_providers=total_providers,
        active_bookings=active_bookings,
        completed_bookings=completed_bookings,
        total_revenue_lkr=round(total_revenue_lkr, 2),
        platform_earnings_lkr=round(platform_earnings_lkr, 2),
        pending_verifications_count=pending_verifications_count,
        active_sos_alerts_count=active_sos_alerts_count,
        active_disputes_count=active_disputes_count,
    )


@router.get("/provider-verification-queue", response_model=List[ProviderProfileOut])
async def list_pending_provider_verifications(
    admin_user: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    """
    Returns list of service providers and caregivers awaiting NIC/Police report verification.
    """
    stmt = select(ProviderProfile).where(ProviderProfile.verification_status == VerificationStatus.PENDING_VERIFICATION)
    res = await db.execute(stmt)
    return res.scalars().all()


@router.put("/verify-provider/{provider_profile_id}", response_model=ProviderProfileOut)
async def verify_provider_account(
    provider_profile_id: str,
    verify_in: VerifyProviderRequest,
    admin_user: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    """
    Approves or rejects a Provider / Caregiver verification application.
    """
    res = await db.execute(select(ProviderProfile).where(ProviderProfile.id == provider_profile_id))
    profile = res.scalar_one_or_none()

    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Provider profile not found")

    profile.verification_status = verify_in.status

    # Also update corresponding user is_verified flag
    user_res = await db.execute(select(User).where(User.id == profile.user_id))
    user = user_res.scalar_one_or_none()
    if user:
        user.is_verified = (verify_in.status == VerificationStatus.VERIFIED)

    await db.commit()
    await db.refresh(profile)
    return profile

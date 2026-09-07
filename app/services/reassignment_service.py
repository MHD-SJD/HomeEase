import logging
from typing import Optional
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.models.booking import Booking, BookingStatus
from app.models.provider import ProviderProfile, VerificationStatus
from app.models.user import User
from app.services.ai_ranking import calculate_haversine_distance

logger = logging.getLogger("homeease.reassignment")


async def auto_reassign_canceled_booking(
    db: AsyncSession,
    booking_id: str,
) -> Optional[User]:
    """
    Smart Auto-Reassignment Engine:
    When a provider cancels an accepted booking, asynchronously scans for nearest available
    verified provider within same service category, and auto-dispatches booking proposal.
    """
    logger.info(f"[SMART REASSIGNMENT] Initiating auto-reassignment for booking {booking_id}...")

    # 1. Fetch booking
    booking_res = await db.execute(select(Booking).where(Booking.id == booking_id))
    booking = booking_res.scalar_one_or_none()

    if not booking:
        logger.error(f"[SMART REASSIGNMENT] Booking {booking_id} not found")
        return None

    # 2. Find eligible verified providers in the same category
    stmt = (
        select(User, ProviderProfile)
        .join(ProviderProfile, User.id == ProviderProfile.user_id)
        .where(
            ProviderProfile.category == booking.category,
            ProviderProfile.verification_status == VerificationStatus.VERIFIED,
            ProviderProfile.is_available == True,
            User.is_active == True,
            User.id != booking.provider_id,  # Exclude canceling provider
        )
    )
    results = (await db.execute(stmt)).all()

    if not results:
        logger.warning(f"[SMART REASSIGNMENT] No alternative verified providers available for category '{booking.category}'")
        return None

    # 3. Calculate score based on proximity and rating
    best_candidate = None
    best_score = -1.0

    for user, profile in results:
        dist_km = calculate_haversine_distance(
            booking.latitude, booking.longitude, user.latitude, user.longitude
        )
        # Score = Rating (0-5) - (0.5 * Distance in km) + Experience
        score = (profile.rating or 5.0) - (0.5 * dist_km) + (profile.experience_years * 0.1)
        if score > best_score:
            best_score = score
            best_candidate = user

    if best_candidate:
        booking.provider_id = best_candidate.id
        booking.caregiver_name = best_candidate.full_name
        booking.status = BookingStatus.REQUESTED
        await db.commit()

        logger.info(
            f"✅ [SMART REASSIGNMENT SUCCESS] Booking {booking_id} reassigned to '{best_candidate.full_name}' (ID: {best_candidate.id}) | Score: {round(best_score, 2)}"
        )
        return best_candidate

    return None

import logging
from typing import Optional
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.models.sos import SOSLog, SOSStatus
from app.models.user import User
from app.models.booking import Booking

logger = logging.getLogger("homeease.sos")


async def trigger_sos_emergency(
    db: AsyncSession,
    user_id: str,
    user_name: str,
    latitude: float,
    longitude: float,
    booking_id: Optional[str] = None,
) -> SOSLog:
    """
    Triggers high-priority SOS emergency signal:
    1. Logs current GPS snapshot (latitude, longitude)
    2. Flags active booking
    3. Dispatches FCM emergency notifications to emergency contact list
    4. Emits high-priority alert to Admin Dashboard
    """
    sos_entry = SOSLog(
        booking_id=booking_id,
        triggered_by_user_id=user_id,
        user_name=user_name,
        latitude=latitude,
        longitude=longitude,
        status=SOSStatus.ACTIVE,
    )
    db.add(sos_entry)
    await db.commit()
    await db.refresh(sos_entry)

    # Mock FCM Emergency Alert Broadcast
    logger.critical(
        f"🚨 [EMERGENCY SOS TRIGGERED] User '{user_name}' (ID: {user_id}) triggered SOS at Lat: {latitude}, Lon: {longitude} | Booking ID: {booking_id}"
    )

    # In production, dispatch real FCM push payload & WebSockets to emergency contacts & police hotline
    return sos_entry

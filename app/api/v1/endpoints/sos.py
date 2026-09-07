from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.database import get_db
from app.api.v1.endpoints.auth import get_current_user
from app.models.user import User
from app.models.sos import SOSLog, SOSStatus
from app.schemas.sos import SOSTriggerRequest, SOSLogOut
from app.services.sos_service import trigger_sos_emergency

router = APIRouter(prefix="/sos", tags=["In-App SOS Emergency Protection"])


@router.post("/trigger", response_model=SOSLogOut)
async def trigger_emergency_sos(
    sos_in: SOSTriggerRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Innovation 3 — SOS Trigger Endpoint:
    Flags active booking, logs current GPS coordinates (lat, lon), dispatches high-priority
    push notifications to pre-configured emergency contacts, and emits alert to Admin Dashboard.
    """
    sos_log = await trigger_sos_emergency(
        db=db,
        user_id=current_user.id,
        user_name=current_user.full_name,
        latitude=sos_in.latitude,
        longitude=sos_in.longitude,
        booking_id=sos_in.booking_id,
    )
    return sos_log


@router.get("/active", response_model=List[SOSLogOut])
async def list_active_sos_alerts(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Retrieves all active emergency SOS alerts for emergency monitoring dispatch.
    """
    stmt = select(SOSLog).where(SOSLog.status == SOSStatus.ACTIVE).order_by(SOSLog.created_at.desc())
    res = await db.execute(stmt)
    return res.scalars().all()

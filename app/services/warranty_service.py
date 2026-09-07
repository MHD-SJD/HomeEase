import uuid
import logging
from datetime import datetime, timedelta, timezone
from typing import List
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.models.warranty import DigitalWarranty, WarrantyStatus
from app.models.booking import Booking
from app.schemas.warranty import MaintenancePassportOut, MaintenanceHistoryRecord

logger = logging.getLogger("homeease.warranty")


async def generate_digital_warranty(
    db: AsyncSession,
    booking_id: str,
    household_address: str,
    component_name: str,
    provider_name: str,
    cost: float,
    warranty_months: int = 12,
) -> DigitalWarranty:
    """
    Auto-generates a Digital Warranty Pass with a unique QR code verification token.
    """
    now = datetime.utcnow()
    warranty_end = now + timedelta(days=warranty_months * 30)
    qr_token = f"WARR-QR-{uuid.uuid4().hex[:12].upper()}"

    warranty = DigitalWarranty(
        booking_id=booking_id,
        household_address=household_address.strip(),
        component_name=component_name.strip(),
        provider_name=provider_name.strip(),
        cost=cost,
        warranty_start=now,
        warranty_end=warranty_end,
        qr_code_token=qr_token,
        status=WarrantyStatus.ACTIVE,
    )
    db.add(warranty)
    await db.commit()
    await db.refresh(warranty)

    logger.info(f"[DIGITAL WARRANTY GENERATED] QR: {qr_token} for Household: '{household_address}' | Component: {component_name}")
    return warranty


async def get_home_maintenance_passport(
    db: AsyncSession,
    household_address: str,
) -> MaintenancePassportOut:
    """
    Returns a structured chronological timeline of all repairs, components replaced, costs,
    and providers for a specific household address.
    """
    # Query warranties for household address
    stmt = (
        select(DigitalWarranty)
        .where(DigitalWarranty.household_address.ilike(f"%{household_address.strip()}%"))
        .order_by(DigitalWarranty.created_at.desc())
    )
    res = await db.execute(stmt)
    warranties = res.scalars().all()

    history_records: List[MaintenanceHistoryRecord] = []
    total_spent = 0.0
    active_warranties_count = 0

    for w in warranties:
        total_spent += w.cost
        if w.status == WarrantyStatus.ACTIVE and w.warranty_end > datetime.utcnow():
            active_warranties_count += 1

        history_records.append(
            MaintenanceHistoryRecord(
                id=w.id,
                date=w.created_at,
                service_title="Home Repair & Component Replacement",
                component_name=w.component_name,
                provider_name=w.provider_name,
                cost=w.cost,
                has_warranty=True,
                warranty_end=w.warranty_end,
                qr_code_token=w.qr_code_token,
            )
        )

    return MaintenancePassportOut(
        household_address=household_address,
        total_services_count=len(history_records),
        total_spent=round(total_spent, 2),
        active_warranties_count=active_warranties_count,
        history=history_records,
    )


async def check_expiring_warranties(
    db: AsyncSession,
    days_ahead: int = 7,
) -> List[DigitalWarranty]:
    """
    Scans active warranties expiring within `days_ahead` days for push alert notification dispatch.
    """
    now = datetime.utcnow()
    target_date = now + timedelta(days=days_ahead)

    stmt = select(DigitalWarranty).where(
        DigitalWarranty.status == WarrantyStatus.ACTIVE,
        DigitalWarranty.warranty_end >= now,
        DigitalWarranty.warranty_end <= target_date,
    )
    res = await db.execute(stmt)
    expiring = res.scalars().all()

    for w in expiring:
        logger.info(f"[WARRANTY EXPIRING ALERT] QR Token {w.qr_code_token} expires on {w.warranty_end}")

    return expiring

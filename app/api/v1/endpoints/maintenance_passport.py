from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import get_db
from app.api.v1.endpoints.auth import get_current_user
from app.models.user import User
from app.schemas.warranty import DigitalWarrantyCreate, DigitalWarrantyOut, MaintenancePassportOut
from app.services.warranty_service import generate_digital_warranty, get_home_maintenance_passport, check_expiring_warranties

router = APIRouter(prefix="/maintenance-passport", tags=["Digital Warranty & Home Maintenance Passport"])


@router.post("/warranty/generate", response_model=DigitalWarrantyOut)
async def create_warranty_pass(
    warr_in: DigitalWarrantyCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Innovation 2: Auto-generates a Digital Warranty Pass with a unique QR code verification token.
    """
    warranty = await generate_digital_warranty(
        db=db,
        booking_id=warr_in.booking_id,
        household_address=warr_in.household_address,
        component_name=warr_in.component_name,
        provider_name=warr_in.provider_name,
        cost=warr_in.cost,
        warranty_months=warr_in.warranty_months,
    )
    return warranty


@router.get("/history", response_model=MaintenancePassportOut)
async def get_household_maintenance_history(
    household_address: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Innovation 2 — Home Maintenance History Endpoint:
    Returns a structured chronological timeline of all repairs, components replaced, costs,
    and providers for a specific household address.
    """
    passport = await get_home_maintenance_passport(db=db, household_address=household_address)
    return passport


@router.get("/warranty/expiring", response_model=List[DigitalWarrantyOut])
async def get_expiring_warranties_alert(
    days_ahead: int = 7,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Innovation 2: Returns list of warranties expiring within `days_ahead` days for automated alert dispatch.
    """
    expiring = await check_expiring_warranties(db=db, days_ahead=days_ahead)
    return expiring

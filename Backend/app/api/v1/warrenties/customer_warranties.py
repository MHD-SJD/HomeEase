"""
Customer warranty endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.schemas.warranty import WarrantyResponse, WarrantyDetailResponse, WarrantyVerifyResponse
from app.services.warranty_service import WarrantyService

router = APIRouter(prefix="/customer", tags=["Customer Warranties"])


@router.get("/warranties", response_model=List[WarrantyResponse])
async def get_my_warranties(
    active_only: bool = Query(True, description="Only show active warranties"),
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """Get all warranties for the current customer."""
    service = WarrantyService(session)
    warranties, total = await service.get_customer_warranties(
        current_user.id,
        active_only,
        limit,
        offset
    )
    return warranties


@router.get("/warranties/{warranty_id}", response_model=WarrantyDetailResponse)
async def get_warranty(
    warranty_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """Get a specific warranty by ID."""
    service = WarrantyService(session)
    warranty = await service.get_warranty(warranty_id, current_user.id, "CUSTOMER")
    return warranty


@router.get("/warranties/verify/{qr_code}", response_model=WarrantyVerifyResponse)
async def verify_warranty(
    qr_code: str,
    current_user: CustomerDep,
    session: SessionDep
):
    """Verify a warranty by QR code."""
    service = WarrantyService(session)
    result = await service.verify_warranty(qr_code)
    return WarrantyVerifyResponse(**result)
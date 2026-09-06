"""
Customer notification preference endpoints.
"""

from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.schemas.notification_preference import (
    NotificationPreferenceUpdate,
    NotificationPreferenceResponse
)
from app.services.customer_service import CustomerService
from app.core.logging import api_logger

router = APIRouter(prefix="/preferences")


@router.get("/notifications", response_model=NotificationPreferenceResponse)
async def get_notification_preferences(
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get notification preferences.

    Returns the current customer's notification preferences.
    """
    service = CustomerService(session)
    customer = await service.get_customer_profile(current_user.id)
    prefs = customer.notification_preference

    if not prefs:
        # Create default preferences
        from app.models.notification_preference import NotificationPreference
        prefs = NotificationPreference(customer_id=customer.id)
        session.add(prefs)
        await session.commit()

    return NotificationPreferenceResponse.model_validate(prefs)


@router.patch("/notifications", response_model=NotificationPreferenceResponse)
async def update_notification_preferences(
    update_data: NotificationPreferenceUpdate,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Update notification preferences.

    Updates the customer's notification settings.
    """
    service = CustomerService(session)
    data = update_data.model_dump(exclude_unset=True)
    prefs_data = await service.update_notification_preferences(current_user.id, data)
    await session.commit()

    # Fetch updated preferences
    customer = await service.get_customer_profile(current_user.id)
    prefs = customer.notification_preference

    api_logger.info(f"Notification preferences updated for customer: {customer.id}")
    return NotificationPreferenceResponse.model_validate(prefs)
"""
Emergency contact endpoints.
"""

from typing import List
from uuid import UUID
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.schemas.emergency_contact import (
    EmergencyContactCreate,
    EmergencyContactUpdate,
    EmergencyContactResponse
)
from app.services.customer_service import CustomerService
from app.core.logging import api_logger

router = APIRouter(prefix="/emergency-contacts")


@router.get("/", response_model=List[EmergencyContactResponse])
async def get_emergency_contacts(
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get all emergency contacts for the current customer.

    Returns a list of all active emergency contacts.
    """
    service = CustomerService(session)
    contacts = await service.get_emergency_contacts(current_user.id)
    return [EmergencyContactResponse(**contact) for contact in contacts]


@router.post("/", response_model=EmergencyContactResponse, status_code=status.HTTP_201_CREATED)
async def add_emergency_contact(
    contact_data: EmergencyContactCreate,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Add a new emergency contact.

    Adds a new emergency contact to the customer's profile.
    If this is the first contact, it will be set as primary.
    """
    service = CustomerService(session)
    data = contact_data.model_dump()
    result = await service.add_emergency_contact(current_user.id, data)
    await session.commit()

    # Fetch the created contact
    contacts = await service.get_emergency_contacts(current_user.id)
    for contact in contacts:
        if contact["id"] == str(result["id"]):
            return EmergencyContactResponse(**contact)

    api_logger.info(f"Emergency contact added for customer: {current_user.id}")
    from app.core.exceptions import not_found
    raise not_found("Emergency contact", str(result["id"]))


@router.get("/{contact_id}", response_model=EmergencyContactResponse)
async def get_emergency_contact(
    contact_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get a specific emergency contact by ID.

    Returns the contact details if it belongs to the current customer.
    """
    service = CustomerService(session)
    contact = await service.get_emergency_contact(current_user.id, contact_id)
    return EmergencyContactResponse(**contact)


@router.patch("/{contact_id}", response_model=EmergencyContactResponse)
async def update_emergency_contact(
    contact_id: UUID,
    update_data: EmergencyContactUpdate,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Update an emergency contact.

    Updates the specified contact with the provided data.
    """
    service = CustomerService(session)
    data = update_data.model_dump(exclude_unset=True)
    contact = await service.update_emergency_contact(current_user.id, contact_id, data)
    await session.commit()

    api_logger.info(f"Emergency contact updated: {contact_id}")
    return EmergencyContactResponse(**contact)


@router.delete("/{contact_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_emergency_contact(
    contact_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Delete an emergency contact.

    Soft deletes the contact if it's not the only contact.
    """
    service = CustomerService(session)
    await service.delete_emergency_contact(current_user.id, contact_id)
    await session.commit()

    api_logger.info(f"Emergency contact deleted: {contact_id}")


@router.post("/{contact_id}/primary", response_model=EmergencyContactResponse)
async def set_primary_contact(
    contact_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Set an emergency contact as primary.

    Marks the specified contact as the primary emergency contact.
    """
    service = CustomerService(session)
    contact = await service.set_primary_contact(current_user.id, contact_id)
    await session.commit()

    api_logger.info(f"Primary contact set: {contact_id}")
    return EmergencyContactResponse(**contact)
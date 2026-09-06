"""
Customer address endpoints.
"""

from typing import List
from uuid import UUID
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.core.exceptions import not_found
from app.schemas.address import AddressCreate, AddressUpdate, AddressResponse
from app.models.user import User
from app.services.customer_service import CustomerService
from app.core.logging import api_logger

router = APIRouter(prefix="/addresses")


@router.get("/", response_model=List[AddressResponse])
async def get_addresses(
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get all addresses for the current customer.

    Returns a list of all active addresses associated with the customer.
    """
    service = CustomerService(session)
    addresses = await service.get_addresses(current_user.id)
    return [AddressResponse(**addr) for addr in addresses]


@router.post("/", response_model=AddressResponse, status_code=status.HTTP_201_CREATED)
async def add_address(
    address_data: AddressCreate,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Add a new address.

    Adds a new address to the customer's profile.
    If this is the first address, it will be set as default.
    """
    service = CustomerService(session)
    data = address_data.model_dump()
    result = await service.add_address(current_user.id, data)
    await session.commit()

    # Fetch the created address
    addresses = await service.get_addresses(current_user.id)
    for addr in addresses:
        if addr["id"] == str(result["id"]):
            return AddressResponse(**addr)

    api_logger.info(f"Address added for customer: {current_user.id}")
    raise not_found("Address", str(result["id"]))


@router.get("/{address_id}", response_model=AddressResponse)
async def get_address(
    address_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get a specific address by ID.

    Returns the address details if it belongs to the current customer.
    """
    service = CustomerService(session)
    address = await service.get_address(current_user.id, address_id)
    return AddressResponse(**address)


@router.patch("/{address_id}", response_model=AddressResponse)
async def update_address(
    address_id: UUID,
    update_data: AddressUpdate,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Update an address.

    Updates the specified address with the provided data.
    """
    service = CustomerService(session)
    data = update_data.model_dump(exclude_unset=True)
    address = await service.update_address(current_user.id, address_id, data)
    await session.commit()

    api_logger.info(f"Address updated: {address_id}")
    return AddressResponse(**address)


@router.delete("/{address_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_address(
    address_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Delete an address.

    Soft deletes the address if it's not the only address.
    """
    service = CustomerService(session)
    await service.delete_address(current_user.id, address_id)
    await session.commit()

    api_logger.info(f"Address deleted: {address_id}")


@router.post("/{address_id}/default", response_model=AddressResponse)
async def set_default_address(
    address_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Set an address as default.

    Marks the specified address as the default address for the customer.
    """
    service = CustomerService(session)
    address = await service.set_default_address(current_user.id, address_id)
    await session.commit()

    api_logger.info(f"Default address set: {address_id}")
    return AddressResponse(**address)
"""
Provider service management endpoints.
"""

from typing import List
from uuid import UUID
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import ProviderDep, SessionDep
from app.core.exceptions import not_found
from app.schemas.provider_service import (
    ProviderServiceCreate,
    ProviderServiceUpdate,
    ProviderServiceResponse,
    ProviderServiceWithDetailsResponse
)
from app.services.provider_service import ProviderService
from app.core.logging import api_logger

router = APIRouter(prefix="/services")


@router.get("/", response_model=List[ProviderServiceResponse])
async def get_provider_services(
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get all services offered by the current provider.
    """
    service = ProviderService(session)
    provider_services = await service.get_provider_services(current_user.id)
    return provider_services


@router.post("/", response_model=ProviderServiceResponse, status_code=status.HTTP_201_CREATED)
async def add_provider_service(
    data: ProviderServiceCreate,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Add a service to the current provider.
    """
    service = ProviderService(session)
    provider_service = await service.add_provider_service(
        current_user.id,
        data.service_id,
        data.model_dump(exclude={"service_id"})
    )
    await session.commit()
    api_logger.info(f"Service added to provider: {provider_service.id}")
    return provider_service


@router.patch("/{provider_service_id}", response_model=ProviderServiceResponse)
async def update_provider_service(
    provider_service_id: UUID,
    update_data: ProviderServiceUpdate,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Update a provider service.
    """
    service = ProviderService(session)
    data = update_data.model_dump(exclude_unset=True)
    provider_service = await service.update_provider_service(
        current_user.id,
        provider_service_id,
        data
    )
    await session.commit()
    api_logger.info(f"Provider service updated: {provider_service_id}")
    return provider_service


@router.delete("/{provider_service_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_provider_service(
    provider_service_id: UUID,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Remove a service from the current provider.
    """
    service = ProviderService(session)
    await service.remove_provider_service(current_user.id, provider_service_id)
    await session.commit()
    api_logger.info(f"Provider service removed: {provider_service_id}")
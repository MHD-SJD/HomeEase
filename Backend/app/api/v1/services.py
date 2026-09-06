"""
Service and category API endpoints.
"""

from typing import Optional, List
from uuid import UUID
from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import AdminDep, SessionDep
from app.core.exceptions import not_found, bad_request
from app.schemas.service_category import (
    ServiceCategoryCreate,
    ServiceCategoryUpdate,
    ServiceCategoryResponse,
    ServiceCategoryHierarchyResponse
)
from app.schemas.service import (
    ServiceCreate,
    ServiceUpdate,
    ServiceResponse,
    ServiceWithCategoryResponse
)
from app.services.service_management_service import ServiceManagementService
from app.core.logging import api_logger

router = APIRouter(prefix="/services", tags=["Services"])


# ----- Public Category Endpoints -----

@router.get("/categories", response_model=List[ServiceCategoryResponse])
async def get_categories(
    active_only: bool = True,
    session: SessionDep = None
):
    """
    Get all service categories.

    Returns a list of all active service categories.
    """
    service = ServiceManagementService(session)
    categories = await service.get_categories(active_only)
    return categories


@router.get("/categories/hierarchy", response_model=List[ServiceCategoryHierarchyResponse])
async def get_category_hierarchy(
    active_only: bool = True,
    session: SessionDep = None
):
    """
    Get service category hierarchy.

    Returns categories with their child categories and services.
    """
    service = ServiceManagementService(session)
    categories = await service.get_category_hierarchy(active_only)
    return categories


@router.get("/categories/{category_id}", response_model=ServiceCategoryResponse)
async def get_category(
    category_id: UUID,
    session: SessionDep = None
):
    """
    Get a specific category by ID.
    """
    service = ServiceManagementService(session)
    category = await service.get_category(category_id)
    return category


# ----- Admin Category Endpoints -----

@router.post("/categories", response_model=ServiceCategoryResponse, status_code=status.HTTP_201_CREATED)
async def create_category(
    data: ServiceCategoryCreate,
    admin: AdminDep = None,
    session: SessionDep = None
):
    """
    Create a new service category. (Admin only)
    """
    service = ServiceManagementService(session)
    category = await service.create_category(data.model_dump())
    await session.commit()
    api_logger.info(f"Category created by admin: {category.name}")
    return category


@router.patch("/categories/{category_id}", response_model=ServiceCategoryResponse)
async def update_category(
    category_id: UUID,
    data: ServiceCategoryUpdate,
    admin: AdminDep = None,
    session: SessionDep = None
):
    """
    Update a service category. (Admin only)
    """
    service = ServiceManagementService(session)
    category = await service.update_category(category_id, data.model_dump(exclude_unset=True))
    await session.commit()
    api_logger.info(f"Category updated by admin: {category.name}")
    return category


@router.delete("/categories/{category_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_category(
    category_id: UUID,
    admin: AdminDep = None,
    session: SessionDep = None
):
    """
    Delete a service category. (Admin only)
    """
    service = ServiceManagementService(session)
    await service.delete_category(category_id)
    await session.commit()
    api_logger.info(f"Category deleted by admin: {category_id}")


# ----- Public Service Endpoints -----

@router.get("/", response_model=List[ServiceResponse])
async def get_services(
    category_id: Optional[UUID] = None,
    active_only: bool = True,
    search: Optional[str] = None,
    session: SessionDep = None
):
    """
    Get all services.

    Can filter by category or search by name/description.
    """
    service = ServiceManagementService(session)

    if search:
        services = await service.search_services(search, category_id)
    elif category_id:
        services = await service.get_services_by_category(category_id, active_only)
    else:
        services = await service.get_all_services(active_only)

    return services


@router.get("/{service_id}", response_model=ServiceWithCategoryResponse)
async def get_service(
    service_id: UUID,
    session: SessionDep = None
):
    """
    Get a specific service by ID.
    """
    service = ServiceManagementService(session)
    svc = await service.get_service(service_id)
    return svc


@router.get("/category/{category_id}/services", response_model=List[ServiceResponse])
async def get_services_by_category(
    category_id: UUID,
    include_subcategories: bool = False,
    active_only: bool = True,
    session: SessionDep = None
):
    """
    Get services by category.

    Can include services from all subcategories.
    """
    service = ServiceManagementService(session)

    if include_subcategories:
        services = await service.get_services_by_category_hierarchy(category_id)
    else:
        services = await service.get_services_by_category(category_id, active_only)

    return services


# ----- Admin Service Endpoints -----

@router.post("/", response_model=ServiceResponse, status_code=status.HTTP_201_CREATED)
async def create_service(
    data: ServiceCreate,
    admin: AdminDep = None,
    session: SessionDep = None
):
    """
    Create a new service. (Admin only)
    """
    service = ServiceManagementService(session)
    svc = await service.create_service(data.model_dump())
    await session.commit()
    api_logger.info(f"Service created by admin: {svc.name}")
    return svc


@router.patch("/{service_id}", response_model=ServiceResponse)
async def update_service(
    service_id: UUID,
    data: ServiceUpdate,
    admin: AdminDep = None,
    session: SessionDep = None
):
    """
    Update a service. (Admin only)
    """
    service = ServiceManagementService(session)
    svc = await service.update_service(service_id, data.model_dump(exclude_unset=True))
    await session.commit()
    api_logger.info(f"Service updated by admin: {svc.name}")
    return svc


@router.delete("/{service_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_service(
    service_id: UUID,
    admin: AdminDep = None,
    session: SessionDep = None
):
    """
    Delete a service. (Admin only)
    """
    service = ServiceManagementService(session)
    await service.delete_service(service_id)
    await session.commit()
    api_logger.info(f"Service deleted by admin: {service_id}")
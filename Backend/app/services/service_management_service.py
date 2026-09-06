"""
Service management service for categories and services.
"""

from typing import Optional, List, Dict, Any
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.service_category import ServiceCategory
from app.models.service import Service
from app.repositories.service_category_repository import ServiceCategoryRepository
from app.repositories.service_repository import ServiceRepository
from app.core.exceptions import NotFoundError, ConflictError, ValidationError
from app.core.logging import app_logger


class ServiceManagementService:
    """Service for managing service categories and services."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.category_repo = ServiceCategoryRepository(session)
        self.service_repo = ServiceRepository(session)

    # ----- Category Management -----

    async def create_category(self, data: Dict[str, Any]) -> ServiceCategory:
        """Create a new service category."""
        # Check if category name exists
        if await self.category_repo.exists(data["name"]):
            raise ConflictError(f"Category '{data['name']}' already exists")

        # Generate slug
        data["slug"] = self._generate_slug(data["name"])

        # Validate parent if provided
        if data.get("parent_id"):
            parent = await self.category_repo.get(data["parent_id"])
            if not parent:
                raise NotFoundError("Parent category", str(data["parent_id"]))
            if not parent.is_active:
                raise ValidationError("Cannot add child to inactive category")

        category = await self.category_repo.create(data)
        await self.session.flush()

        app_logger.info(f"Service category created: {category.name} (ID: {category.id})")
        return category

    async def get_category(self, category_id: UUID) -> ServiceCategory:
        """Get category by ID."""
        category = await self.category_repo.get(category_id)
        if not category:
            raise NotFoundError("Category", str(category_id))
        return category

    async def get_category_by_slug(self, slug: str) -> ServiceCategory:
        """Get category by slug."""
        category = await self.category_repo.get_by_slug(slug)
        if not category:
            raise NotFoundError("Category", slug)
        return category

    async def get_categories(self, active_only: bool = True) -> List[ServiceCategory]:
        """Get all categories."""
        return await self.category_repo.get_all(active_only)

    async def get_category_hierarchy(self, active_only: bool = True) -> List[ServiceCategory]:
        """Get category hierarchy."""
        return await self.category_repo.get_hierarchy(active_only)

    async def update_category(self, category_id: UUID, data: Dict[str, Any]) -> ServiceCategory:
        """Update category."""
        category = await self.category_repo.get(category_id)
        if not category:
            raise NotFoundError("Category", str(category_id))

        # Check name conflict
        if "name" in data and data["name"] != category.name:
            if await self.category_repo.exists(data["name"]):
                raise ConflictError(f"Category '{data['name']}' already exists")
            data["slug"] = self._generate_slug(data["name"])

        # Validate parent if changing
        if "parent_id" in data and data["parent_id"] != category.parent_id:
            if data["parent_id"]:
                # Check for circular reference
                if data["parent_id"] == category_id:
                    raise ValidationError("Category cannot be its own parent")
                # Check if parent exists
                parent = await self.category_repo.get(data["parent_id"])
                if not parent:
                    raise NotFoundError("Parent category", str(data["parent_id"]))

        updated = await self.category_repo.update(category_id, data)
        await self.session.flush()

        app_logger.info(f"Category updated: {updated.name} (ID: {updated.id})")
        return updated

    async def delete_category(self, category_id: UUID) -> bool:
        """Delete category (soft delete)."""
        category = await self.category_repo.get(category_id)
        if not category:
            raise NotFoundError("Category", str(category_id))

        # Check if category has services
        service_count = await self.category_repo.count_services(category_id)
        if service_count > 0:
            raise ValidationError(f"Cannot delete category with {service_count} services. Remove services first.")

        # Check if category has active children
        children = await self.category_repo.get_children(category_id)
        active_children = [c for c in children if c.is_active]
        if active_children:
            raise ValidationError(f"Cannot delete category with {len(active_children)} active subcategories.")

        result = await self.category_repo.delete(category_id)
        await self.session.flush()

        app_logger.info(f"Category deleted: {category.name} (ID: {category.id})")
        return result

    # ----- Service Management -----

    async def create_service(self, data: Dict[str, Any]) -> Service:
        """Create a new service."""
        # Validate category
        category = await self.category_repo.get(data["category_id"])
        if not category:
            raise NotFoundError("Category", str(data["category_id"]))
        if not category.is_active:
            raise ValidationError("Cannot add service to inactive category")

        # Check if service name exists in category
        if await self.service_repo.exists(data["name"], data["category_id"]):
            raise ConflictError(f"Service '{data['name']}' already exists in this category")

        # Generate slug
        data["slug"] = self._generate_slug(f"{category.slug}-{data['name']}")

        service = await self.service_repo.create(data)
        await self.session.flush()

        app_logger.info(f"Service created: {service.name} (ID: {service.id})")
        return service

    async def get_service(self, service_id: UUID) -> Service:
        """Get service by ID."""
        service = await self.service_repo.get(service_id)
        if not service:
            raise NotFoundError("Service", str(service_id))
        return service

    async def get_service_by_slug(self, slug: str) -> Service:
        """Get service by slug."""
        service = await self.service_repo.get_by_slug(slug)
        if not service:
            raise NotFoundError("Service", slug)
        return service

    async def get_services_by_category(self, category_id: UUID, active_only: bool = True) -> List[Service]:
        """Get services by category."""
        category = await self.category_repo.get(category_id)
        if not category:
            raise NotFoundError("Category", str(category_id))
        return await self.service_repo.get_by_category(category_id, active_only)

    async def get_services_by_category_hierarchy(self, category_id: UUID) -> List[Service]:
        """Get services in category and all subcategories."""
        category = await self.category_repo.get(category_id)
        if not category:
            raise NotFoundError("Category", str(category_id))
        return await self.service_repo.get_by_category_hierarchy(category_id)

    async def get_all_services(self, active_only: bool = True) -> List[Service]:
        """Get all services."""
        return await self.service_repo.get_all(active_only)

    async def search_services(self, query: str, category_id: Optional[UUID] = None) -> List[Service]:
        """Search services."""
        return await self.service_repo.search(query, category_id)

    async def update_service(self, service_id: UUID, data: Dict[str, Any]) -> Service:
        """Update service."""
        service = await self.service_repo.get(service_id)
        if not service:
            raise NotFoundError("Service", str(service_id))

        # Validate category if changing
        if "category_id" in data and data["category_id"] != service.category_id:
            category = await self.category_repo.get(data["category_id"])
            if not category:
                raise NotFoundError("Category", str(data["category_id"]))
            if not category.is_active:
                raise ValidationError("Cannot move service to inactive category")

        updated = await self.service_repo.update(service_id, data)
        await self.session.flush()

        app_logger.info(f"Service updated: {updated.name} (ID: {updated.id})")
        return updated

    async def delete_service(self, service_id: UUID) -> bool:
        """Delete service (soft delete)."""
        service = await self.service_repo.get(service_id)
        if not service:
            raise NotFoundError("Service", str(service_id))

        # Check if service is being used by providers
        from app.repositories.provider_service_repository import ProviderServiceRepository
        ps_repo = ProviderServiceRepository(self.session)
        provider_services = await ps_repo.get_by_service(service_id)
        if provider_services:
            active_ps = [ps for ps in provider_services if ps.is_active]
            if active_ps:
                raise ValidationError(
                    f"Cannot delete service that is being offered by {len(active_ps)} providers. "
                    "Remove the service from providers first."
                )

        result = await self.service_repo.delete(service_id)
        await self.session.flush()

        app_logger.info(f"Service deleted: {service.name} (ID: {service.id})")
        return result

    # ----- Utility Methods -----

    def _generate_slug(self, text: str) -> str:
        """Generate URL-friendly slug."""
        import re
        # Convert to lowercase, replace spaces with hyphens
        slug = text.lower().strip()
        slug = re.sub(r'[^\w\s-]', '', slug)
        slug = re.sub(r'[\s_-]+', '-', slug)
        slug = re.sub(r'^-+|-+$', '', slug)
        return slug
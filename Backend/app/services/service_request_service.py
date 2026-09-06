"""
Service request service for request management.
"""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID
from datetime import datetime, timedelta

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.service_request import ServiceRequest, RequestStatus
from app.models.request_image import RequestImage
from app.models.user import UserRole
from app.repositories.service_request_repository import ServiceRequestRepository
from app.repositories.request_image_repository import RequestImageRepository
from app.repositories.customer_repository import CustomerRepository
from app.repositories.service_repository import ServiceRepository
from app.repositories.provider_repository import ProviderRepository
from app.core.exceptions import NotFoundError, ValidationError, ConflictError, ForbiddenError
from app.core.logging import app_logger


class ServiceRequestService:
    """Service for service request management."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.request_repo = ServiceRequestRepository(session)
        self.image_repo = RequestImageRepository(session)
        self.customer_repo = CustomerRepository(session)
        self.service_repo = ServiceRepository(session)
        self.provider_repo = ProviderRepository(session)

    # ----- Request Management -----

    async def create_request(self, customer_id: UUID, data: Dict[str, Any]) -> ServiceRequest:
        """Create a new service request."""
        # Get customer
        customer = await self.customer_repo.get_by_user(customer_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={customer_id}")

        # Validate service
        service = await self.service_repo.get(data["service_id"])
        if not service:
            raise NotFoundError("Service", str(data["service_id"]))

        if not service.is_active:
            raise ValidationError("Service is not active")

        # Create request
        request_data = {
            "customer_id": customer.id,
            **data
        }
        request = await self.request_repo.create(request_data)
        await self.session.flush()

        app_logger.info(f"Service request created: {request.id} by customer {customer_id}")
        return request

    async def get_request(self, request_id: UUID, user_id: UUID, user_role: UserRole) -> ServiceRequest:
        """Get a request with authorization check."""
        request = await self.request_repo.get_with_details(request_id)
        if not request:
            raise NotFoundError("Request", str(request_id))

        # Check authorization
        customer = await self.customer_repo.get_by_user(user_id)
        if user_role == UserRole.CUSTOMER:
            if not customer or request.customer_id != customer.id:
                raise ForbiddenError("You don't have permission to view this request")
        elif user_role in [UserRole.SERVICE_PROVIDER, UserRole.CAREGIVER]:
            # Providers can only view published requests
            if not request.is_active:
                raise ForbiddenError("This request is not available for bidding")
            # Check if provider offers the service
            provider = await self.provider_repo.get_by_user(user_id)
            if provider:
                provider_services = await self.session.execute(
                    select(ProviderService).where(
                        and_(
                            ProviderService.provider_id == provider.id,
                            ProviderService.service_id == request.service_id,
                            ProviderService.is_active == True
                        )
                    )
                )
                if not provider_services.scalar_one_or_none():
                    raise ForbiddenError("You don't offer this service")
            else:
                raise ForbiddenError("Provider profile not found")

        return request

    async def update_request(self, request_id: UUID, user_id: UUID, data: Dict[str, Any]) -> ServiceRequest:
        """Update a service request."""
        # Get request with authorization
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        request = await self.request_repo.get(request_id)
        if not request:
            raise NotFoundError("Request", str(request_id))

        if request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to update this request")

        if not request.is_editable:
            raise ValidationError(f"Cannot update request in '{request.status}' status")

        # Validate service if changing
        if "service_id" in data and data["service_id"] != request.service_id:
            service = await self.service_repo.get(data["service_id"])
            if not service:
                raise NotFoundError("Service", str(data["service_id"]))
            if not service.is_active:
                raise ValidationError("Service is not active")

        updated = await self.request_repo.update(request_id, data)
        await self.session.flush()

        app_logger.info(f"Service request updated: {request_id}")
        return updated

    async def publish_request(
        self,
        request_id: UUID,
        user_id: UUID,
        expires_in_hours: int = 48
    ) -> ServiceRequest:
        """Publish a service request."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        request = await self.request_repo.get(request_id)
        if not request:
            raise NotFoundError("Request", str(request_id))

        if request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to publish this request")

        if request.status == RequestStatus.PUBLISHED:
            raise ConflictError("Request is already published")

        if request.status != RequestStatus.DRAFT:
            raise ValidationError(f"Cannot publish request in '{request.status}' status")

        # Check if customer has any active requests
        active_count = await self.request_repo.count_active_by_customer(customer.id)
        if active_count >= 5:
            raise ValidationError("You have too many active requests. Please wait for some to complete.")

        # Check if request has required fields
        if not request.service_id:
            raise ValidationError("Service is required")
        if not request.preferred_date:
            raise ValidationError("Preferred date is required")

        # Publish request
        published = await self.request_repo.publish(request_id, expires_in_hours)
        await self.session.flush()

        app_logger.info(f"Service request published: {request_id} by customer {user_id}")
        return published

    async def cancel_request(self, request_id: UUID, user_id: UUID, reason: str) -> ServiceRequest:
        """Cancel a service request."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        request = await self.request_repo.get(request_id)
        if not request:
            raise NotFoundError("Request", str(request_id))

        if request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to cancel this request")

        if not request.can_cancel:
            raise ValidationError(f"Cannot cancel request in '{request.status}' status")

        cancelled = await self.request_repo.cancel(request_id, reason)
        await self.session.flush()

        app_logger.info(f"Service request cancelled: {request_id} by customer {user_id}")
        return cancelled

    async def get_customer_requests(
        self,
        user_id: UUID,
        status: Optional[RequestStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceRequest], int]:
        """Get requests for a customer."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        return await self.request_repo.get_by_customer(customer.id, status, limit, offset)

    async def get_available_requests(
        self,
        user_id: UUID,
        service_id: Optional[UUID] = None,
        category_id: Optional[UUID] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceRequest], int]:
        """Get available requests for a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        # Get requests that match provider's services
        return await self.request_repo.get_by_provider(provider.id, None, limit, offset)

    async def get_public_requests(
        self,
        service_id: Optional[UUID] = None,
        category_id: Optional[UUID] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceRequest], int]:
        """Get public requests (published/quoting)."""
        return await self.request_repo.get_published_requests(
            service_id, category_id, limit, offset
        )

    async def check_eligibility(self, request_id: UUID, provider_id: UUID) -> bool:
        """Check if a provider is eligible to bid on a request."""
        request = await self.request_repo.get(request_id)
        if not request:
            return False

        if not request.is_active:
            return False

        # Check if provider offers the service
        provider = await self.provider_repo.get(provider_id)
        if not provider or not provider.is_eligible:
            return False

        # Check if provider offers this service
        from app.models.provider_service import ProviderService
        ps = await self.session.execute(
            select(ProviderService).where(
                and_(
                    ProviderService.provider_id == provider_id,
                    ProviderService.service_id == request.service_id,
                    ProviderService.is_active == True
                )
            )
        )
        return ps.scalar_one_or_none() is not None

    # ----- Request Images -----

    async def add_image(
        self,
        request_id: UUID,
        user_id: UUID,
        file_path: str,
        file_name: str,
        file_size: int,
        mime_type: str,
        is_primary: bool = False
    ) -> RequestImage:
        """Add an image to a request."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        request = await self.request_repo.get(request_id)
        if not request:
            raise NotFoundError("Request", str(request_id))

        if request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to add images to this request")

        # Check image limit (max 10)
        count = await self.image_repo.count_by_request(request_id)
        if count >= 10:
            raise ValidationError("Maximum 10 images allowed per request")

        # If this is the first image, make it primary
        if count == 0:
            is_primary = True

        image_data = {
            "request_id": request_id,
            "file_path": file_path,
            "file_name": file_name,
            "file_size": file_size,
            "mime_type": mime_type,
            "is_primary": is_primary
        }

        if is_primary:
            # Unset other primary images
            await self.image_repo.set_primary(None)  # Will implement properly
            # For now, just set all to False
            from sqlalchemy import update
            await self.session.execute(
                update(RequestImage)
                .where(RequestImage.request_id == request_id)
                .values(is_primary=False)
            )

        image = await self.image_repo.create(image_data)
        await self.session.flush()

        app_logger.info(f"Image added to request: {request_id}")
        return image

    async def remove_image(self, image_id: UUID, user_id: UUID) -> bool:
        """Remove an image from a request."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        image = await self.image_repo.get(image_id)
        if not image:
            raise NotFoundError("Image", str(image_id))

        request = await self.request_repo.get(image.request_id)
        if not request or request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to remove this image")

        result = await self.image_repo.delete(image_id)
        await self.session.flush()

        app_logger.info(f"Image removed from request: {image_id}")
        return result

    async def set_primary_image(self, image_id: UUID, user_id: UUID) -> RequestImage:
        """Set an image as primary."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        image = await self.image_repo.get(image_id)
        if not image:
            raise NotFoundError("Image", str(image_id))

        request = await self.request_repo.get(image.request_id)
        if not request or request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to modify this image")

        updated = await self.image_repo.set_primary(image_id)
        await self.session.flush()

        app_logger.info(f"Primary image set: {image_id}")
        return updated
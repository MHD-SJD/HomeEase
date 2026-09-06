"""
Provider service for provider management.
"""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID
from datetime import time, datetime

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.service_provider import ServiceProvider, VerificationStatus
from app.models.user import User, UserRole
from app.models.provider_service import ProviderService
from app.models.provider_availability import ProviderAvailability
from app.models.provider_document import ProviderDocument, DocumentType, DocumentStatus
from app.models.provider_location import ProviderLocation
from app.repositories.provider_repository import ProviderRepository
from app.repositories.user_repository import UserRepository
from app.repositories.provider_service_repository import ProviderServiceRepository
from app.repositories.provider_availability_repository import ProviderAvailabilityRepository
from app.repositories.service_repository import ServiceRepository
from app.core.exceptions import NotFoundError, ConflictError, ValidationError, ForbiddenError
from app.core.logging import app_logger


class ProviderService:
    """Service for provider management."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.provider_repo = ProviderRepository(session)
        self.user_repo = UserRepository(session)
        self.provider_service_repo = ProviderServiceRepository(session)
        self.provider_availability_repo = ProviderAvailabilityRepository(session)
        self.service_repo = ServiceRepository(session)

    # ----- Provider Profile -----

    async def create_provider_profile(self, user_id: UUID, data: Dict[str, Any]) -> ServiceProvider:
        """Create a provider profile for a user."""
        user = await self.user_repo.get(user_id)
        if not user:
            raise NotFoundError("User", str(user_id))

        if user.role not in [UserRole.SERVICE_PROVIDER, UserRole.CAREGIVER]:
            raise ValidationError("User must have SERVICE_PROVIDER or CAREGIVER role")

        existing = await self.provider_repo.get_by_user(user_id)
        if existing:
            raise ConflictError("Provider profile already exists")

        provider = await self.provider_repo.create(user_id, data)
        await self.session.flush()

        app_logger.info(f"Provider profile created for user: {user_id}")
        return provider

    async def get_provider_profile(self, user_id: UUID) -> ServiceProvider:
        """Get provider profile for a user."""
        provider = await self.provider_repo.get_by_user_with_details(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")
        return provider

    async def get_provider_profile_by_id(self, provider_id: UUID) -> ServiceProvider:
        """Get provider profile by ID."""
        provider = await self.provider_repo.get_with_details(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))
        return provider

    async def get_public_provider_profile(self, provider_id: UUID) -> ServiceProvider:
        """Get public provider profile (for customers)."""
        provider = await self.provider_repo.get_with_details(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        if not provider.is_eligible:
            raise ForbiddenError("Provider is not currently available")

        return provider

    async def update_provider_profile(self, user_id: UUID, data: Dict[str, Any]) -> ServiceProvider:
        """Update provider profile."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        # Separate provider and user fields
        provider_data = {}
        user_data = {}

        for key, value in data.items():
            if hasattr(ServiceProvider, key):
                provider_data[key] = value
            elif key == "full_name" and hasattr(User, key):
                user_data[key] = value

        if provider_data:
            provider = await self.provider_repo.update(provider.id, provider_data)

        if user_data:
            await self.user_repo.update(user_id, user_data)

        await self.session.flush()
        await self.session.refresh(provider)

        app_logger.info(f"Provider profile updated for user: {user_id}")
        return provider

    async def update_availability_status(self, user_id: UUID, is_available: bool) -> ServiceProvider:
        """Update provider availability status."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        provider = await self.provider_repo.update(provider.id, {"is_available": is_available})
        await self.session.flush()

        app_logger.info(f"Provider availability updated: {provider.id} -> {is_available}")
        return provider

    # ----- Provider Services -----

    async def add_provider_service(self, user_id: UUID, service_id: UUID, data: Dict[str, Any]) -> ProviderService:
        """Add a service to a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        # Check if service exists
        service = await self.service_repo.get(service_id)
        if not service:
            raise NotFoundError("Service", str(service_id))

        # Check if already added
        existing = await self.provider_service_repo.get_by_provider_and_service(provider.id, service_id)
        if existing:
            raise ConflictError("Service already added to provider")

        provider_service = await self.provider_service_repo.create(provider.id, data)
        await self.session.flush()

        app_logger.info(f"Service {service_id} added to provider {provider.id}")
        return provider_service

    async def get_provider_services(self, user_id: UUID) -> List[ProviderService]:
        """Get all services for a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        return await self.provider_service_repo.get_by_provider(provider.id)

    async def update_provider_service(
        self,
        user_id: UUID,
        provider_service_id: UUID,
        data: Dict[str, Any]
    ) -> ProviderService:
        """Update a provider service."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        provider_service = await self.provider_service_repo.get(provider_service_id)
        if not provider_service or provider_service.provider_id != provider.id:
            raise NotFoundError("Provider service", str(provider_service_id))

        updated = await self.provider_service_repo.update(provider_service_id, data)
        await self.session.flush()

        app_logger.info(f"Provider service updated: {provider_service_id}")
        return updated

    async def remove_provider_service(self, user_id: UUID, provider_service_id: UUID) -> bool:
        """Remove a service from a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        provider_service = await self.provider_service_repo.get(provider_service_id)
        if not provider_service or provider_service.provider_id != provider.id:
            raise NotFoundError("Provider service", str(provider_service_id))

        result = await self.provider_service_repo.delete(provider_service_id)
        await self.session.flush()

        app_logger.info(f"Provider service removed: {provider_service_id}")
        return result

    # ----- Provider Availability -----

    async def add_availability(self, user_id: UUID, data: Dict[str, Any]) -> ProviderAvailability:
        """Add availability slot for a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        # Check if availability already exists for this day
        existing = await self.provider_availability_repo.get_by_provider_and_day(
            provider.id, data["day_of_week"]
        )
        if existing:
            raise ConflictError(f"Availability already exists for day {data['day_of_week']}")

        availability = await self.provider_availability_repo.create(provider.id, data)
        await self.session.flush()

        app_logger.info(f"Availability added for provider {provider.id}")
        return availability

    async def get_availability(self, user_id: UUID) -> List[ProviderAvailability]:
        """Get all availability for a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        return await self.provider_availability_repo.get_by_provider(provider.id)

    async def get_public_availability(self, provider_id: UUID) -> List[ProviderAvailability]:
        """Get public availability for a provider."""
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        return await self.provider_availability_repo.get_by_provider(provider_id)

    async def update_availability(
        self,
        user_id: UUID,
        availability_id: UUID,
        data: Dict[str, Any]
    ) -> ProviderAvailability:
        """Update availability slot."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        availability = await self.provider_availability_repo.get(availability_id)
        if not availability or availability.provider_id != provider.id:
            raise NotFoundError("Availability", str(availability_id))

        updated = await self.provider_availability_repo.update(availability_id, data)
        await self.session.flush()

        app_logger.info(f"Availability updated: {availability_id}")
        return updated

    async def remove_availability(self, user_id: UUID, availability_id: UUID) -> bool:
        """Remove availability slot."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        availability = await self.provider_availability_repo.get(availability_id)
        if not availability or availability.provider_id != provider.id:
            raise NotFoundError("Availability", str(availability_id))

        result = await self.provider_availability_repo.delete(availability_id)
        await self.session.flush()

        app_logger.info(f"Availability removed: {availability_id}")
        return result

    async def bulk_update_availability(self, user_id: UUID, availabilities: List[Dict[str, Any]]) -> List[ProviderAvailability]:
        """Bulk update availability for a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        # Remove existing availability
        await self.provider_availability_repo.delete_by_provider(provider.id)

        # Create new availability slots
        created = []
        for data in availabilities:
            avail = await self.provider_availability_repo.create(provider.id, data)
            created.append(avail)

        await self.session.flush()

        app_logger.info(f"Bulk availability updated for provider {provider.id}")
        return created

    # ----- Provider Discovery -----

    async def search_public_providers(
        self,
        service_id: Optional[UUID] = None,
        category_id: Optional[UUID] = None,
        latitude: Optional[float] = None,
        longitude: Optional[float] = None,
        radius: Optional[int] = 10,
        rating_min: Optional[float] = None,
        experience_min: Optional[int] = None,
        price_min: Optional[float] = None,
        price_max: Optional[float] = None,
        query: Optional[str] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceProvider], int]:
        """Search for public providers with filters."""
        # Only return eligible providers
        providers, total = await self.provider_repo.search_providers(
            service_id=service_id,
            category_id=category_id,
            latitude=latitude,
            longitude=longitude,
            radius=radius,
            rating_min=rating_min,
            experience_min=experience_min,
            price_min=price_min,
            price_max=price_max,
            is_available=True,
            is_verified=True,
            query_term=query,
            limit=limit,
            offset=offset
        )
        return providers, total

    async def get_eligible_providers_for_service(
        self,
        service_id: UUID,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceProvider], int]:
        """Get eligible providers for a specific service."""
        return await self.provider_repo.get_eligible_providers(
            service_id=service_id,
            limit=limit,
            offset=offset
        )

    async def count_eligible_providers(self, service_id: UUID) -> int:
        """Count eligible providers for a service."""
        return await self.provider_repo.count_eligible_providers(service_id)

    # ----- Provider Documents -----

    async def add_document(
        self,
        user_id: UUID,
        document_type: DocumentType,
        file_path: str,
        file_name: str,
        file_size: int,
        mime_type: str
    ) -> ProviderDocument:
        """Add a document for a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        # Validate file
        if file_size > 10 * 1024 * 1024:  # 10MB
            raise ValidationError("File size exceeds 10MB limit")

        allowed_types = ["image/jpeg", "image/png", "image/webp", "application/pdf"]
        if mime_type not in allowed_types:
            raise ValidationError(f"Unsupported file type. Allowed: {', '.join(allowed_types)}")

        document = ProviderDocument(
            provider_id=provider.id,
            document_type=document_type,
            file_path=file_path,
            file_name=file_name,
            file_size=file_size,
            mime_type=mime_type,
            status=DocumentStatus.PENDING
        )
        self.session.add(document)
        await self.session.flush()
        await self.session.refresh(document)

        app_logger.info(f"Document added for provider {provider.id}: {document_type}")
        return document

    async def get_documents(self, user_id: UUID) -> List[ProviderDocument]:
        """Get all documents for a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        # Load documents relationship
        await self.session.refresh(provider, ["documents"])
        return provider.documents

    # ----- Verification -----

    async def submit_for_verification(self, user_id: UUID) -> ServiceProvider:
        """Submit provider for verification."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        if provider.verification_status == VerificationStatus.VERIFIED:
            raise ValidationError("Provider is already verified")

        # Check if provider has required documents
        await self.session.refresh(provider, ["documents"])
        required_docs = [DocumentType.ID_PROOF, DocumentType.BUSINESS_LICENSE]
        has_required = all(
            any(d.document_type == req and d.status == DocumentStatus.VERIFIED
                for d in provider.documents)
            for req in required_docs
        )

        if not has_required:
            raise ValidationError("Missing required verification documents")

        provider = await self.provider_repo.update_verification_status(
            provider.id,
            VerificationStatus.UNDER_REVIEW
        )
        await self.session.flush()

        app_logger.info(f"Provider submitted for verification: {provider.id}")
        return provider

    # ----- Provider Location -----

    async def update_location(self, user_id: UUID, latitude: float, longitude: float, accuracy: Optional[float] = None):
        """Update provider's current location."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        # Get or create location
        location = await self.session.execute(
            select(ProviderLocation).where(ProviderLocation.provider_id == provider.id)
        )
        location = location.scalar_one_or_none()

        if location:
            location.latitude = latitude
            location.longitude = longitude
            location.accuracy = accuracy
            location.last_updated = datetime.utcnow()
        else:
            location = ProviderLocation(
                provider_id=provider.id,
                latitude=latitude,
                longitude=longitude,
                accuracy=accuracy
            )
            self.session.add(location)

        await self.session.flush()

        app_logger.debug(f"Location updated for provider {provider.id}")
        return location

    async def get_location(self, user_id: UUID) -> Optional[ProviderLocation]:
        """Get provider's current location."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        location = await self.session.execute(
            select(ProviderLocation).where(ProviderLocation.provider_id == provider.id)
        )
        return location.scalar_one_or_none()
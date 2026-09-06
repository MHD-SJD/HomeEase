"""
Quick booking service for fast provider matching and booking.
"""

from typing import Optional, List, Dict, Any
from uuid import UUID
from datetime import datetime, timedelta

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import UserRole
from app.models.service_provider import ServiceProvider
from app.models.service import Service
from app.models.provider_service import ProviderService
from app.repositories.provider_repository import ProviderRepository
from app.repositories.service_repository import ServiceRepository
from app.repositories.user_repository import UserRepository
from app.services.matching_engine import MatchingEngine
from app.services.location_service import LocationService
from app.core.exceptions import NotFoundError, ValidationError, ConflictError
from app.core.logging import app_logger


class QuickBookingService:
    """Service for quick booking operations."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.provider_repo = ProviderRepository(session)
        self.service_repo = ServiceRepository(session)
        self.user_repo = UserRepository(session)
        self.matching_engine = MatchingEngine(session)
        self.location_service = LocationService(session)

    async def find_recommended_providers(
        self,
        service_id: UUID,
        customer_lat: float,
        customer_lng: float,
        scheduled_date: str,
        scheduled_time: str,
        max_price: Optional[float] = None,
        preferred_provider_id: Optional[UUID] = None,
        radius: int = 10,
        limit: int = 5
    ) -> List[Dict[str, Any]]:
        """
        Find and rank recommended providers for quick booking.
        """
        # Validate service exists
        service = await self.service_repo.get(service_id)
        if not service:
            raise NotFoundError("Service", str(service_id))

        if not service.is_active:
            raise ValidationError("Service is not active")

        # Get matched providers
        matches = await self.matching_engine.match_providers(
            service_id=service_id,
            customer_lat=customer_lat,
            customer_lng=customer_lng,
            max_price=max_price,
            scheduled_time=scheduled_time,
            radius_km=radius,
            limit=limit * 2  # Get more for filtering
        )

        if not matches:
            return []

        # If preferred provider is specified, prioritize them
        if preferred_provider_id:
            # Find preferred provider in matches
            preferred_match = None
            for match in matches:
                if match["provider_id"] == preferred_provider_id:
                    preferred_match = match
                    break

            if preferred_match:
                # Remove preferred from matches
                matches = [m for m in matches if m["provider_id"] != preferred_provider_id]
                # Add preferred at the top
                matches.insert(0, preferred_match)

        # Format response
        results = []
        for match in matches[:limit]:
            provider = await self.provider_repo.get(match["provider_id"])
            if not provider:
                continue

            # Calculate estimated arrival time
            estimated_arrival = None
            if match.get("distance_km"):
                estimated_arrival = int(match["distance_km"] * 2)  # Rough estimate

            results.append({
                "provider_id": provider.id,
                "display_name": provider.display_name,
                "company_name": provider.company_name,
                "profile_image": provider.profile_image,
                "rating_avg": float(provider.rating_avg) if provider.rating_avg else 0,
                "jobs_completed": provider.jobs_completed,
                "hourly_rate": float(provider.hourly_rate) if provider.hourly_rate else None,
                "distance_km": match.get("distance_km"),
                "match_score": match.get("score", 0),
                "match_reasons": match.get("reasons", []),
                "price_estimate": match.get("price_estimate"),
                "estimated_arrival_minutes": estimated_arrival
            })

        return results

    async def create_quick_booking(
        self,
        customer_id: UUID,
        service_id: UUID,
        provider_id: UUID,
        scheduled_date: str,
        scheduled_time: str,
        address: Optional[str] = None,
        description: Optional[str] = None,
        customer_notes: Optional[str] = None
    ) -> Dict[str, Any]:
        """
        Create a booking from quick booking.
        """
        # Validate customer
        customer = await self.user_repo.get(customer_id)
        if not customer:
            raise NotFoundError("Customer", str(customer_id))

        if customer.role != UserRole.CUSTOMER:
            raise ValidationError("User is not a customer")

        # Validate service
        service = await self.service_repo.get(service_id)
        if not service:
            raise NotFoundError("Service", str(service_id))

        # Validate provider
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        if not provider.is_eligible:
            raise ValidationError("Provider is not available")

        # Check if provider offers this service
        provider_services = await self.session.execute(
            select(ProviderService).where(
                and_(
                    ProviderService.provider_id == provider_id,
                    ProviderService.service_id == service_id,
                    ProviderService.is_active == True
                )
            )
        )
        ps = provider_services.scalar_one_or_none()
        if not ps:
            raise ValidationError("Provider does not offer this service")

        # Get price
        price = ps.price if ps.price else service.base_price
        if not price:
            raise ValidationError("Price not available for this service")

        # Check provider availability
        from app.models.provider_availability import ProviderAvailability
        from datetime import datetime

        try:
            time_obj = datetime.strptime(scheduled_time, "%H:%M").time()
            date_obj = datetime.strptime(scheduled_date, "%Y-%m-%d")
            day = date_obj.weekday()

            availability = await self.session.execute(
                select(ProviderAvailability).where(
                    and_(
                        ProviderAvailability.provider_id == provider_id,
                        ProviderAvailability.day_of_week == day,
                        ProviderAvailability.is_available == True,
                        ProviderAvailability.start_time <= time_obj,
                        ProviderAvailability.end_time > time_obj
                    )
                )
            )
            if not availability.scalar_one_or_none():
                raise ValidationError("Provider is not available at the requested time")
        except ValueError:
            raise ValidationError("Invalid date or time format")

        # Create booking (this will be fully implemented in Phase 9)
        # For now, return booking details
        booking = {
            "id": UUID(int=1),  # Placeholder
            "customer_id": customer_id,
            "provider_id": provider_id,
            "service_id": service_id,
            "scheduled_date": scheduled_date,
            "scheduled_time": scheduled_time,
            "agreed_price": float(price),
            "status": "PENDING_PROVIDER_ACCEPTANCE",
            "booking_type": "QUICK_BOOKING"
        }

        app_logger.info(f"Quick booking created for customer {customer_id} with provider {provider_id}")

        # Get provider details for response
        provider_user = await self.user_repo.get(provider.user_id)

        return {
            "booking_id": booking["id"],
            "provider_id": provider_id,
            "provider_name": provider_user.full_name if provider_user else "Unknown",
            "service_name": service.name,
            "scheduled_date": scheduled_date,
            "scheduled_time": scheduled_time,
            "agreed_price": float(price),
            "status": booking["status"],
            "estimated_arrival_minutes": None  # Will be calculated later
        }

    async def get_price_estimate(
        self,
        service_id: UUID,
        provider_id: UUID
    ) -> Dict[str, Any]:
        """Get price estimate for a service from a provider."""
        service = await self.service_repo.get(service_id)
        if not service:
            raise NotFoundError("Service", str(service_id))

        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        # Get provider service
        provider_services = await self.session.execute(
            select(ProviderService).where(
                and_(
                    ProviderService.provider_id == provider_id,
                    ProviderService.service_id == service_id,
                    ProviderService.is_active == True
                )
            )
        )
        ps = provider_services.scalar_one_or_none()

        if not ps:
            return {
                "service_id": service_id,
                "provider_id": provider_id,
                "price": float(service.base_price) if service.base_price else None,
                "is_available": False,
                "message": "Provider does not offer this service"
            }

        price = ps.price if ps.price else service.base_price

        return {
            "service_id": service_id,
            "provider_id": provider_id,
            "price": float(price) if price else None,
            "estimated_duration": ps.estimated_duration or service.estimated_duration,
            "is_available": True
        }
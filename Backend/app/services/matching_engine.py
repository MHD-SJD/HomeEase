"""
Matching engine for provider-customer matching with weighted scoring.
"""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID
from math import radians, sin, cos, sqrt, atan2

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.service_provider import ServiceProvider, VerificationStatus
from app.models.provider_service import ProviderService
from app.models.service import Service
from app.services.location_service import LocationService
from app.repositories.provider_repository import ProviderRepository
from app.core.logging import app_logger


class MatchReason:
    """Constants for match reasons."""
    HIGH_SERVICE_RELEVANCE = "High service relevance"
    EXACT_SERVICE_MATCH = "Exact service match"
    NEARBY = "Nearby"
    HIGHLY_RATED = "Highly rated"
    CURRENTLY_AVAILABLE = "Currently available"
    EXPERIENCED = "Experienced professional"
    GOOD_RESPONSE_TIME = "Quick response time"
    COMPETITIVE_PRICE = "Competitive pricing"
    HIGH_JOB_COMPLETION = "High job completion rate"


class MatchingEngine:
    """
    Matching engine for provider-customer matching.

    Uses weighted scoring algorithm to rank providers.
    Designed to be replaceable with ML model in the future.
    """

    # Weight configuration
    WEIGHTS = {
        "service_relevance": 0.25,
        "distance": 0.20,
        "availability": 0.15,
        "rating": 0.15,
        "experience": 0.10,
        "response_time": 0.08,
        "price": 0.07,
    }

    def __init__(self, session: AsyncSession):
        self.session = session
        self.location_service = LocationService(session)
        self.provider_repo = ProviderRepository(session)

    async def calculate_match_score(
        self,
        provider: ServiceProvider,
        service_id: UUID,
        customer_lat: float,
        customer_lng: float,
        max_price: Optional[float] = None,
        scheduled_time: Optional[str] = None,
    ) -> Dict[str, Any]:
        """
        Calculate match score for a single provider.
        """
        scores = {}
        reasons = []

        # 1. Service Relevance (25%)
        service_relevance = await self._calculate_service_relevance(provider, service_id)
        scores["service_relevance"] = service_relevance
        if service_relevance >= 90:
            reasons.append(MatchReason.HIGH_SERVICE_RELEVANCE)
        if service_relevance == 100:
            reasons.append(MatchReason.EXACT_SERVICE_MATCH)

        # 2. Distance (20%)
        distance_score, distance_km = await self._calculate_distance_score(
            provider, customer_lat, customer_lng
        )
        scores["distance"] = distance_score
        if distance_km and distance_km <= 3:
            reasons.append(MatchReason.NEARBY)

        # 3. Availability (15%)
        availability_score = await self._calculate_availability_score(provider, scheduled_time)
        scores["availability"] = availability_score
        if availability_score >= 80:
            reasons.append(MatchReason.CURRENTLY_AVAILABLE)

        # 4. Rating (15%)
        rating_score = self._calculate_rating_score(provider)
        scores["rating"] = rating_score
        if rating_score >= 80:
            reasons.append(MatchReason.HIGHLY_RATED)

        # 5. Experience (10%)
        experience_score = self._calculate_experience_score(provider)
        scores["experience"] = experience_score
        if experience_score >= 80:
            reasons.append(MatchReason.EXPERIENCED)

        # 6. Response Time (8%)
        response_time_score = self._calculate_response_time_score(provider)
        scores["response_time"] = response_time_score
        if response_time_score >= 80:
            reasons.append(MatchReason.GOOD_RESPONSE_TIME)

        # 7. Price (7%)
        price_score = self._calculate_price_score(provider, service_id, max_price)
        scores["price"] = price_score
        if price_score >= 80:
            reasons.append(MatchReason.COMPETITIVE_PRICE)

        # Calculate total score
        total_score = 0
        for key, weight in self.WEIGHTS.items():
            total_score += scores.get(key, 0) * weight

        # Round to 1 decimal
        total_score = round(total_score, 1)

        # Add completion rate reason if high
        if provider.jobs_completed > 50:
            reasons.append(MatchReason.HIGH_JOB_COMPLETION)

        # Limit to top 5 reasons
        reasons = reasons[:5]

        return {
            "provider_id": provider.id,
            "score": total_score,
            "distance_km": distance_km,
            "scores": scores,
            "reasons": reasons,
            "price_estimate": await self._estimate_price(provider, service_id),
        }

    async def match_providers(
        self,
        service_id: UUID,
        customer_lat: float,
        customer_lng: float,
        max_price: Optional[float] = None,
        scheduled_time: Optional[str] = None,
        radius_km: int = 20,
        limit: int = 10,
        min_score: float = 30.0,
    ) -> List[Dict[str, Any]]:
        """
        Match providers for a service request.
        Returns ranked list of providers with scores.
        """
        # Get eligible providers
        providers, total = await self.provider_repo.get_eligible_providers(
            service_id=service_id,
            limit=limit * 3,  # Get more for filtering
            offset=0
        )

        if not providers:
            return []

        # Calculate scores for each provider
        results = []
        for provider in providers:
            try:
                match_result = await self.calculate_match_score(
                    provider=provider,
                    service_id=service_id,
                    customer_lat=customer_lat,
                    customer_lng=customer_lng,
                    max_price=max_price,
                    scheduled_time=scheduled_time,
                )

                # Filter by minimum score
                if match_result["score"] >= min_score:
                    results.append(match_result)
            except Exception as e:
                app_logger.warning(f"Error calculating match score for provider {provider.id}: {str(e)}")
                continue

        # Sort by score descending
        results.sort(key=lambda x: x["score"], reverse=True)

        # Limit results
        return results[:limit]

    async def _calculate_service_relevance(self, provider: ServiceProvider, service_id: UUID) -> float:
        """Calculate service relevance score (0-100)."""
        # Check if provider offers the service
        provider_services = await self.session.execute(
            select(ProviderService).where(
                and_(
                    ProviderService.provider_id == provider.id,
                    ProviderService.service_id == service_id,
                    ProviderService.is_active == True
                )
            )
        )
        ps = provider_services.scalar_one_or_none()

        if ps:
            return 100.0

        # Check if provider offers any service in the same category
        service = await self.session.get(Service, service_id)
        if service:
            provider_services = await self.session.execute(
                select(ProviderService).where(
                    and_(
                        ProviderService.provider_id == provider.id,
                        ProviderService.service.has(category_id=service.category_id),
                        ProviderService.is_active == True
                    )
                )
            )
            if provider_services.scalar_one_or_none():
                return 75.0

        return 0.0

    async def _calculate_distance_score(self, provider: ServiceProvider, customer_lat: float, customer_lng: float) -> Tuple[float, Optional[float]]:
        """Calculate distance score (0-100)."""
        # Get provider location
        from app.models.provider_location import ProviderLocation
        location = await self.session.execute(
            select(ProviderLocation).where(ProviderLocation.provider_id == provider.id)
        )
        location = location.scalar_one_or_none()

        if not location:
            return 50.0, None  # Default if no location

        distance_km = LocationService.calculate_distance(
            customer_lat,
            customer_lng,
            float(location.latitude),
            float(location.longitude)
        )

        # Score: 100 for 0km, 0 for 20km+
        max_distance = 20
        if distance_km >= max_distance:
            score = 0
        else:
            score = 100 * (1 - (distance_km / max_distance))

        return round(score, 1), round(distance_km, 1)

    async def _calculate_availability_score(self, provider: ServiceProvider, scheduled_time: Optional[str] = None) -> float:
        """Calculate availability score (0-100)."""
        if not provider.is_available:
            return 0.0

        # Check availability for specific time if provided
        if scheduled_time:
            from app.models.provider_availability import ProviderAvailability
            from datetime import datetime

            try:
                # Parse time
                time_obj = datetime.strptime(scheduled_time, "%H:%M").time()
                day = datetime.now().weekday()

                # Check if provider is available at this time
                availability = await self.session.execute(
                    select(ProviderAvailability).where(
                        and_(
                            ProviderAvailability.provider_id == provider.id,
                            ProviderAvailability.day_of_week == day,
                            ProviderAvailability.is_available == True,
                            ProviderAvailability.start_time <= time_obj,
                            ProviderAvailability.end_time > time_obj
                        )
                    )
                )
                if availability.scalar_one_or_none():
                    return 100.0
                else:
                    return 0.0
            except:
                pass

        # If no specific time, check if they have any availability
        from app.models.provider_availability import ProviderAvailability
        availability = await self.session.execute(
            select(ProviderAvailability).where(
                and_(
                    ProviderAvailability.provider_id == provider.id,
                    ProviderAvailability.is_available == True
                )
            )
        )
        if availability.scalar_one_or_none():
            return 100.0

        return 50.0

    def _calculate_rating_score(self, provider: ServiceProvider) -> float:
        """Calculate rating score (0-100)."""
        if provider.rating_count == 0:
            return 50.0  # Default for no ratings

        # Convert 0-5 rating to 0-100 scale
        return round((float(provider.rating_avg) / 5.0) * 100, 1)

    def _calculate_experience_score(self, provider: ServiceProvider) -> float:
        """Calculate experience score (0-100)."""
        max_experience = 20
        experience_years = provider.experience_years

        # Cap at max_experience
        if experience_years >= max_experience:
            return 100.0

        # Scale: 0 years = 0, max_experience = 100
        score = (experience_years / max_experience) * 100

        # Bonus for jobs completed
        if provider.jobs_completed > 100:
            score = min(100, score + 10)
        elif provider.jobs_completed > 50:
            score = min(100, score + 5)

        return round(score, 1)

    def _calculate_response_time_score(self, provider: ServiceProvider) -> float:
        """Calculate response time score (0-100)."""
        if provider.response_time_avg is None:
            return 50.0  # Default

        # Score: <5 min = 100, >60 min = 0
        response_time = provider.response_time_avg
        if response_time <= 5:
            return 100.0
        elif response_time >= 60:
            return 0.0
        else:
            score = 100 * (1 - ((response_time - 5) / 55))
            return round(score, 1)

    def _calculate_price_score(self, provider: ServiceProvider, service_id: UUID, max_price: Optional[float] = None) -> float:
        """Calculate price score (0-100)."""
        if max_price is None:
            return 50.0  # Default if no budget constraint

        # Get provider price for this service
        provider_service = None
        for ps in provider.provider_services:
            if ps.service_id == service_id and ps.is_active:
                provider_service = ps
                break

        if not provider_service or provider_service.price is None:
            return 50.0

        price = float(provider_service.price)

        if price <= max_price:
            # Score: if within budget, higher score for lower price
            # 100 if 50% below max, 60 if at max
            ratio = price / max_price
            if ratio <= 0.5:
                return 100.0
            else:
                score = 60 + (40 * (1 - (ratio - 0.5) / 0.5))
                return round(score, 1)
        else:
            # Over budget: score decreases with price
            over_ratio = (price - max_price) / max_price
            if over_ratio >= 1:  # 100% over budget
                return 0.0
            else:
                score = 50 * (1 - over_ratio)
                return round(score, 1)

    async def _estimate_price(self, provider: ServiceProvider, service_id: UUID) -> Optional[float]:
        """Estimate price for a service from a provider."""
        for ps in provider.provider_services:
            if ps.service_id == service_id and ps.is_active:
                if ps.price is not None:
                    return float(ps.price)

                # Fall back to service base price
                service = await self.session.get(Service, service_id)
                if service and service.base_price:
                    return float(service.base_price)

        return None

    # ----- Interface for Future ML Integration -----

    async def match_with_ml(
        self,
        service_id: UUID,
        customer_lat: float,
        customer_lng: float,
        **kwargs
    ) -> List[Dict[str, Any]]:
        """
        Placeholder for ML-based matching.
        This method can be replaced with actual ML model inference.
        """
        # For now, use the weighted scoring algorithm
        return await self.match_providers(
            service_id=service_id,
            customer_lat=customer_lat,
            customer_lng=customer_lng,
            **kwargs
        )
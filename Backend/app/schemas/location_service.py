"""
Location service for geocoding, distance calculations, and nearby search.
"""

import math
from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID
from math import radians, sin, cos, sqrt, atan2

from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, and_, func

from app.models.service_provider import ServiceProvider, VerificationStatus
from app.models.customer_address import CustomerAddress
from app.models.provider_location import ProviderLocation
from app.repositories.provider_repository import ProviderRepository
from app.core.config import settings
from app.core.logging import app_logger
from app.core.exceptions import ValidationError


class LocationService:
    """Service for location operations."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.provider_repo = ProviderRepository(session)

    # ----- Distance Calculation -----

    @staticmethod
    def calculate_distance(
        lat1: float,
        lng1: float,
        lat2: float,
        lng2: float
    ) -> float:
        """
        Calculate distance between two points in kilometers using Haversine formula.
        """
        R = 6371  # Earth's radius in kilometers

        lat1_rad = radians(lat1)
        lat2_rad = radians(lat2)
        dlat = radians(lat2 - lat1)
        dlng = radians(lng2 - lng1)

        a = sin(dlat / 2) ** 2 + cos(lat1_rad) * cos(lat2_rad) * sin(dlng / 2) ** 2
        c = 2 * atan2(sqrt(a), sqrt(1 - a))

        return R * c

    @staticmethod
    def calculate_bounding_box(
        latitude: float,
        longitude: float,
        radius_km: float
    ) -> Dict[str, float]:
        """
        Calculate bounding box for a given location and radius.
        """
        # Approximate degree values
        lat_deg = radius_km / 111.0
        lng_deg = radius_km / (111.0 * math.cos(math.radians(latitude)))

        return {
            "lat_min": latitude - lat_deg,
            "lat_max": latitude + lat_deg,
            "lng_min": longitude - lng_deg,
            "lng_max": longitude + lng_deg
        }

    @staticmethod
    def is_within_radius(
        lat1: float,
        lng1: float,
        lat2: float,
        lng2: float,
        radius_km: float
    ) -> bool:
        """Check if point 2 is within radius of point 1."""
        distance = LocationService.calculate_distance(lat1, lng1, lat2, lng2)
        return distance <= radius_km

    @staticmethod
    def format_distance(distance_km: float) -> str:
        """Format distance for display."""
        if distance_km < 1:
            return f"{int(distance_km * 1000)}m"
        elif distance_km < 10:
            return f"{distance_km:.1f}km"
        else:
            return f"{int(distance_km)}km"

    # ----- Geocoding (Placeholder - would use Google Maps API) -----

    async def geocode_address(self, address: str, city: Optional[str] = None) -> Dict[str, Any]:
        """
        Geocode an address to coordinates.
        In production, this would use Google Maps Geocoding API.
        """
        # Placeholder implementation
        # In production:
        # 1. Call Google Maps Geocoding API
        # 2. Parse response
        # 3. Return coordinates and formatted address

        app_logger.warning("Geocoding is using placeholder implementation")

        # Mock response for testing
        return {
            "latitude": 6.9271,
            "longitude": 79.8612,
            "formatted_address": f"{address}, {city or 'Colombo'}, Sri Lanka",
            "place_id": "placeholder_id",
            "accuracy": "APPROXIMATE"
        }

    async def reverse_geocode(self, latitude: float, longitude: float) -> Dict[str, Any]:
        """
        Reverse geocode coordinates to address.
        In production, this would use Google Maps Geocoding API.
        """
        # Placeholder implementation
        app_logger.warning("Reverse geocoding is using placeholder implementation")

        return {
            "address": f"{latitude:.6f}, {longitude:.6f}",
            "city": "Colombo",
            "district": "Colombo",
            "country": "Sri Lanka",
            "formatted_address": f"Location at {latitude:.6f}, {longitude:.6f}",
            "place_id": "placeholder_id"
        }

    # ----- Nearby Provider Search -----

    async def find_nearby_providers(
        self,
        latitude: float,
        longitude: float,
        radius_km: int = 10,
        service_id: Optional[UUID] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceProvider], Dict[str, Any]]:
        """
        Find providers near a location.
        """
        # Build query
        conditions = [
            ServiceProvider.verification_status == VerificationStatus.VERIFIED,
            ServiceProvider.is_available == True,
            ServiceProvider.user.has(is_active=True)
        ]

        if service_id:
            from app.models.provider_service import ProviderService
            conditions.append(
                ServiceProvider.provider_services.any(
                    and_(
                        ProviderService.service_id == service_id,
                        ProviderService.is_active == True
                    )
                )
            )

        query = select(ServiceProvider).where(and_(*conditions))

        # Count total
        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        # Add pagination
        query = query.offset(offset).limit(limit)

        # Execute
        result = await self.session.execute(query)
        providers = result.scalars().all()

        # Calculate distances and add to providers
        provider_distances = []
        for provider in providers:
            # Get provider location
            location_query = select(ProviderLocation).where(
                ProviderLocation.provider_id == provider.id
            )
            loc_result = await self.session.execute(location_query)
            location = loc_result.scalar_one_or_none()

            distance = None
            if location:
                distance = self.calculate_distance(
                    latitude,
                    longitude,
                    float(location.latitude),
                    float(location.longitude)
                )

            provider_distances.append({
                "provider": provider,
                "distance": distance,
                "location": location
            })

        # Sort by distance
        provider_distances.sort(key=lambda x: x["distance"] if x["distance"] is not None else float("inf"))

        return (
            [p["provider"] for p in provider_distances],
            {
                "total": total,
                "limit": limit,
                "offset": offset,
                "distances": {str(p["provider"].id): p["distance"] for p in provider_distances}
            }
        )

    async def get_provider_location(self, provider_id: UUID) -> Optional[Dict[str, Any]]:
        """Get provider's current location."""
        query = select(ProviderLocation).where(
            ProviderLocation.provider_id == provider_id
        )
        result = await self.session.execute(query)
        location = result.scalar_one_or_none()

        if not location:
            return None

        return {
            "provider_id": provider_id,
            "latitude": float(location.latitude),
            "longitude": float(location.longitude),
            "accuracy": float(location.accuracy) if location.accuracy else None,
            "last_updated": location.last_updated.isoformat() if location.last_updated else None
        }

    async def get_customer_location(self, customer_id: UUID) -> Optional[Dict[str, Any]]:
        """Get customer's last known location."""
        from app.models.customer import Customer
        query = select(Customer).where(Customer.id == customer_id)
        result = await self.session.execute(query)
        customer = result.scalar_one_or_none()

        if not customer or not customer.last_latitude:
            return None

        return {
            "customer_id": customer_id,
            "latitude": float(customer.last_latitude),
            "longitude": float(customer.last_longitude),
            "last_updated": customer.last_location_updated.isoformat() if customer.last_location_updated else None
        }

    async def validate_address(self, address_data: Dict[str, Any]) -> Dict[str, Any]:
        """Validate and geocode address."""
        # Build full address
        parts = []
        if address_data.get("address_line1"):
            parts.append(address_data["address_line1"])
        if address_data.get("city"):
            parts.append(address_data["city"])
        if address_data.get("district"):
            parts.append(address_data["district"])
        if address_data.get("country"):
            parts.append(address_data["country"])

        full_address = ", ".join(parts)

        # Geocode the address
        geocode_result = await self.geocode_address(
            full_address,
            address_data.get("city")
        )

        return {
            **address_data,
            "latitude": geocode_result["latitude"],
            "longitude": geocode_result["longitude"],
            "formatted_address": geocode_result["formatted_address"],
            "place_id": geocode_result.get("place_id"),
            "geocoding_accuracy": geocode_result.get("accuracy")
        }

    # ----- Distance Matrix (Placeholder) -----

    async def get_distance_matrix(
        self,
        origins: List[Tuple[float, float]],
        destinations: List[Tuple[float, float]]
    ) -> Dict[str, Any]:
        """
        Get distance matrix between origins and destinations.
        In production, this would use Google Maps Distance Matrix API.
        """
        # Placeholder implementation
        results = []
        for origin in origins:
            row = []
            for destination in destinations:
                distance = self.calculate_distance(
                    origin[0], origin[1],
                    destination[0], destination[1]
                )
                row.append({
                    "distance_km": distance,
                    "distance_miles": distance * 0.621371,
                    "duration_minutes": int(distance * 2),  # Rough estimate: 2 min per km
                })
            results.append(row)

        return {
            "rows": results,
            "status": "OK"
        }

    # ----- Saved Locations -----

    async def save_home_location(self, customer_id: UUID, latitude: float, longitude: float) -> Dict[str, Any]:
        """Save customer's home location."""
        from app.models.customer import Customer
        query = select(Customer).where(Customer.id == customer_id)
        result = await self.session.execute(query)
        customer = result.scalar_one_or_none()

        if not customer:
            raise ValidationError("Customer not found")

        customer.saved_home_location_lat = latitude
        customer.saved_home_location_lng = longitude
        await self.session.flush()

        return {
            "latitude": latitude,
            "longitude": longitude,
            "label": "Home"
        }
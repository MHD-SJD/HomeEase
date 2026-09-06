"""
Booking tests.
"""

import pytest
from httpx import AsyncClient
from datetime import datetime, timedelta


class TestBookings:
    """Test booking endpoints."""

    @pytest.mark.asyncio
    async def test_create_booking_from_direct_selection(self, client: AsyncClient):
        """Test creating a booking from direct selection."""
        # Setup: Create customer, provider, and service
        # ... (similar to previous test setups)

        # Create booking
        response = await client.post(
            "/api/v1/bookings/customer/bookings",
            json={
                "service_id": "00000000-0000-0000-0000-000000000001",
                "provider_id": "00000000-0000-0000-0000-000000000002",
                "scheduled_date": (datetime.now() + timedelta(days=3)).isoformat(),
                "scheduled_time": "10:00",
                "agreed_price": 100.00,
                "address": "123 Main St, Colombo",
                "customer_notes": "Please bring tools"
            },
            headers={"Authorization": f"Bearer {customer_token}"}
        )

        assert response.status_code == 201
        data = response.json()
        assert data["success"] is True
        assert data["data"]["status"] == "PENDING_PROVIDER_ACCEPTANCE"
        assert data["data"]["agreed_price"] == 100.00

    @pytest.mark.asyncio
    async def test_accept_booking(self, client: AsyncClient):
        """Test provider accepting a booking."""
        # Setup: Create booking

        # Provider accepts
        response = await client.post(
            f"/api/v1/bookings/provider/bookings/{booking_id}/accept",
            json={"notes": "I'll be there"},
            headers={"Authorization": f"Bearer {provider_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["status"] == "CONFIRMED"
        assert data["data"]["provider_notes"] == "I'll be there"

    @pytest.mark.asyncio
    async def test_booking_status_transitions(self, client: AsyncClient):
        """Test booking status transitions."""
        # Setup: Create and accept booking

        # Provider starts service
        response = await client.post(
            f"/api/v1/bookings/provider/bookings/{booking_id}/start",
            json={"notes": "Starting now"},
            headers={"Authorization": f"Bearer {provider_token}"}
        )
        assert response.status_code == 200
        assert response.json()["data"]["status"] == "SERVICE_IN_PROGRESS"

        # Provider completes service
        response = await client.post(
            f"/api/v1/bookings/provider/bookings/{booking_id}/complete",
            json={"notes": "All done"},
            headers={"Authorization": f"Bearer {provider_token}"}
        )
        assert response.status_code == 200
        assert response.json()["data"]["status"] == "SERVICE_COMPLETED"

        # Customer confirms
        response = await client.post(
            f"/api/v1/bookings/customer/bookings/{booking_id}/confirm",
            json={"notes": "Great job!"},
            headers={"Authorization": f"Bearer {customer_token}"}
        )
        assert response.status_code == 200
        assert response.json()["data"]["status"] == "CUSTOMER_CONFIRMED"

    @pytest.mark.asyncio
    async def test_get_booking_status_history(self, client: AsyncClient):
        """Test getting booking status history."""
        # Setup: Create booking with multiple status changes

        response = await client.get(
            f"/api/v1/bookings/customer/bookings/{booking_id}/history",
            headers={"Authorization": f"Bearer {customer_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert len(data["data"]) >= 1

    @pytest.mark.asyncio
    async def test_cancel_booking(self, client: AsyncClient):
        """Test cancelling a booking."""
        # Setup: Create booking

        # Cancel booking
        response = await client.post(
            f"/api/v1/bookings/customer/bookings/{booking_id}/cancel",
            json={"reason": "Changed my mind", "notes": "Sorry"},
            headers={"Authorization": f"Bearer {customer_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["status"] == "CANCELLED"
        assert data["data"]["cancellation_reason"] == "Changed my mind"
"""
Quotation tests.
"""

import pytest
from httpx import AsyncClient
from datetime import datetime, timedelta


class TestQuotations:
    """Test quotation endpoints."""

    @pytest.mark.asyncio
    async def test_create_quotation(self, client: AsyncClient):
        """Test creating a quotation."""
        # Register and login as provider
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "quote_provider@example.com",
                "full_name": "Quote Provider",
                "password": "TestPass123!",
                "role": "SERVICE_PROVIDER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "quote_provider@example.com",
                "password": "TestPass123!"
            }
        )

        provider_token = login_response.json()["data"]["tokens"]["access_token"]

        # Register and login as customer
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "quote_customer@example.com",
                "full_name": "Quote Customer",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "quote_customer@example.com",
                "password": "TestPass123!"
            }
        )

        customer_token = login_response.json()["data"]["tokens"]["access_token"]

        # Create service request
        create_response = await client.post(
            "/api/v1/requests/",
            json={
                "service_id": "00000000-0000-0000-0000-000000000001",
                "description": "Need plumbing repair",
                "preferred_date": (datetime.now() + timedelta(days=2)).isoformat(),
                "preferred_time": "10:00",
                "urgency": "MEDIUM",
                "estimated_budget": 150.00
            },
            headers={"Authorization": f"Bearer {customer_token}"}
        )

        request_id = create_response.json()["data"]["id"]

        # Publish request
        await client.post(
            f"/api/v1/requests/{request_id}/publish",
            json={"expires_in_hours": 48},
            headers={"Authorization": f"Bearer {customer_token}"}
        )

        # Create quotation
        response = await client.post(
            "/api/v1/quotations/provider/quotations",
            json={
                "request_id": request_id,
                "price": 120.00,
                "message": "I can fix this quickly",
                "estimated_duration": 60,
                "expires_in_hours": 48
            },
            headers={"Authorization": f"Bearer {provider_token}"}
        )

        assert response.status_code == 201
        data = response.json()
        assert data["success"] is True
        assert data["data"]["price"] == 120.00
        assert data["data"]["status"] == "SUBMITTED"
        assert data["data"]["request_id"] == str(request_id)

    @pytest.mark.asyncio
    async def test_get_quotations_for_customer(self, client: AsyncClient):
        """Test getting quotations for customer."""
        # Setup: Create provider, customer, request, and quotation
        # (similar setup as above)

        # Get quotations for customer's request
        response = await client.get(
            f"/api/v1/quotations/customer/requests/{request_id}/quotations",
            headers={"Authorization": f"Bearer {customer_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["total"] >= 1
        assert data["data"]["can_accept"] is True

    @pytest.mark.asyncio
    async def test_accept_quotation(self, client: AsyncClient):
        """Test accepting a quotation."""
        # Setup: Create provider, customer, request, and quotation
        # (similar setup as above)

        # Get the quotation ID
        quote_response = await client.get(
            f"/api/v1/quotations/customer/requests/{request_id}/quotations",
            headers={"Authorization": f"Bearer {customer_token}"}
        )

        quotation_id = quote_response.json()["data"]["quotations"][0]["id"]

        # Accept quotation
        response = await client.post(
            f"/api/v1/quotations/customer/quotations/{quotation_id}/accept",
            json={"notes": "Let's go with this one"},
            headers={"Authorization": f"Bearer {customer_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["quotation"]["status"] == "ACCEPTED"
        assert data["data"]["booking"]["customer_id"] is not None

    @pytest.mark.asyncio
    async def test_quotation_comparison(self, client: AsyncClient):
        """Test quotation comparison."""
        # Setup: Create multiple quotations for the same request

        # Get comparison
        response = await client.get(
            f"/api/v1/quotations/customer/comparison/{request_id}",
            headers={"Authorization": f"Bearer {customer_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["has_quotations"] is True
        assert data["data"]["count"] >= 1
        assert data["data"]["lowest_price"] is not None

    @pytest.mark.asyncio
    async def test_withdraw_quotation(self, client: AsyncClient):
        """Test withdrawing a quotation."""
        # Setup: Create provider and quotation

        # Withdraw quotation
        response = await client.post(
            f"/api/v1/quotations/provider/quotations/{quotation_id}/withdraw",
            json={"reason": "No longer available"},
            headers={"Authorization": f"Bearer {provider_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["status"] == "WITHDRAWN"
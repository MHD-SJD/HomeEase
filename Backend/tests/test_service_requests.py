"""
Service request tests.
"""

import pytest
from httpx import AsyncClient
from datetime import datetime, timedelta


class TestServiceRequests:
    """Test service request endpoints."""

    @pytest.mark.asyncio
    async def test_create_request(self, client: AsyncClient):
        """Test creating a service request."""
        # Register and login as customer
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "reqcustomer@example.com",
                "full_name": "Request Customer",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "reqcustomer@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Create request
        response = await client.post(
            "/api/v1/requests/",
            json={
                "service_id": "00000000-0000-0000-0000-000000000001",  # Placeholder
                "description": "Need plumbing repair",
                "preferred_date": (datetime.now() + timedelta(days=2)).isoformat(),
                "preferred_time": "10:00",
                "urgency": "MEDIUM",
                "estimated_budget": 100.00
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 201
        data = response.json()
        assert data["success"] is True
        assert data["data"]["status"] == "DRAFT"
        assert data["data"]["description"] == "Need plumbing repair"

    @pytest.mark.asyncio
    async def test_publish_request(self, client: AsyncClient):
        """Test publishing a service request."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "publish@example.com",
                "full_name": "Publish User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "publish@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Create request
        create_response = await client.post(
            "/api/v1/requests/",
            json={
                "service_id": "00000000-0000-0000-0000-000000000001",
                "description": "Need electrical work",
                "preferred_date": (datetime.now() + timedelta(days=3)).isoformat(),
                "preferred_time": "14:00",
                "urgency": "HIGH",
                "estimated_budget": 150.00
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        request_id = create_response.json()["data"]["id"]

        # Publish request
        publish_response = await client.post(
            f"/api/v1/requests/{request_id}/publish",
            json={"expires_in_hours": 48},
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert publish_response.status_code == 200
        data = publish_response.json()
        assert data["success"] is True
        assert data["data"]["status"] == "PUBLISHED"
        assert data["data"]["published_at"] is not None
        assert data["data"]["expires_at"] is not None

    @pytest.mark.asyncio
    async def test_get_my_requests(self, client: AsyncClient):
        """Test getting customer's requests."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "list@example.com",
                "full_name": "List User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "list@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Create a request
        await client.post(
            "/api/v1/requests/",
            json={
                "service_id": "00000000-0000-0000-0000-000000000001",
                "description": "Test request",
                "preferred_date": (datetime.now() + timedelta(days=1)).isoformat(),
                "preferred_time": "09:00"
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        # Get requests
        response = await client.get(
            "/api/v1/requests/me",
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert len(data["data"]) >= 1

    @pytest.mark.asyncio
    async def test_cancel_request(self, client: AsyncClient):
        """Test cancelling a service request."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "cancel@example.com",
                "full_name": "Cancel User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "cancel@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Create request
        create_response = await client.post(
            "/api/v1/requests/",
            json={
                "service_id": "00000000-0000-0000-0000-000000000001",
                "description": "Need painting",
                "preferred_date": (datetime.now() + timedelta(days=5)).isoformat(),
                "preferred_time": "11:00"
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        request_id = create_response.json()["data"]["id"]

        # Cancel request
        cancel_response = await client.post(
            f"/api/v1/requests/{request_id}/cancel",
            json={"reason": "Changed my mind"},
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert cancel_response.status_code == 200
        data = cancel_response.json()
        assert data["success"] is True
        assert data["data"]["status"] == "CANCELLED"
        assert data["data"]["cancellation_reason"] == "Changed my mind"
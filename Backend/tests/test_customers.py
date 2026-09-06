"""
Customer endpoint tests.
"""

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import User, UserRole
from app.repositories.user_repository import UserRepository


class TestCustomerProfile:
    """Test customer profile endpoints."""

    @pytest.mark.asyncio
    async def test_get_profile(self, client: AsyncClient, db_session: AsyncSession):
        """Test getting customer profile."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "customer@example.com",
                "full_name": "Customer User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "customer@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Get profile
        response = await client.get(
            "/api/v1/customers/profile/me",
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["email"] == "customer@example.com"
        assert data["data"]["full_name"] == "Customer User"
        assert data["data"]["role"] == "CUSTOMER"

    @pytest.mark.asyncio
    async def test_update_profile(self, client: AsyncClient):
        """Test updating customer profile."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "update@example.com",
                "full_name": "Update User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "update@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Update profile
        response = await client.patch(
            "/api/v1/customers/profile/me",
            json={
                "full_name": "Updated Name",
                "bio": "This is my bio",
                "preferred_language": "si"
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["full_name"] == "Updated Name"
        assert data["data"]["bio"] == "This is my bio"
        assert data["data"]["preferred_language"] == "si"

    @pytest.mark.asyncio
    async def test_add_address(self, client: AsyncClient):
        """Test adding an address."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "address@example.com",
                "full_name": "Address User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "address@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Add address
        response = await client.post(
            "/api/v1/customers/addresses/",
            json={
                "address_line1": "123 Main Street",
                "city": "Colombo",
                "district": "Colombo",
                "postal_code": "00100",
                "country": "Sri Lanka",
                "address_type": "HOME",
                "is_default": True
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 201
        data = response.json()
        assert data["success"] is True
        assert data["data"]["address_line1"] == "123 Main Street"
        assert data["data"]["city"] == "Colombo"
        assert data["data"]["is_default"] is True

    @pytest.mark.asyncio
    async def test_get_addresses(self, client: AsyncClient):
        """Test getting addresses."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "getaddr@example.com",
                "full_name": "Get Address User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "getaddr@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Add address first
        await client.post(
            "/api/v1/customers/addresses/",
            json={
                "address_line1": "456 Park Avenue",
                "city": "Colombo",
                "district": "Colombo",
                "postal_code": "00100",
                "country": "Sri Lanka",
                "address_type": "HOME"
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        # Get addresses
        response = await client.get(
            "/api/v1/customers/addresses/",
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert len(data["data"]) >= 1

    @pytest.mark.asyncio
    async def test_add_emergency_contact(self, client: AsyncClient):
        """Test adding an emergency contact."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "emergency@example.com",
                "full_name": "Emergency User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "emergency@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Add emergency contact
        response = await client.post(
            "/api/v1/customers/emergency-contacts/",
            json={
                "full_name": "John Emergency",
                "relationship": "Brother",
                "phone": "+94123456789",
                "email": "john@emergency.com",
                "is_primary": True
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 201
        data = response.json()
        assert data["success"] is True
        assert data["data"]["full_name"] == "John Emergency"
        assert data["data"]["relationship"] == "Brother"
        assert data["data"]["is_primary"] is True

    @pytest.mark.asyncio
    async def test_get_notification_preferences(self, client: AsyncClient):
        """Test getting notification preferences."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "prefs@example.com",
                "full_name": "Prefs User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "prefs@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Get preferences
        response = await client.get(
            "/api/v1/customers/preferences/notifications",
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["booking_updates"] is True
        assert data["data"]["promotions"] is False

    @pytest.mark.asyncio
    async def test_update_notification_preferences(self, client: AsyncClient):
        """Test updating notification preferences."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "updateprefs@example.com",
                "full_name": "Update Prefs User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "updateprefs@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Update preferences
        response = await client.patch(
            "/api/v1/customers/preferences/notifications",
            json={
                "promotions": True,
                "booking_updates": False,
                "quiet_hours_start": "22:00",
                "quiet_hours_end": "06:00"
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["promotions"] is True
        assert data["data"]["booking_updates"] is False
        assert data["data"]["quiet_hours_start"] == "22:00"
        assert data["data"]["quiet_hours_end"] == "06:00"

    @pytest.mark.asyncio
    async def test_profile_completion(self, client: AsyncClient):
        """Test profile completion endpoint."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "complete@example.com",
                "full_name": "Complete User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "complete@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Get completion status
        response = await client.get(
            "/api/v1/customers/profile/profile-completion",
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert "completion_percentage" in data["data"]
        assert "completed_fields" in data["data"]
        assert "missing_fields" in data["data"]
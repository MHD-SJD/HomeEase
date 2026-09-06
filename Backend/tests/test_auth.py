"""
Authentication endpoint tests.
"""

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import User
from app.repositories.user_repository import UserRepository


class TestAuth:
    """Test authentication endpoints."""

    @pytest.mark.asyncio
    async def test_register_success(self, client: AsyncClient):
        """Test successful user registration."""
        response = await client.post(
            "/api/v1/auth/register",
            json={
                "email": "test@example.com",
                "full_name": "Test User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        assert response.status_code == 201
        data = response.json()
        assert data["success"] is True
        assert data["data"]["user"]["email"] == "test@example.com"
        assert data["data"]["user"]["full_name"] == "Test User"
        assert data["data"]["tokens"]["access_token"] is not None
        assert data["data"]["tokens"]["refresh_token"] is not None

    @pytest.mark.asyncio
    async def test_register_duplicate_email(self, client: AsyncClient, db_session: AsyncSession):
        """Test registration with duplicate email."""
        # Create first user
        repo = UserRepository(db_session)
        await repo.create({
            "email": "duplicate@example.com",
            "phone": "+1234567890",
            "full_name": "First User",
            "password_hash": "hashed",
            "role": "CUSTOMER"
        })
        await db_session.commit()

        # Try to register with same email
        response = await client.post(
            "/api/v1/auth/register",
            json={
                "email": "duplicate@example.com",
                "full_name": "Second User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        assert response.status_code == 409
        data = response.json()
        assert data["success"] is False
        assert "Email already registered" in data["message"]

    @pytest.mark.asyncio
    async def test_register_invalid_password(self, client: AsyncClient):
        """Test registration with invalid password."""
        response = await client.post(
            "/api/v1/auth/register",
            json={
                "email": "test@example.com",
                "full_name": "Test User",
                "password": "weak",
                "role": "CUSTOMER"
            }
        )

        assert response.status_code == 422
        data = response.json()
        assert data["success"] is False

    @pytest.mark.asyncio
    async def test_login_success(self, client: AsyncClient):
        """Test successful login."""
        # Register first
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "login@example.com",
                "full_name": "Login User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        # Login
        response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "login@example.com",
                "password": "TestPass123!"
            }
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["user"]["email"] == "login@example.com"
        assert data["data"]["tokens"]["access_token"] is not None
        assert data["data"]["tokens"]["refresh_token"] is not None

    @pytest.mark.asyncio
    async def test_login_invalid_password(self, client: AsyncClient):
        """Test login with invalid password."""
        # Register
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "invalid@example.com",
                "full_name": "Invalid User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        # Login with wrong password
        response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "invalid@example.com",
                "password": "WrongPass123!"
            }
        )

        assert response.status_code == 401
        data = response.json()
        assert data["success"] is False
        assert "Invalid credentials" in data["message"]

    @pytest.mark.asyncio
    async def test_login_nonexistent_user(self, client: AsyncClient):
        """Test login with non-existent user."""
        response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "nonexistent@example.com",
                "password": "TestPass123!"
            }
        )

        assert response.status_code == 401
        data = response.json()
        assert data["success"] is False
        assert "Invalid credentials" in data["message"]

    @pytest.mark.asyncio
    async def test_login_with_phone(self, client: AsyncClient):
        """Test login with phone number."""
        # Register with phone
        await client.post(
            "/api/v1/auth/register",
            json={
                "phone": "+1234567890",
                "full_name": "Phone User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        # Login with phone
        response = await client.post(
            "/api/v1/auth/login",
            json={
                "phone": "+1234567890",
                "password": "TestPass123!"
            }
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["user"]["phone"] == "+1234567890"

    @pytest.mark.asyncio
    async def test_refresh_token(self, client: AsyncClient):
        """Test token refresh."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "refresh@example.com",
                "full_name": "Refresh User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "refresh@example.com",
                "password": "TestPass123!"
            }
        )

        refresh_token = login_response.json()["data"]["tokens"]["refresh_token"]

        # Refresh
        response = await client.post(
            "/api/v1/auth/refresh",
            json={
                "refresh_token": refresh_token
            }
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["access_token"] is not None
        assert data["data"]["refresh_token"] is not None

    @pytest.mark.asyncio
    async def test_get_me(self, client: AsyncClient):
        """Test getting current user information."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "me@example.com",
                "full_name": "Me User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "me@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]

        # Get me
        response = await client.get(
            "/api/v1/auth/me",
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["user"]["email"] == "me@example.com"
        assert data["data"]["user"]["full_name"] == "Me User"

    @pytest.mark.asyncio
    async def test_get_me_unauthorized(self, client: AsyncClient):
        """Test getting current user without token."""
        response = await client.get("/api/v1/auth/me")

        assert response.status_code == 401
        data = response.json()
        assert data["success"] is False
        assert "Authentication required" in data["message"] or "Not authenticated" in data["message"]

    @pytest.mark.asyncio
    async def test_update_profile(self, client: AsyncClient):
        """Test updating user profile."""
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
            "/api/v1/auth/me",
            json={
                "full_name": "Updated Name"
            },
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 200
        data = response.json()
        assert data["success"] is True
        assert data["data"]["full_name"] == "Updated Name"

    @pytest.mark.asyncio
    async def test_logout(self, client: AsyncClient):
        """Test logout."""
        # Register and login
        await client.post(
            "/api/v1/auth/register",
            json={
                "email": "logout@example.com",
                "full_name": "Logout User",
                "password": "TestPass123!",
                "role": "CUSTOMER"
            }
        )

        login_response = await client.post(
            "/api/v1/auth/login",
            json={
                "email": "logout@example.com",
                "password": "TestPass123!"
            }
        )

        access_token = login_response.json()["data"]["tokens"]["access_token"]
        refresh_token = login_response.json()["data"]["tokens"]["refresh_token"]

        # Logout
        response = await client.post(
            "/api/v1/auth/logout",
            json={"refresh_token": refresh_token},
            headers={"Authorization": f"Bearer {access_token}"}
        )

        assert response.status_code == 204

        # Try to use old token
        response = await client.get(
            "/api/v1/auth/me",
            headers={"Authorization": f"Bearer {access_token}"}
        )

        # Token should be invalid (or revoked)
        assert response.status_code == 401
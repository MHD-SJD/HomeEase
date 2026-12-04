import asyncio
import unittest
from unittest.mock import AsyncMock, patch

from fastapi import HTTPException

from app.routers import auth


class AuthRoleGuardTests(unittest.TestCase):
    def setUp(self):
        self.customer = {
            "id": "customer-id",
            "email": "customer@example.test",
            "role": "customer",
            "password_hash": "hashed-password",
            "is_active": True,
            "approval_status": "approved",
        }

    def assert_forbidden(self, request):
        with self.assertRaises(HTTPException) as raised:
            asyncio.run(request)
        self.assertEqual(raised.exception.status_code, 403)
        self.assertIn("different account type", raised.exception.detail)

    def test_password_login_rejects_customer_for_provider_app(self):
        with (
            patch.object(auth, "fetch_one", new=AsyncMock(return_value=self.customer)),
            patch.object(auth, "verify_password", return_value=True),
        ):
            self.assert_forbidden(
                auth.login(
                    {
                        "email": self.customer["email"],
                        "password": "valid-password",
                        "expected_role": "service_provider",
                    }
                )
            )

    def test_oauth_login_rejects_customer_for_provider_app(self):
        with patch.object(
            auth,
            "fetch_one",
            new=AsyncMock(return_value=self.customer),
        ):
            self.assert_forbidden(
                auth.social_login(
                    {
                        "email": self.customer["email"],
                        "role": "service_provider",
                    }
                )
            )


if __name__ == "__main__":
    unittest.main()

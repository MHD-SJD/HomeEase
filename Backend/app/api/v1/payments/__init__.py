"""
Payment API router initialization.
"""

from fastapi import APIRouter

from app.api.v1.payments import customer_payments, provider_payments, admin_payments, webhooks

router = APIRouter()

router.include_router(customer_payments.router, tags=["Payments - Customer"])
router.include_router(provider_payments.router, tags=["Payments - Provider"])
router.include_router(admin_payments.router, tags=["Payments - Admin"])
router.include_router(webhooks.router, tags=["Payments - Webhooks"])
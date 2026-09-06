"""
Customer API router initialization.
"""

from fastapi import APIRouter

from app.api.v1.customers import profile, addresses, emergency_contacts, preferences

router = APIRouter()

router.include_router(profile.router, tags=["Customer Profile"])
router.include_router(addresses.router, tags=["Customer Addresses"])
router.include_router(emergency_contacts.router, tags=["Emergency Contacts"])
router.include_router(preferences.router, tags=["Customer Preferences"])
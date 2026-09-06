"""
Provider API router initialization.
"""

from fastapi import APIRouter

from app.api.v1.providers import public, profile, services, availability, verification

router = APIRouter()

router.include_router(public.router, tags=["Providers - Public"])
router.include_router(profile.router, tags=["Providers - Profile"])
router.include_router(services.router, tags=["Providers - Services"])
router.include_router(availability.router, tags=["Providers - Availability"])
router.include_router(verification.router, tags=["Providers - Verification"])
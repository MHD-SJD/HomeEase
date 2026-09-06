"""
API v1 router for HomeEase backend.
"""

from fastapi import APIRouter

from app.api.v1 import (
    health, auth, customers, services, providers,
    location, quick_booking, requests, quotations, bookings,
    payments, warranties, properties, maintenance
)

router = APIRouter()

router.include_router(auth.router, prefix="/auth", tags=["Authentication"])
router.include_router(health.router, prefix="/health", tags=["Health"])
router.include_router(customers.router, prefix="/customers", tags=["Customers"])
router.include_router(services.router, prefix="/services", tags=["Services"])
router.include_router(providers.router, prefix="/providers", tags=["Providers"])
router.include_router(location.router, prefix="/location", tags=["Location"])
router.include_router(quick_booking.router, prefix="/quick-booking", tags=["Quick Booking"])
router.include_router(requests.router, prefix="/requests", tags=["Service Requests"])
router.include_router(quotations.router, prefix="/quotations", tags=["Quotations"])
router.include_router(bookings.router, prefix="/bookings", tags=["Bookings"])
router.include_router(payments.router, prefix="/payments", tags=["Payments"])
router.include_router(warranties.router, prefix="/warranties", tags=["Warranties"])
router.include_router(properties.router, prefix="/properties", tags=["Properties"])
router.include_router(maintenance.router, prefix="/maintenance", tags=["Maintenance"])

__all__ = ["router"]
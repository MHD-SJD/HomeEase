"""
Booking API router initialization.
"""

from fastapi import APIRouter

from app.api.v1.bookings import customer_bookings, provider_bookings, status

router = APIRouter()

router.include_router(customer_bookings.router, tags=["Bookings - Customer"])
router.include_router(provider_bookings.router, tags=["Bookings - Provider"])
router.include_router(status.router, tags=["Bookings - Status"])
from app.routers.auth import router as auth_router
from app.routers.profiles import router as profiles_router
from app.routers.bookings import router as bookings_router
from app.routers.requests import router as requests_router
from app.routers.services import router as services_router
from app.routers.notifications import router as notifications_router

__all__ = [
    "auth_router",
    "profiles_router",
    "bookings_router",
    "requests_router",
    "services_router",
    "notifications_router",
]

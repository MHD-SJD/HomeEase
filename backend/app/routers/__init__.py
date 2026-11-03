from app.routers.auth import router as auth_router
from app.routers.profiles import router as profiles_router
from app.routers.bookings import router as bookings_router
from app.routers.requests import router as requests_router
from app.routers.services import router as services_router
from app.routers.notifications import router as notifications_router
from app.routers.provider import router as provider_router
from app.routers.orders import router as orders_router
from app.routers.sos import router as sos_router
from app.routers.admin import router as admin_router

__all__ = [
    "auth_router",
    "profiles_router",
    "bookings_router",
    "requests_router",
    "services_router",
    "notifications_router",
    "provider_router",
    "orders_router",
    "sos_router",
    "admin_router",
]

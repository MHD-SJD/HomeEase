from fastapi import APIRouter
from app.api.v1.endpoints import (
    auth,
    bookings,
    marketplace,
    escrow,
    maintenance_passport,
    sos,
    admin,
)

api_router = APIRouter()

api_router.include_router(auth.router)
api_router.include_router(bookings.router)
api_router.include_router(marketplace.router)
api_router.include_router(escrow.router)
api_router.include_router(maintenance_passport.router)
api_router.include_router(sos.router)
api_router.include_router(admin.router)

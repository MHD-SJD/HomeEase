"""
Service request API router initialization.
"""

from fastapi import APIRouter

from app.api.v1.requests import service_requests, images

router = APIRouter()

router.include_router(service_requests.router, tags=["Service Requests"])
router.include_router(images.router, tags=["Request Images"])
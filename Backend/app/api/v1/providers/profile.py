"""
Provider profile management endpoints.
"""

from fastapi import APIRouter, Depends, status, UploadFile, File
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import ProviderDep, SessionDep
from app.core.exceptions import bad_request
from app.schemas.provider import ProviderUpdate, ProviderDetailResponse
from app.services.provider_service import ProviderService
from app.core.logging import api_logger

router = APIRouter(prefix="/profile")


@router.get("/me", response_model=ProviderDetailResponse)
async def get_my_provider_profile(
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get current provider's full profile.
    """
    service = ProviderService(session)
    provider = await service.get_provider_profile(current_user.id)
    return ProviderDetailResponse.model_validate(provider)


@router.patch("/me", response_model=ProviderDetailResponse)
async def update_my_provider_profile(
    update_data: ProviderUpdate,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Update provider profile.
    """
    service = ProviderService(session)
    data = update_data.model_dump(exclude_unset=True)
    provider = await service.update_provider_profile(current_user.id, data)
    await session.commit()
    api_logger.info(f"Provider profile updated: {provider.id}")
    return ProviderDetailResponse.model_validate(provider)


@router.post("/me/availability-status")
async def update_availability_status(
    is_available: bool,
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Update provider's availability status.
    """
    service = ProviderService(session)
    provider = await service.update_availability_status(current_user.id, is_available)
    await session.commit()
    api_logger.info(f"Provider availability status updated: {provider.id} -> {is_available}")
    return {
        "success": True,
        "message": f"Availability status updated to {is_available}",
        "data": {"is_available": is_available}
    }


@router.post("/me/profile-image", status_code=status.HTTP_200_OK)
async def upload_provider_profile_image(
    file: UploadFile = File(...),
    current_user: ProviderDep = Depends(),
    session: SessionDep = Depends()
):
    """
    Upload provider profile image.
    """
    # Validate file type
    allowed_types = ["image/jpeg", "image/png", "image/webp"]
    if file.content_type not in allowed_types:
        raise bad_request(
            "Invalid file type. Supported: JPG, PNG, WebP",
            details={"supported": allowed_types}
        )

    # Validate file size (5MB)
    content = await file.read()
    if len(content) > 5 * 1024 * 1024:
        raise bad_request("File size exceeds 5MB limit")

    # TODO: Upload to Supabase Storage
    import uuid
    file_extension = file.filename.split(".")[-1] if file.filename else "jpg"
    image_path = f"providers/{current_user.id}/profile.{file_extension}"

    service = ProviderService(session)
    provider = await service.update_provider_profile(
        current_user.id,
        {"profile_image": image_path}
    )
    await session.commit()

    return {
        "success": True,
        "message": "Profile image uploaded successfully",
        "data": {"image_url": image_path}
    }


@router.post("/me/location")
async def update_provider_location(
    latitude: float,
    longitude: float,
    accuracy: float = None,
    current_user: ProviderDep = Depends(),
    session: SessionDep = Depends()
):
    """
    Update provider's current location.
    """
    service = ProviderService(session)
    location = await service.update_location(
        current_user.id,
        latitude,
        longitude,
        accuracy
    )
    await session.commit()

    return {
        "success": True,
        "message": "Location updated successfully",
        "data": {
            "latitude": float(location.latitude),
            "longitude": float(location.longitude),
            "accuracy": float(location.accuracy) if location.accuracy else None,
            "last_updated": location.last_updated.isoformat()
        }
    }


@router.get("/me/location")
async def get_provider_location(
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get provider's current location.
    """
    service = ProviderService(session)
    location = await service.get_location(current_user.id)

    if not location:
        return {
            "success": True,
            "message": "Location not available",
            "data": None
        }

    return {
        "success": True,
        "message": "Location retrieved successfully",
        "data": {
            "latitude": float(location.latitude),
            "longitude": float(location.longitude),
            "accuracy": float(location.accuracy) if location.accuracy else None,
            "last_updated": location.last_updated.isoformat()
        }
    }
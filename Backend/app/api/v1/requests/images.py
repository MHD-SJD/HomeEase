"""
Request image API endpoints.
"""

from typing import List
from uuid import UUID
from fastapi import APIRouter, Depends, status, UploadFile, File, Form
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.core.exceptions import bad_request
from app.schemas.request_image import RequestImageResponse, RequestImageUploadResponse
from app.services.service_request_service import ServiceRequestService
from app.core.logging import api_logger

router = APIRouter(prefix="/requests/{request_id}/images")


@router.post("/", response_model=RequestImageUploadResponse, status_code=status.HTTP_201_CREATED)
async def upload_request_image(
    request_id: UUID,
    file: UploadFile = File(...),
    is_primary: bool = Form(False),
    current_user: CustomerDep = None,
    session: SessionDep = None
):
    """
    Upload an image for a service request.

    Supported formats: JPG, PNG, WebP
    Max size: 5MB per image
    Max 10 images per request
    """
    # Validate file type
    allowed_types = ["image/jpeg", "image/png", "image/webp"]
    if file.content_type not in allowed_types:
        raise bad_request(
            f"Unsupported file type. Allowed: {', '.join(allowed_types)}"
        )

    # Validate file size (5MB)
    content = await file.read()
    if len(content) > 5 * 1024 * 1024:
        raise bad_request("File size exceeds 5MB limit")

    # TODO: Upload to Supabase Storage
    import uuid
    file_extension = file.filename.split(".")[-1] if file.filename else "jpg"
    file_path = f"requests/{request_id}/images/{uuid.uuid4()}.{file_extension}"

    service = ServiceRequestService(session)
    image = await service.add_image(
        request_id=request_id,
        user_id=current_user.id,
        file_path=file_path,
        file_name=file.filename,
        file_size=len(content),
        mime_type=file.content_type,
        is_primary=is_primary
    )
    await session.commit()

    api_logger.info(f"Image uploaded for request: {request_id}")
    return RequestImageUploadResponse(
        id=image.id,
        file_path=image.file_path,
        file_name=image.file_name,
        is_primary=image.is_primary,
        message="Image uploaded successfully"
    )


@router.get("/", response_model=List[RequestImageResponse])
async def get_request_images(
    request_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get all images for a service request.
    """
    service = ServiceRequestService(session)
    # Verify access
    await service.get_request(request_id, current_user.id, "CUSTOMER")
    images = await service.image_repo.get_by_request(request_id)
    return images


@router.delete("/{image_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_request_image(
    request_id: UUID,
    image_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Delete an image from a service request.
    """
    service = ServiceRequestService(session)
    # Verify access
    await service.get_request(request_id, current_user.id, "CUSTOMER")
    result = await service.remove_image(image_id, current_user.id)
    await session.commit()

    if not result:
        raise bad_request("Failed to delete image")

    api_logger.info(f"Image deleted: {image_id}")


@router.post("/{image_id}/primary", response_model=RequestImageResponse)
async def set_primary_image(
    request_id: UUID,
    image_id: UUID,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Set an image as the primary image for the request.
    """
    service = ServiceRequestService(session)
    # Verify access
    await service.get_request(request_id, current_user.id, "CUSTOMER")
    image = await service.set_primary_image(image_id, current_user.id)
    await session.commit()

    api_logger.info(f"Primary image set: {image_id}")
    return image
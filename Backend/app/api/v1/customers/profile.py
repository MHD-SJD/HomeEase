"""
Customer profile endpoints.
"""

from typing import Optional
from fastapi import APIRouter, Depends, status, UploadFile, File, Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import CustomerDep, SessionDep
from app.core.exceptions import bad_request, not_found
from app.schemas.customer import CustomerUpdate, CustomerProfileResponse
from app.models.user import User
from app.services.customer_service import CustomerService
from app.core.logging import api_logger

router = APIRouter(prefix="/profile")


@router.get("/me", response_model=CustomerProfileResponse)
async def get_my_profile(
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get current customer's full profile.

    Returns the customer profile with all related data including
    addresses, emergency contacts, and notification preferences.
    """
    service = CustomerService(session)
    customer = await service.get_customer_profile(current_user.id)

    return CustomerProfileResponse.model_validate(customer)


@router.patch("/me", response_model=CustomerProfileResponse)
async def update_my_profile(
    update_data: CustomerUpdate,
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Update customer profile.

    Updates profile information such as full name, date of birth,
    preferred language, timezone, and bio.
    """
    service = CustomerService(session)

    # Convert to dict excluding None values
    data = update_data.model_dump(exclude_unset=True)

    customer = await service.update_customer_profile(current_user.id, data)
    await session.commit()

    api_logger.info(f"Profile updated for customer: {customer.id}")

    return CustomerProfileResponse.model_validate(customer)


@router.post("/me/profile-image", status_code=status.HTTP_200_OK)
async def upload_profile_image(
    file: UploadFile = File(...),
    current_user: CustomerDep = Depends(),
    session: SessionDep = Depends()
):
    """
    Upload customer profile image.

    Uploads a profile image for the current customer.
    Supported formats: JPG, PNG, WebP
    Max size: 5MB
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
    # For now, just generate a placeholder path
    import uuid
    file_extension = file.filename.split(".")[-1] if file.filename else "jpg"
    image_path = f"profiles/{current_user.id}/profile.{file_extension}"

    service = CustomerService(session)
    customer = await service.update_profile_image(current_user.id, image_path)
    await session.commit()

    return {
        "success": True,
        "message": "Profile image uploaded successfully",
        "data": {
            "image_url": image_path
        }
    }


@router.delete("/me", status_code=status.HTTP_204_NO_CONTENT)
async def delete_my_account(
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Deactivate customer account.

    Soft deletes the customer account (sets is_active to False).
    All associated data remains but is inaccessible.
    """
    service = CustomerService(session)
    await service.delete_customer_account(current_user.id)
    await session.commit()

    api_logger.info(f"Customer account deactivated: {current_user.id}")


@router.get("/me/profile-completion")
async def get_profile_completion(
    current_user: CustomerDep,
    session: SessionDep
):
    """
    Get profile completion status.

    Returns a percentage indicating how complete the customer profile is.
    """
    service = CustomerService(session)
    customer = await service.get_customer_profile(current_user.id)

    # Calculate completion
    completion = 0
    required_fields = {
        "full_name": 20,
        "email or phone": 20,
        "profile_image": 15,
        "address": 15,
        "emergency_contact": 15,
        "date_of_birth": 10,
        "bio": 5
    }

    if customer.user.full_name:
        completion += required_fields["full_name"]

    if customer.user.email or customer.user.phone:
        completion += required_fields["email or phone"]

    if customer.profile_image:
        completion += required_fields["profile_image"]

    if customer.addresses:
        completion += required_fields["address"]

    if customer.emergency_contacts:
        completion += required_fields["emergency_contact"]

    if customer.date_of_birth:
        completion += required_fields["date_of_birth"]

    if customer.bio:
        completion += required_fields["bio"]

    return {
        "completion_percentage": min(completion, 100),
        "completed_fields": [
            "full_name" if customer.user.full_name else None,
            "contact_info" if (customer.user.email or customer.user.phone) else None,
            "profile_image" if customer.profile_image else None,
            "address" if customer.addresses else None,
            "emergency_contact" if customer.emergency_contacts else None,
            "date_of_birth" if customer.date_of_birth else None,
            "bio" if customer.bio else None
        ],
        "missing_fields": [
            "full_name" if not customer.user.full_name else None,
            "contact_info" if not (customer.user.email or customer.user.phone) else None,
            "profile_image" if not customer.profile_image else None,
            "address" if not customer.addresses else None,
            "emergency_contact" if not customer.emergency_contacts else None,
            "date_of_birth" if not customer.date_of_birth else None,
            "bio" if not customer.bio else None
        ]
    }
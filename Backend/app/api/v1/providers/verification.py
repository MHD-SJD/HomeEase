"""
Provider verification endpoints.
"""

from typing import List
from uuid import UUID
from fastapi import APIRouter, Depends, status, UploadFile, File, Form
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import ProviderDep, AdminDep, SessionDep
from app.core.exceptions import bad_request
from app.models.provider_document import DocumentType, DocumentStatus
from app.services.provider_service import ProviderService
from app.core.logging import api_logger

router = APIRouter(prefix="/verification")


@router.post("/documents", status_code=status.HTTP_201_CREATED)
async def upload_document(
    document_type: DocumentType,
    file: UploadFile = File(...),
    current_user: ProviderDep = Depends(),
    session: SessionDep = Depends()
):
    """
    Upload a verification document.

    Supported types: ID_PROOF, BUSINESS_LICENSE, INSURANCE, CERTIFICATION, QUALIFICATION
    """
    # Validate file
    content = await file.read()
    if len(content) > 10 * 1024 * 1024:  # 10MB
        raise bad_request("File size exceeds 10MB limit")

    allowed_types = ["image/jpeg", "image/png", "image/webp", "application/pdf"]
    if file.content_type not in allowed_types:
        raise bad_request(
            f"Unsupported file type. Allowed: {', '.join(allowed_types)}"
        )

    # TODO: Upload to Supabase Storage
    import uuid
    file_extension = file.filename.split(".")[-1] if file.filename else "pdf"
    file_path = f"providers/{current_user.id}/documents/{uuid.uuid4()}.{file_extension}"

    service = ProviderService(session)
    document = await service.add_document(
        current_user.id,
        document_type,
        file_path,
        file.filename,
        len(content),
        file.content_type
    )
    await session.commit()

    api_logger.info(f"Document uploaded for provider {current_user.id}: {document_type}")
    return {
        "success": True,
        "message": "Document uploaded successfully",
        "data": {
            "id": str(document.id),
            "document_type": document.document_type.value,
            "file_name": document.file_name,
            "status": document.status.value
        }
    }


@router.get("/documents", response_model=List[dict])
async def get_documents(
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get all verification documents for the current provider.
    """
    service = ProviderService(session)
    documents = await service.get_documents(current_user.id)

    return [
        {
            "id": str(d.id),
            "document_type": d.document_type.value,
            "file_name": d.file_name,
            "status": d.status.value,
            "uploaded_at": d.created_at.isoformat(),
            "verified_at": d.verified_at.isoformat() if d.verified_at else None,
            "rejection_reason": d.rejection_reason
        }
        for d in documents
    ]


@router.post("/submit", status_code=status.HTTP_200_OK)
async def submit_for_verification(
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Submit provider for verification.

    Requires at least ID_PROOF and BUSINESS_LICENSE documents.
    """
    service = ProviderService(session)
    provider = await service.submit_for_verification(current_user.id)
    await session.commit()

    api_logger.info(f"Provider submitted for verification: {provider.id}")
    return {
        "success": True,
        "message": "Provider submitted for verification successfully",
        "data": {
            "verification_status": provider.verification_status.value
        }
    }


@router.get("/status", response_model=dict)
async def get_verification_status(
    current_user: ProviderDep,
    session: SessionDep
):
    """
    Get provider verification status.
    """
    service = ProviderService(session)
    provider = await service.get_provider_profile(current_user.id)

    return {
        "status": provider.verification_status.value,
        "is_verified": provider.is_verified,
        "verified_at": provider.verified_at.isoformat() if provider.verified_at else None,
        "rejection_reason": provider.rejection_reason
    }


# ----- Admin Verification Endpoints -----

@router.get("/admin/pending", response_model=List[dict])
async def get_pending_verifications(
    admin: AdminDep,
    session: SessionDep
):
    """
    Get all providers pending verification. (Admin only)
    """
    from app.repositories.provider_repository import ProviderRepository
    repo = ProviderRepository(session)
    providers = await repo.get_by_verification_status("UNDER_REVIEW")

    return [
        {
            "id": str(p.id),
            "user_id": str(p.user_id),
            "company_name": p.company_name,
            "display_name": p.display_name,
            "email": p.email,
            "phone": p.phone,
            "documents_count": len(p.documents) if p.documents else 0
        }
        for p in providers
    ]


@router.post("/admin/{provider_id}/verify")
async def verify_provider(
    provider_id: UUID,
    admin: AdminDep,
    session: SessionDep
):
    """
    Verify a provider. (Admin only)
    """
    service = ProviderService(session)
    provider = await service.provider_repo.get(provider_id)
    if not provider:
        from app.core.exceptions import not_found
        raise not_found("Provider", str(provider_id))

    provider = await service.provider_repo.update_verification_status(
        provider_id,
        DocumentStatus.VERIFIED,
        admin.id
    )
    await session.commit()

    api_logger.info(f"Provider verified by admin {admin.id}: {provider_id}")
    return {
        "success": True,
        "message": "Provider verified successfully",
        "data": {"verification_status": provider.verification_status.value}
    }


@router.post("/admin/{provider_id}/reject")
async def reject_provider(
    provider_id: UUID,
    reason: str = Form(...),
    admin: AdminDep = Depends(),
    session: SessionDep = Depends()
):
    """
    Reject a provider's verification. (Admin only)
    """
    service = ProviderService(session)
    provider = await service.provider_repo.get(provider_id)
    if not provider:
        from app.core.exceptions import not_found
        raise not_found("Provider", str(provider_id))

    provider = await service.provider_repo.update_verification_status(
        provider_id,
        DocumentStatus.REJECTED,
        admin.id,
        reason
    )
    await session.commit()

    api_logger.info(f"Provider rejected by admin {admin.id}: {provider_id}")
    return {
        "success": True,
        "message": "Provider verification rejected",
        "data": {
            "verification_status": provider.verification_status.value,
            "rejection_reason": provider.rejection_reason
        }
    }
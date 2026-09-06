"""
Request image repository for database operations.
"""

from typing import Optional, List
from uuid import UUID

from sqlalchemy import select, and_, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.request_image import RequestImage


class RequestImageRepository:
    """Repository for RequestImage model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> RequestImage:
        """Create a new request image."""
        image = RequestImage(**data)
        self.session.add(image)
        await self.session.flush()
        await self.session.refresh(image)
        return image

    async def get(self, image_id: UUID) -> Optional[RequestImage]:
        """Get image by ID."""
        query = select(RequestImage).where(RequestImage.id == image_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_request(self, request_id: UUID) -> List[RequestImage]:
        """Get all images for a request."""
        query = select(RequestImage).where(
            RequestImage.request_id == request_id
        ).order_by(RequestImage.is_primary.desc(), RequestImage.created_at)
        result = await self.session.execute(query)
        return result.scalars().all()

    async def get_primary(self, request_id: UUID) -> Optional[RequestImage]:
        """Get primary image for a request."""
        query = select(RequestImage).where(
            and_(
                RequestImage.request_id == request_id,
                RequestImage.is_primary == True
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def update(self, image_id: UUID, data: dict) -> Optional[RequestImage]:
        """Update image."""
        image = await self.get(image_id)
        if not image:
            return None
        for key, value in data.items():
            if value is not None and hasattr(image, key):
                setattr(image, key, value)
        await self.session.flush()
        await self.session.refresh(image)
        return image

    async def delete(self, image_id: UUID) -> bool:
        """Delete image."""
        image = await self.get(image_id)
        if not image:
            return False
        await self.session.delete(image)
        await self.session.flush()
        return True

    async def set_primary(self, image_id: UUID) -> Optional[RequestImage]:
        """Set image as primary (unset others)."""
        image = await self.get(image_id)
        if not image:
            return None
        # Unset primary for all other images
        await self.session.execute(
            update(RequestImage)
            .where(RequestImage.request_id == image.request_id)
            .values(is_primary=False)
        )
        # Set this as primary
        image.is_primary = True
        await self.session.flush()
        await self.session.refresh(image)
        return image

    async def count_by_request(self, request_id: UUID) -> int:
        """Count images for a request."""
        from sqlalchemy import func
        query = select(func.count()).select_from(RequestImage).where(
            RequestImage.request_id == request_id
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
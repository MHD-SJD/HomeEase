"""
Service request repository for database operations.
"""

from typing import Optional, List, Tuple
from uuid import UUID
from datetime import datetime

from sqlalchemy import select, and_, or_, func, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.service_request import ServiceRequest, RequestStatus
from app.models.request_image import RequestImage
from app.models.quotation import Quotation


class ServiceRequestRepository:
    """Repository for ServiceRequest model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> ServiceRequest:
        """Create a new service request."""
        request = ServiceRequest(**data)
        self.session.add(request)
        await self.session.flush()
        await self.session.refresh(request)
        return request

    async def get(self, request_id: UUID) -> Optional[ServiceRequest]:
        """Get request by ID."""
        query = select(ServiceRequest).where(ServiceRequest.id == request_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_details(self, request_id: UUID) -> Optional[ServiceRequest]:
        """Get request with related data."""
        query = (
            select(ServiceRequest)
            .where(ServiceRequest.id == request_id)
            .options(
                selectinload(ServiceRequest.customer).selectinload(ServiceRequest.customer.user),
                selectinload(ServiceRequest.service).selectinload(ServiceRequest.service.category),
                selectinload(ServiceRequest.images),
                selectinload(ServiceRequest.quotations),
                selectinload(ServiceRequest.booking),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_customer(
        self,
        customer_id: UUID,
        status: Optional[RequestStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceRequest], int]:
        """Get requests by customer with pagination."""
        conditions = [ServiceRequest.customer_id == customer_id]
        if status:
            conditions.append(ServiceRequest.status == status)

        query = select(ServiceRequest).where(and_(*conditions))
        query = query.order_by(ServiceRequest.created_at.desc())

        # Count total
        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        # Add pagination
        query = query.offset(offset).limit(limit)

        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_by_provider(
        self,
        provider_id: UUID,
        status: Optional[RequestStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceRequest], int]:
        """Get requests that a provider can bid on."""
        from app.models.provider_service import ProviderService

        # Get services offered by provider
        service_ids_query = select(ProviderService.service_id).where(
            and_(
                ProviderService.provider_id == provider_id,
                ProviderService.is_active == True
            )
        )

        conditions = [
            ServiceRequest.status.in_([RequestStatus.PUBLISHED, RequestStatus.QUOTING]),
            ServiceRequest.service_id.in_(service_ids_query),
            ServiceRequest.expires_at > datetime.utcnow()
        ]
        if status:
            conditions.append(ServiceRequest.status == status)

        query = select(ServiceRequest).where(and_(*conditions))
        query = query.order_by(ServiceRequest.created_at.desc())

        # Count total
        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        # Add pagination
        query = query.offset(offset).limit(limit)

        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_published_requests(
        self,
        service_id: Optional[UUID] = None,
        category_id: Optional[UUID] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[ServiceRequest], int]:
        """Get published/quoting requests."""
        conditions = [
            ServiceRequest.status.in_([RequestStatus.PUBLISHED, RequestStatus.QUOTING]),
            ServiceRequest.expires_at > datetime.utcnow()
        ]

        if service_id:
            conditions.append(ServiceRequest.service_id == service_id)
        if category_id:
            from app.models.service import Service
            conditions.append(ServiceRequest.service.has(category_id=category_id))

        query = select(ServiceRequest).where(and_(*conditions))
        query = query.order_by(
            ServiceRequest.urgency.desc(),
            ServiceRequest.created_at.desc()
        )

        # Count total
        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        # Add pagination
        query = query.offset(offset).limit(limit)

        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def update(self, request_id: UUID, data: dict) -> Optional[ServiceRequest]:
        """Update request."""
        request = await self.get(request_id)
        if not request:
            return None
        for key, value in data.items():
            if value is not None and hasattr(request, key):
                setattr(request, key, value)
        await self.session.flush()
        await self.session.refresh(request)
        return request

    async def update_status(
        self,
        request_id: UUID,
        status: RequestStatus,
        **kwargs
    ) -> Optional[ServiceRequest]:
        """Update request status."""
        data = {"status": status, **kwargs}
        return await self.update(request_id, data)

    async def publish(self, request_id: UUID, expires_in_hours: int = 48) -> Optional[ServiceRequest]:
        """Publish a request."""
        from datetime import timedelta
        return await self.update_status(
            request_id,
            RequestStatus.PUBLISHED,
            published_at=func.now(),
            expires_at=func.now() + timedelta(hours=expires_in_hours)
        )

    async def cancel(self, request_id: UUID, reason: str) -> Optional[ServiceRequest]:
        """Cancel a request."""
        return await self.update_status(
            request_id,
            RequestStatus.CANCELLED,
            cancelled_at=func.now(),
            cancellation_reason=reason
        )

    async def mark_accepted(self, request_id: UUID) -> Optional[ServiceRequest]:
        """Mark request as accepted."""
        return await self.update_status(
            request_id,
            RequestStatus.ACCEPTED,
            accepted_at=func.now()
        )

    async def mark_booked(self, request_id: UUID) -> Optional[ServiceRequest]:
        """Mark request as booked."""
        return await self.update_status(
            request_id,
            RequestStatus.BOOKED
        )

    async def expire_old_requests(self) -> int:
        """Expire requests that have passed their expiration date."""
        result = await self.session.execute(
            update(ServiceRequest)
            .where(
                and_(
                    ServiceRequest.status.in_([RequestStatus.PUBLISHED, RequestStatus.QUOTING]),
                    ServiceRequest.expires_at <= datetime.utcnow()
                )
            )
            .values(status=RequestStatus.EXPIRED)
        )
        await self.session.flush()
        return result.rowcount

    async def count_by_customer(self, customer_id: UUID, status: Optional[RequestStatus] = None) -> int:
        """Count requests by customer."""
        conditions = [ServiceRequest.customer_id == customer_id]
        if status:
            conditions.append(ServiceRequest.status == status)
        query = select(func.count()).select_from(ServiceRequest).where(and_(*conditions))
        result = await self.session.execute(query)
        return result.scalar() or 0

    async def count_active_by_customer(self, customer_id: UUID) -> int:
        """Count active requests by customer."""
        query = select(func.count()).select_from(ServiceRequest).where(
            and_(
                ServiceRequest.customer_id == customer_id,
                ServiceRequest.status.in_([RequestStatus.PUBLISHED, RequestStatus.QUOTING])
            )
        )
        result = await self.session.execute(query)
        return result.scalar() or 0
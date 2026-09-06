"""
Quotation service for reverse marketplace management.
"""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID
from datetime import datetime, timedelta

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.quotation import Quotation, QuotationStatus
from app.models.service_request import RequestStatus
from app.models.user import UserRole
from app.repositories.quotation_repository import QuotationRepository
from app.repositories.quotation_status_history_repository import QuotationStatusHistoryRepository
from app.repositories.service_request_repository import ServiceRequestRepository
from app.repositories.provider_repository import ProviderRepository
from app.repositories.customer_repository import CustomerRepository
from app.repositories.service_repository import ServiceRepository
from app.core.exceptions import NotFoundError, ValidationError, ConflictError, ForbiddenError
from app.core.logging import app_logger


class QuotationService:
    """Service for quotation management."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.quotation_repo = QuotationRepository(session)
        self.history_repo = QuotationStatusHistoryRepository(session)
        self.request_repo = ServiceRequestRepository(session)
        self.provider_repo = ProviderRepository(session)
        self.customer_repo = CustomerRepository(session)
        self.service_repo = ServiceRepository(session)

    # ----- Quotation Creation -----

    async def create_quotation(
        self,
        provider_id: UUID,
        request_id: UUID,
        price: float,
        message: Optional[str] = None,
        estimated_duration: Optional[int] = None,
        expires_in_hours: int = 48
    ) -> Quotation:
        """
        Create a new quotation for a service request.
        Only eligible providers can create quotations.
        """
        # Check if provider exists and is eligible
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        if not provider.is_eligible:
            raise ValidationError("Provider is not eligible to quote")

        # Check if request exists and is active
        request = await self.request_repo.get(request_id)
        if not request:
            raise NotFoundError("Service request", str(request_id))

        if not request.is_active:
            raise ValidationError(f"Request is not active (status: {request.status})")

        # Check if provider offers the service
        from app.models.provider_service import ProviderService
        ps = await self.session.execute(
            select(ProviderService).where(
                and_(
                    ProviderService.provider_id == provider_id,
                    ProviderService.service_id == request.service_id,
                    ProviderService.is_active == True
                )
            )
        )
        if not ps.scalar_one_or_none():
            raise ValidationError("You do not offer this service")

        # Check if provider already submitted a quotation for this request
        existing = await self.quotation_repo.get_by_provider_and_request(provider_id, request_id)
        if existing and existing.status != QuotationStatus.WITHDRAWN:
            raise ConflictError("You have already submitted a quotation for this request")

        # Check if request has been accepted already
        if request.status == RequestStatus.ACCEPTED:
            raise ValidationError("This request has already been accepted")

        # Create quotation
        expires_at = datetime.utcnow() + timedelta(hours=expires_in_hours)
        quotation_data = {
            "request_id": request_id,
            "provider_id": provider_id,
            "price": price,
            "message": message,
            "estimated_duration": estimated_duration,
            "expires_at": expires_at,
            "status": QuotationStatus.SUBMITTED
        }

        quotation = await self.quotation_repo.create(quotation_data)

        # Add status history
        await self.history_repo.create(
            quotation_id=quotation.id,
            status=QuotationStatus.SUBMITTED,
            changed_by=provider.user_id,
            notes="Quotation submitted"
        )

        # Update request status to QUOTING
        if request.status == RequestStatus.PUBLISHED:
            await self.request_repo.update_status(request_id, RequestStatus.QUOTING)

        await self.session.flush()

        app_logger.info(f"Quotation created: {quotation.id} by provider {provider_id} for request {request_id}")
        return quotation

    # ----- Quotation Retrieval -----

    async def get_quotation_for_customer(self, quotation_id: UUID, customer_id: UUID) -> Quotation:
        """
        Get quotation for customer viewing.
        Customers can see all quotations for their requests.
        """
        customer = await self.customer_repo.get_by_user(customer_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={customer_id}")

        quotation = await self.quotation_repo.get_with_details(quotation_id)
        if not quotation:
            raise NotFoundError("Quotation", str(quotation_id))

        # Check if customer owns the request
        if quotation.service_request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to view this quotation")

        return quotation

    async def get_quotation_for_provider(self, quotation_id: UUID, provider_id: UUID) -> Quotation:
        """
        Get quotation for provider viewing.
        Providers can only see their own quotations.
        """
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        quotation = await self.quotation_repo.get_with_details(quotation_id)
        if not quotation:
            raise NotFoundError("Quotation", str(quotation_id))

        # Check if provider owns the quotation
        if quotation.provider_id != provider.id:
            raise ForbiddenError("You don't have permission to view this quotation")

        return quotation

    async def get_quotations_for_customer(self, customer_id: UUID, request_id: Optional[UUID] = None) -> Dict[str, Any]:
        """
        Get all quotations visible to a customer.
        """
        customer = await self.customer_repo.get_by_user(customer_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={customer_id}")

        # Get customer's requests
        if request_id:
            request = await self.request_repo.get(request_id)
            if not request:
                raise NotFoundError("Service request", str(request_id))
            if request.customer_id != customer.id:
                raise ForbiddenError("You don't have permission to view quotations for this request")
            quotations = await self.quotation_repo.get_by_request_with_details(request_id)
        else:
            # Get all quotations for customer's requests
            quotations = []
            # This would need a more complex query for all requests
            # For now, get the most recent requests
            requests, _ = await self.request_repo.get_by_customer(customer.id, limit=10)
            for req in requests:
                qs = await self.quotation_repo.get_by_request_with_details(req.id)
                quotations.extend(qs)

            # Sort by created_at descending
            quotations.sort(key=lambda q: q.created_at, reverse=True)

        # Get statistics
        stats = {}
        if request_id:
            stats = await self.quotation_repo.get_statistics_for_request(request_id)

        # Determine if customer can accept
        can_accept = False
        if request_id:
            request = await self.request_repo.get(request_id)
            if request and request.can_accept_quotation:
                can_accept = True

        return {
            "quotations": quotations,
            "stats": stats,
            "can_accept": can_accept,
            "total": len(quotations)
        }

    async def get_quotations_for_provider(self, provider_id: UUID, status: Optional[QuotationStatus] = None) -> List[Quotation]:
        """
        Get all quotations for a provider.
        """
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        return await self.quotation_repo.get_by_provider(provider.id, status)

    async def get_quotations_for_request(self, request_id: UUID) -> List[Quotation]:
        """
        Get all quotations for a request (internal use).
        """
        return await self.quotation_repo.get_by_request_with_details(request_id)

    # ----- Quotation Updates -----

    async def update_quotation(
        self,
        quotation_id: UUID,
        provider_id: UUID,
        data: Dict[str, Any]
    ) -> Quotation:
        """
        Update a quotation (only if in DRAFT or SUBMITTED status).
        """
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        quotation = await self.quotation_repo.get(quotation_id)
        if not quotation:
            raise NotFoundError("Quotation", str(quotation_id))

        if quotation.provider_id != provider.id:
            raise ForbiddenError("You don't have permission to update this quotation")

        if not quotation.can_withdraw and quotation.status != QuotationStatus.DRAFT:
            raise ValidationError(f"Cannot update quotation in '{quotation.status}' status")

        # Don't allow updating if quotation is already accepted
        if quotation.status == QuotationStatus.ACCEPTED:
            raise ValidationError("Cannot update an accepted quotation")

        updated = await self.quotation_repo.update(quotation_id, data)
        await self.session.flush()

        app_logger.info(f"Quotation updated: {quotation_id}")
        return updated

    async def withdraw_quotation(
        self,
        quotation_id: UUID,
        provider_id: UUID,
        reason: Optional[str] = None
    ) -> Quotation:
        """
        Withdraw a quotation.
        """
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        quotation = await self.quotation_repo.get(quotation_id)
        if not quotation:
            raise NotFoundError("Quotation", str(quotation_id))

        if quotation.provider_id != provider.id:
            raise ForbiddenError("You don't have permission to withdraw this quotation")

        if not quotation.can_withdraw:
            raise ValidationError(f"Cannot withdraw quotation in '{quotation.status}' status")

        withdrawn = await self.quotation_repo.withdraw(quotation_id)

        # Add status history
        await self.history_repo.create(
            quotation_id=quotation_id,
            status=QuotationStatus.WITHDRAWN,
            changed_by=provider.user_id,
            notes=reason or "Quotation withdrawn by provider"
        )

        await self.session.flush()

        app_logger.info(f"Quotation withdrawn: {quotation_id}")
        return withdrawn

    # ----- Quotation Actions -----

    async def accept_quotation(
        self,
        quotation_id: UUID,
        customer_id: UUID,
        notes: Optional[str] = None
    ) -> Tuple[Quotation, Dict[str, Any]]:
        """
        Accept a quotation.
        This will:
        1. Mark the quotation as ACCEPTED
        2. Reject all other quotations for the request
        3. Update the request status to ACCEPTED
        4. Create a booking (will be done in Phase 9)
        """
        customer = await self.customer_repo.get_by_user(customer_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={customer_id}")

        quotation = await self.quotation_repo.get_with_details(quotation_id)
        if not quotation:
            raise NotFoundError("Quotation", str(quotation_id))

        # Check if customer owns the request
        if quotation.service_request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to accept this quotation")

        if not quotation.can_accept:
            raise ValidationError(f"Cannot accept quotation in '{quotation.status}' status")

        # Check if request can still accept quotations
        request = quotation.service_request
        if not request.can_accept_quotation:
            raise ValidationError(f"Request cannot accept quotations (status: {request.status})")

        # Accept the quotation
        accepted = await self.quotation_repo.accept(quotation_id)

        # Add status history
        await self.history_repo.create(
            quotation_id=quotation_id,
            status=QuotationStatus.ACCEPTED,
            changed_by=customer.user_id,
            notes=notes or "Quotation accepted by customer"
        )

        # Reject all other quotations for the request
        rejected_count = await self.quotation_repo.reject_others_for_request(quotation_id, request.id)

        # Update request status
        await self.request_repo.mark_accepted(request.id)

        await self.session.flush()

        app_logger.info(
            f"Quotation accepted: {quotation_id} by customer {customer_id}. "
            f"Rejected {rejected_count} other quotations."
        )

        # Prepare booking data (will be used in Phase 9)
        booking_data = {
            "customer_id": customer.id,
            "provider_id": quotation.provider_id,
            "service_id": request.service_id,
            "service_request_id": request.id,
            "quotation_id": quotation_id,
            "scheduled_date": request.preferred_date,
            "scheduled_time": request.preferred_time,
            "location_lat": request.location_lat,
            "location_lng": request.location_lng,
            "address": request.address,
            "agreed_price": quotation.price,
            "booking_type": "REVERSE_BIDDING"
        }

        return accepted, booking_data

    async def reject_quotation(
        self,
        quotation_id: UUID,
        customer_id: UUID,
        reason: Optional[str] = None
    ) -> Quotation:
        """
        Reject a quotation.
        """
        customer = await self.customer_repo.get_by_user(customer_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={customer_id}")

        quotation = await self.quotation_repo.get(quotation_id)
        if not quotation:
            raise NotFoundError("Quotation", str(quotation_id))

        if quotation.service_request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to reject this quotation")

        if quotation.status != QuotationStatus.SUBMITTED:
            raise ValidationError(f"Cannot reject quotation in '{quotation.status}' status")

        rejected = await self.quotation_repo.reject(quotation_id)

        # Add status history
        await self.history_repo.create(
            quotation_id=quotation_id,
            status=QuotationStatus.REJECTED,
            changed_by=customer.user_id,
            notes=reason or "Quotation rejected by customer"
        )

        await self.session.flush()

        app_logger.info(f"Quotation rejected: {quotation_id}")
        return rejected

    # ----- Utility Methods -----

    async def check_eligibility(self, provider_id: UUID, request_id: UUID) -> Dict[str, Any]:
        """
        Check if a provider is eligible to quote on a request.
        """
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            return {"eligible": False, "reason": "Provider not found"}

        if not provider.is_eligible:
            return {"eligible": False, "reason": "Provider is not eligible"}

        request = await self.request_repo.get(request_id)
        if not request:
            return {"eligible": False, "reason": "Service request not found"}

        if not request.is_active:
            return {"eligible": False, "reason": f"Request is not active (status: {request.status})"}

        # Check if provider offers the service
        from app.models.provider_service import ProviderService
        ps = await self.session.execute(
            select(ProviderService).where(
                and_(
                    ProviderService.provider_id == provider_id,
                    ProviderService.service_id == request.service_id,
                    ProviderService.is_active == True
                )
            )
        )
        if not ps.scalar_one_or_none():
            return {"eligible": False, "reason": "You do not offer this service"}

        # Check if provider already submitted a quotation
        existing = await self.quotation_repo.get_by_provider_and_request(provider_id, request_id)
        if existing and existing.status != QuotationStatus.WITHDRAWN:
            return {"eligible": False, "reason": "You have already submitted a quotation"}

        return {"eligible": True, "reason": "Eligible to quote"}

    async def get_quotation_comparison(self, request_id: UUID, customer_id: UUID) -> Dict[str, Any]:
        """
        Get quotation comparison data for a customer.
        """
        customer = await self.customer_repo.get_by_user(customer_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={customer_id}")

        request = await self.request_repo.get(request_id)
        if not request:
            raise NotFoundError("Service request", str(request_id))

        if request.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to view this request")

        quotations = await self.quotation_repo.get_active_for_request(request_id)

        if not quotations:
            return {
                "request_id": request_id,
                "quotations": [],
                "count": 0,
                "has_quotations": False,
                "message": "No quotations available"
            }

        # Build comparison data
        comparison_data = []
        for q in quotations:
            provider = await self.provider_repo.get(q.provider_id)
            comparison_data.append({
                "quotation_id": q.id,
                "provider_id": q.provider_id,
                "provider_name": provider.company_name or provider.user.full_name if provider else "Unknown",
                "provider_rating": float(provider.rating_avg) if provider else 0,
                "provider_jobs": provider.jobs_completed if provider else 0,
                "price": float(q.price),
                "message": q.message,
                "estimated_duration": q.estimated_duration,
                "submitted_at": q.created_at.isoformat() if q.created_at else None
            })

        # Sort by price
        comparison_data.sort(key=lambda x: x["price"])

        return {
            "request_id": request_id,
            "quotations": comparison_data,
            "count": len(comparison_data),
            "has_quotations": True,
            "lowest_price": comparison_data[0]["price"] if comparison_data else None,
            "highest_price": comparison_data[-1]["price"] if comparison_data else None,
            "average_price": sum(q["price"] for q in comparison_data) / len(comparison_data) if comparison_data else None
        }

    async def expire_old_quotations(self) -> int:
        """Expire quotations that have passed their expiration date."""
        return await self.quotation_repo.expire_expired_quotations()
"""
Booking service for booking management.
"""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID
from datetime import datetime, timedelta

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.booking import Booking, BookingStatus, BookingType
from app.models.user import UserRole
from app.models.service_request import RequestStatus
from app.repositories.booking_repository import BookingRepository
from app.repositories.booking_status_history_repository import BookingStatusHistoryRepository
from app.repositories.customer_repository import CustomerRepository
from app.repositories.provider_repository import ProviderRepository
from app.repositories.service_repository import ServiceRepository
from app.repositories.service_request_repository import ServiceRequestRepository
from app.repositories.quotation_repository import QuotationRepository
from app.repositories.provider_service_repository import ProviderServiceRepository
from app.core.exceptions import NotFoundError, ValidationError, ConflictError, ForbiddenError
from app.core.logging import app_logger


class BookingService:
    """Service for booking management."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.booking_repo = BookingRepository(session)
        self.history_repo = BookingStatusHistoryRepository(session)
        self.customer_repo = CustomerRepository(session)
        self.provider_repo = ProviderRepository(session)
        self.service_repo = ServiceRepository(session)
        self.request_repo = ServiceRequestRepository(session)
        self.quotation_repo = QuotationRepository(session)
        self.provider_service_repo = ProviderServiceRepository(session)

    # ----- Booking Creation -----

    async def create_booking_from_direct_selection(
        self,
        data: Dict[str, Any]
    ) -> Booking:
        """
        Create a booking from direct provider selection.
        """
        return await self._create_booking(data, BookingType.DIRECT_SELECTION)

    async def create_booking_from_quick_booking(
        self,
        data: Dict[str, Any]
    ) -> Booking:
        """
        Create a booking from quick booking.
        """
        return await self._create_booking(data, BookingType.QUICK_BOOKING)

    async def create_booking_from_quotation(
        self,
        data: Dict[str, Any]
    ) -> Booking:
        """
        Create a booking from an accepted quotation.
        """
        # Validate quotation
        quotation = await self.quotation_repo.get(data["quotation_id"])
        if not quotation:
            raise NotFoundError("Quotation", str(data["quotation_id"]))

        if quotation.status != "ACCEPTED":
            raise ValidationError("Quotation must be accepted before creating a booking")

        # Create booking
        booking = await self._create_booking(data, BookingType.REVERSE_BIDDING)

        # Mark request as booked
        if data.get("service_request_id"):
            await self.request_repo.mark_booked(data["service_request_id"])

        return booking

    async def _create_booking(
        self,
        data: Dict[str, Any],
        booking_type: BookingType
    ) -> Booking:
        """Internal method to create a booking."""
        # Validate customer
        customer = await self.customer_repo.get(data["customer_id"])
        if not customer:
            raise NotFoundError("Customer", str(data["customer_id"]))

        # Validate provider
        provider = await self.provider_repo.get(data["provider_id"])
        if not provider:
            raise NotFoundError("Provider", str(data["provider_id"]))

        if not provider.is_eligible:
            raise ValidationError("Provider is not eligible for bookings")

        # Validate service
        service = await self.service_repo.get(data["service_id"])
        if not service:
            raise NotFoundError("Service", str(data["service_id"]))

        if not service.is_active:
            raise ValidationError("Service is not active")

        # Check if provider offers this service
        ps = await self.provider_service_repo.get_by_provider_and_service(
            data["provider_id"],
            data["service_id"]
        )
        if not ps or not ps.is_active:
            raise ValidationError("Provider does not offer this service")

        # Check for conflicting bookings
        conflicts = await self.booking_repo.get_conflicting_bookings(
            data["provider_id"],
            data["scheduled_date"],
            data["scheduled_time"]
        )
        if conflicts:
            raise ConflictError("Provider already has a booking at this time")

        # Create booking
        booking_data = {
            "customer_id": data["customer_id"],
            "provider_id": data["provider_id"],
            "service_id": data["service_id"],
            "service_request_id": data.get("service_request_id"),
            "quotation_id": data.get("quotation_id"),
            "booking_type": booking_type,
            "scheduled_date": data["scheduled_date"],
            "scheduled_time": data["scheduled_time"],
            "location_lat": data.get("location_lat"),
            "location_lng": data.get("location_lng"),
            "address": data.get("address"),
            "agreed_price": data["agreed_price"],
            "customer_notes": data.get("customer_notes"),
            "status": BookingStatus.PENDING_PROVIDER_ACCEPTANCE
        }

        booking = await self.booking_repo.create(booking_data)

        # Add status history
        await self.history_repo.create(
            booking_id=booking.id,
            status=BookingStatus.PENDING_PROVIDER_ACCEPTANCE,
            changed_by=customer.user_id,
            changed_by_role="CUSTOMER",
            notes="Booking created"
        )

        await self.session.flush()

        app_logger.info(
            f"Booking created: {booking.id} (type: {booking_type}) "
            f"for customer {data['customer_id']} with provider {data['provider_id']}"
        )
        return booking

    # ----- Booking Retrieval -----

    async def get_booking(self, booking_id: UUID, user_id: UUID, user_role: UserRole) -> Booking:
        """Get booking with authorization."""
        booking = await self.booking_repo.get_with_details(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        # Check authorization
        if user_role == UserRole.CUSTOMER:
            customer = await self.customer_repo.get_by_user(user_id)
            if not customer or booking.customer_id != customer.id:
                raise ForbiddenError("You don't have permission to view this booking")
        elif user_role in [UserRole.SERVICE_PROVIDER, UserRole.CAREGIVER]:
            provider = await self.provider_repo.get_by_user(user_id)
            if not provider or booking.provider_id != provider.id:
                raise ForbiddenError("You don't have permission to view this booking")
        elif user_role != UserRole.ADMIN:
            raise ForbiddenError("You don't have permission to view this booking")

        return booking

    async def get_customer_bookings(
        self,
        user_id: UUID,
        status: Optional[BookingStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Booking], int]:
        """Get bookings for a customer."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        return await self.booking_repo.get_by_customer(customer.id, status, limit, offset)

    async def get_provider_bookings(
        self,
        user_id: UUID,
        status: Optional[BookingStatus] = None,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Booking], int]:
        """Get bookings for a provider."""
        provider = await self.provider_repo.get_by_user(user_id)
        if not provider:
            raise NotFoundError("Provider", f"user_id={user_id}")

        return await self.booking_repo.get_by_provider(provider.id, status, limit, offset)

    # ----- Booking Actions -----

    async def accept_booking(
        self,
        booking_id: UUID,
        provider_id: UUID,
        notes: Optional[str] = None
    ) -> Booking:
        """
        Provider accepts a booking.
        """
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        booking = await self.booking_repo.get(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        if booking.provider_id != provider.id:
            raise ForbiddenError("You don't have permission to accept this booking")

        if booking.status != BookingStatus.PENDING_PROVIDER_ACCEPTANCE:
            raise ValidationError(f"Cannot accept booking in '{booking.status}' status")

        # Check for conflicts
        conflicts = await self.booking_repo.get_conflicting_bookings(
            provider.id,
            booking.scheduled_date,
            booking.scheduled_time,
            exclude_booking_id=booking_id
        )
        if conflicts:
            raise ConflictError("You already have a booking at this time")

        accepted = await self.booking_repo.accept_booking(booking_id, notes)

        # Add status history
        await self.history_repo.create(
            booking_id=booking_id,
            status=BookingStatus.CONFIRMED,
            changed_by=provider.user_id,
            changed_by_role="PROVIDER",
            notes=notes or "Booking accepted"
        )

        await self.session.flush()

        app_logger.info(f"Booking accepted: {booking_id} by provider {provider_id}")
        return accepted

    async def reject_booking(
        self,
        booking_id: UUID,
        provider_id: UUID,
        reason: str
    ) -> Booking:
        """
        Provider rejects a booking.
        """
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        booking = await self.booking_repo.get(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        if booking.provider_id != provider.id:
            raise ForbiddenError("You don't have permission to reject this booking")

        if booking.status != BookingStatus.PENDING_PROVIDER_ACCEPTANCE:
            raise ValidationError(f"Cannot reject booking in '{booking.status}' status")

        rejected = await self.booking_repo.reject_booking(booking_id, reason)

        # Add status history
        await self.history_repo.create(
            booking_id=booking_id,
            status=BookingStatus.CANCELLED,
            changed_by=provider.user_id,
            changed_by_role="PROVIDER",
            notes=f"Booking rejected: {reason}"
        )

        await self.session.flush()

        app_logger.info(f"Booking rejected: {booking_id} by provider {provider_id}")
        return rejected

    async def cancel_booking(
        self,
        booking_id: UUID,
        user_id: UUID,
        user_role: UserRole,
        reason: str,
        notes: Optional[str] = None
    ) -> Booking:
        """
        Cancel a booking.
        """
        booking = await self.booking_repo.get(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        # Check authorization
        if user_role == UserRole.CUSTOMER:
            customer = await self.customer_repo.get_by_user(user_id)
            if not customer or booking.customer_id != customer.id:
                raise ForbiddenError("You don't have permission to cancel this booking")
        elif user_role in [UserRole.SERVICE_PROVIDER, UserRole.CAREGIVER]:
            provider = await self.provider_repo.get_by_user(user_id)
            if not provider or booking.provider_id != provider.id:
                raise ForbiddenError("You don't have permission to cancel this booking")
        elif user_role != UserRole.ADMIN:
            raise ForbiddenError("You don't have permission to cancel this booking")

        if not booking.is_cancellable:
            raise ValidationError(f"Cannot cancel booking in '{booking.status}' status")

        # Check if cancellation is within allowed window
        if user_role != UserRole.ADMIN:
            # Check if booking is within 24 hours of scheduled time
            # For now, allow cancellation up to 2 hours before
            time_diff = booking.scheduled_date - datetime.now()
            if time_diff.total_seconds() < 7200:  # 2 hours
                raise ValidationError("Cannot cancel booking less than 2 hours before scheduled time")

        cancelled = await self.booking_repo.cancel_booking(booking_id, reason, user_id)

        # Add status history
        await self.history_repo.create(
            booking_id=booking_id,
            status=BookingStatus.CANCELLED,
            changed_by=user_id,
            changed_by_role=user_role.value,
            notes=notes or f"Cancelled: {reason}"
        )

        await self.session.flush()

        app_logger.info(f"Booking cancelled: {booking_id} by {user_role.value} {user_id}")
        return cancelled

    async def update_booking_status(
        self,
        booking_id: UUID,
        user_id: UUID,
        user_role: UserRole,
        new_status: BookingStatus,
        notes: Optional[str] = None
    ) -> Booking:
        """
        Update booking status with proper transitions.
        """
        booking = await self.booking_repo.get(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        # Check authorization and allowed transitions
        if user_role == UserRole.CUSTOMER:
            customer = await self.customer_repo.get_by_user(user_id)
            if not customer or booking.customer_id != customer.id:
                raise ForbiddenError("You don't have permission to update this booking")
            # Customers can only confirm completion
            if new_status != BookingStatus.CUSTOMER_CONFIRMED:
                raise ForbiddenError("Customers can only confirm completion")

        elif user_role in [UserRole.SERVICE_PROVIDER, UserRole.CAREGIVER]:
            provider = await self.provider_repo.get_by_user(user_id)
            if not provider or booking.provider_id != provider.id:
                raise ForbiddenError("You don't have permission to update this booking")

        elif user_role != UserRole.ADMIN:
            raise ForbiddenError("You don't have permission to update this booking")

        # Check if transition is allowed
        allowed_statuses = booking.can_update_status
        if new_status not in allowed_statuses and user_role != UserRole.ADMIN:
            raise ValidationError(
                f"Invalid status transition from '{booking.status}' to '{new_status}'. "
                f"Allowed: {[s.value for s in allowed_statuses]}"
            )

        # Handle specific status updates
        updated = None
        if new_status == BookingStatus.CONFIRMED:
            updated = await self.booking_repo.accept_booking(booking_id)
        elif new_status == BookingStatus.SERVICE_IN_PROGRESS:
            updated = await self.booking_repo.start_service(booking_id)
        elif new_status == BookingStatus.SERVICE_COMPLETED:
            updated = await self.booking_repo.complete_service(booking_id)
        elif new_status == BookingStatus.CUSTOMER_CONFIRMED:
            updated = await self.booking_repo.confirm_completion(booking_id)
        elif new_status == BookingStatus.CANCELLED:
            updated = await self.booking_repo.cancel_booking(
                booking_id,
                notes or "Cancelled by user",
                user_id
            )
        else:
            updated = await self.booking_repo.update_status(booking_id, new_status)

        if not updated:
            raise ValidationError(f"Failed to update booking status to '{new_status}'")

        # Add status history
        await self.history_repo.create(
            booking_id=booking_id,
            status=new_status,
            changed_by=user_id,
            changed_by_role=user_role.value,
            notes=notes
        )

        await self.session.flush()

        app_logger.info(f"Booking status updated: {booking_id} -> {new_status.value} by {user_role.value}")
        return updated

    async def start_service(
        self,
        booking_id: UUID,
        provider_id: UUID,
        notes: Optional[str] = None
    ) -> Booking:
        """
        Provider starts the service.
        """
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        booking = await self.booking_repo.get(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        if booking.provider_id != provider.id:
            raise ForbiddenError("You don't have permission to start this service")

        if not booking.can_start_service:
            raise ValidationError(f"Cannot start service in '{booking.status}' status")

        started = await self.booking_repo.start_service(booking_id)

        # Add status history
        await self.history_repo.create(
            booking_id=booking_id,
            status=BookingStatus.SERVICE_IN_PROGRESS,
            changed_by=provider.user_id,
            changed_by_role="PROVIDER",
            notes=notes or "Service started"
        )

        await self.session.flush()

        app_logger.info(f"Service started for booking: {booking_id}")
        return started

    async def complete_service(
        self,
        booking_id: UUID,
        provider_id: UUID,
        notes: Optional[str] = None
    ) -> Booking:
        """
        Provider completes the service.
        """
        provider = await self.provider_repo.get(provider_id)
        if not provider:
            raise NotFoundError("Provider", str(provider_id))

        booking = await self.booking_repo.get(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        if booking.provider_id != provider.id:
            raise ForbiddenError("You don't have permission to complete this service")

        if not booking.can_complete_service:
            raise ValidationError(f"Cannot complete service in '{booking.status}' status")

        completed = await self.booking_repo.complete_service(booking_id)

        # Add status history
        await self.history_repo.create(
            booking_id=booking_id,
            status=BookingStatus.SERVICE_COMPLETED,
            changed_by=provider.user_id,
            changed_by_role="PROVIDER",
            notes=notes or "Service completed"
        )

        # Increment provider jobs count
        await self.provider_repo.increment_jobs_completed(provider.id)

        await self.session.flush()

        app_logger.info(f"Service completed for booking: {booking_id}")
        return completed

    async def confirm_completion(
        self,
        booking_id: UUID,
        customer_id: UUID,
        notes: Optional[str] = None
    ) -> Booking:
        """
        Customer confirms service completion.
        """
        customer = await self.customer_repo.get_by_user(customer_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={customer_id}")

        booking = await self.booking_repo.get(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        if booking.customer_id != customer.id:
            raise ForbiddenError("You don't have permission to confirm this booking")

        if not booking.can_confirm_completion:
            raise ValidationError(f"Cannot confirm completion in '{booking.status}' status")

        confirmed = await self.booking_repo.confirm_completion(booking_id)

        # Add status history
        await self.history_repo.create(
            booking_id=booking_id,
            status=BookingStatus.CUSTOMER_CONFIRMED,
            changed_by=customer.user_id,
            changed_by_role="CUSTOMER",
            notes=notes or "Customer confirmed completion"
        )

        # This would trigger payment release, warranty creation, etc.
        # These will be implemented in later phases

        await self.session.flush()

        app_logger.info(f"Customer confirmed completion for booking: {booking_id}")
        return confirmed

    async def get_booking_status_history(self, booking_id: UUID, user_id: UUID, user_role: UserRole) -> List:
        """
        Get booking status history.
        """
        # Verify access
        await self.get_booking(booking_id, user_id, user_role)

        return await self.history_repo.get_by_booking(booking_id)

    async def get_allowed_status_transitions(self, booking_id: UUID) -> List[str]:
        """
        Get allowed status transitions for a booking.
        """
        booking = await self.booking_repo.get(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        return [s.value for s in booking.can_update_status]
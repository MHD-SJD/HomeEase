"""
Warranty service for digital warranty management.
"""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID
from datetime import datetime, timedelta
import hashlib
import json

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.warranty import Warranty, WarrantyStatus
from app.models.booking import BookingStatus
from app.repositories.warranty_repository import WarrantyRepository
from app.repositories.booking_repository import BookingRepository
from app.repositories.customer_repository import CustomerRepository
from app.repositories.provider_repository import ProviderRepository
from app.repositories.service_repository import ServiceRepository
from app.core.exceptions import NotFoundError, ValidationError, ConflictError
from app.core.logging import app_logger


class WarrantyService:
    """Service for warranty management."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.warranty_repo = WarrantyRepository(session)
        self.booking_repo = BookingRepository(session)
        self.customer_repo = CustomerRepository(session)
        self.provider_repo = ProviderRepository(session)
        self.service_repo = ServiceRepository(session)

    async def generate_warranty(
        self,
        booking_id: UUID,
        warranty_duration_days: int = 90,
        terms: Optional[str] = None
    ) -> Warranty:
        """
        Generate a digital warranty for a completed booking.
        """
        # Get booking
        booking = await self.booking_repo.get_with_details(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        if booking.status != BookingStatus.CUSTOMER_CONFIRMED:
            raise ValidationError(f"Cannot generate warranty for booking in '{booking.status}' status")

        # Check if warranty already exists
        existing = await self.warranty_repo.get_by_booking(booking_id)
        if existing:
            raise ConflictError("Warranty already exists for this booking")

        # Get service details
        service = await self.service_repo.get(booking.service_id)
        service_description = service.name if service else "Service"

        # Generate QR code identifier
        qr_code = self._generate_qr_code(booking_id)

        # Create warranty
        start_date = datetime.utcnow()
        expiry_date = start_date + timedelta(days=warranty_duration_days)

        warranty_data = {
            "booking_id": booking_id,
            "customer_id": booking.customer_id,
            "provider_id": booking.provider_id,
            "service_description": service_description,
            "parts_replaced": None,  # Will be updated later if needed
            "start_date": start_date,
            "expiry_date": expiry_date,
            "terms": terms or f"Standard warranty for {service_description}. Valid for {warranty_duration_days} days from date of service completion.",
            "qr_code_identifier": qr_code,
            "status": WarrantyStatus.ACTIVE,
            "warranty_duration_days": warranty_duration_days
        }

        warranty = await self.warranty_repo.create(warranty_data)
        await self.session.flush()

        app_logger.info(f"Warranty generated: {warranty.id} for booking {booking_id}")

        # TODO: Generate QR code image and upload to storage
        # TODO: Send notification to customer

        return warranty

    async def get_warranty(self, warranty_id: UUID, user_id: UUID, user_role: str) -> Warranty:
        """
        Get warranty with authorization.
        """
        warranty = await self.warranty_repo.get_with_details(warranty_id)
        if not warranty:
            raise NotFoundError("Warranty", str(warranty_id))

        # Check authorization
        if user_role == "CUSTOMER":
            customer = await self.customer_repo.get_by_user(user_id)
            if not customer or warranty.customer_id != customer.id:
                raise ValidationError("You don't have permission to view this warranty")
        elif user_role in ["SERVICE_PROVIDER", "CAREGIVER"]:
            provider = await self.provider_repo.get_by_user(user_id)
            if not provider or warranty.provider_id != provider.id:
                raise ValidationError("You don't have permission to view this warranty")

        return warranty

    async def get_customer_warranties(
        self,
        user_id: UUID,
        active_only: bool = True,
        limit: int = 20,
        offset: int = 0
    ) -> Tuple[List[Warranty], int]:
        """
        Get warranties for a customer.
        """
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        return await self.warranty_repo.get_by_customer(
            customer.id,
            active_only=active_only,
            limit=limit,
            offset=offset
        )

    async def verify_warranty(self, qr_code: str) -> Dict[str, Any]:
        """
        Verify a warranty by QR code.
        """
        warranty = await self.warranty_repo.get_by_qr_code(qr_code)
        if not warranty:
            return {
                "is_valid": False,
                "message": "Invalid warranty QR code",
                "warranty_id": None
            }

        # Get customer and provider names
        customer = await self.customer_repo.get(warranty.customer_id)
        provider = await self.provider_repo.get(warranty.provider_id)

        is_active = warranty.is_active
        days_remaining = warranty.days_remaining

        # Auto-expire if past expiry date
        if is_active and warranty.is_expired:
            await self.warranty_repo.update_status(warranty.id, WarrantyStatus.EXPIRED)
            await self.session.flush()
            is_active = False

        return {
            "warranty_id": warranty.id,
            "booking_id": warranty.booking_id,
            "customer_name": customer.user.full_name if customer else "Unknown",
            "provider_name": provider.display_name if provider else "Unknown",
            "service_description": warranty.service_description,
            "start_date": warranty.start_date,
            "expiry_date": warranty.expiry_date,
            "status": warranty.status,
            "is_active": is_active,
            "days_remaining": days_remaining,
            "is_valid": is_active,
            "message": "Warranty is valid and active" if is_active else "Warranty is not active"
        }

    async def update_warranty_status(
        self,
        warranty_id: UUID,
        status: WarrantyStatus,
        reason: Optional[str] = None,
        user_id: Optional[UUID] = None
    ) -> Warranty:
        """
        Update warranty status (admin only).
        """
        warranty = await self.warranty_repo.get(warranty_id)
        if not warranty:
            raise NotFoundError("Warranty", str(warranty_id))

        if status == WarrantyStatus.VOIDED and not reason:
            raise ValidationError("Reason required when voiding warranty")

        update_data = {"status": status}
        if status == WarrantyStatus.VOIDED:
            update_data["voided_at"] = datetime.utcnow()
            update_data["voided_reason"] = reason
        elif status == WarrantyStatus.CLAIMED:
            update_data["claimed_at"] = datetime.utcnow()

        warranty = await self.warranty_repo.update(warranty_id, update_data)
        await self.session.flush()

        app_logger.info(f"Warranty status updated: {warranty_id} -> {status}")
        return warranty

    async def expire_old_warranties(self) -> int:
        """
        Expire warranties that have passed their expiry date.
        """
        expired_count = await self.warranty_repo.expire_warranties()
        await self.session.flush()
        if expired_count > 0:
            app_logger.info(f"Expired {expired_count} warranties")
        return expired_count

    async def get_expiring_warranties(self, days_before: int = 7) -> List[Warranty]:
        """
        Get warranties that will expire soon.
        """
        return await self.warranty_repo.get_expiring_warranties(days_before)

    def _generate_qr_code(self, booking_id: UUID) -> str:
        """
        Generate unique QR code identifier.
        """
        # Create a unique string
        data = f"{booking_id}_{datetime.utcnow().timestamp()}"
        # Hash it
        hash_obj = hashlib.sha256(data.encode())
        # Take first 16 characters
        return hash_obj.hexdigest()[:16].upper()
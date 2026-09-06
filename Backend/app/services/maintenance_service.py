"""
Maintenance service for property maintenance history.
"""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID
from datetime import datetime

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.maintenance_record import MaintenanceRecord
from app.repositories.maintenance_record_repository import MaintenanceRecordRepository
from app.repositories.property_repository import PropertyRepository
from app.repositories.booking_repository import BookingRepository
from app.repositories.service_repository import ServiceRepository
from app.repositories.provider_repository import ProviderRepository
from app.core.exceptions import NotFoundError, ValidationError, ConflictError
from app.core.logging import app_logger


class MaintenanceService:
    """Service for maintenance record management."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.maintenance_repo = MaintenanceRecordRepository(session)
        self.property_repo = PropertyRepository(session)
        self.booking_repo = BookingRepository(session)
        self.service_repo = ServiceRepository(session)
        self.provider_repo = ProviderRepository(session)

    async def create_maintenance_record(
        self,
        data: Dict[str, Any],
        user_id: UUID
    ) -> MaintenanceRecord:
        """
        Create a maintenance record from a completed booking.
        """
        # Get booking
        booking = await self.booking_repo.get_with_details(data["booking_id"])
        if not booking:
            raise NotFoundError("Booking", str(data["booking_id"]))

        if booking.status != BookingStatus.CUSTOMER_CONFIRMED:
            raise ValidationError(f"Cannot create maintenance record for booking in '{booking.status}' status")

        # Get property
        property = await self.property_repo.get(data["property_id"])
        if not property:
            raise NotFoundError("Property", str(data["property_id"]))

        # Verify property belongs to customer
        if property.customer_id != booking.customer_id:
            raise ValidationError("Property does not belong to the booking customer")

        # Check if maintenance record already exists for this booking
        existing = await self.maintenance_repo.get_by_booking(data["booking_id"])
        if existing:
            raise ConflictError("Maintenance record already exists for this booking")

        # Set performed date if not provided
        if "performed_date" not in data or not data["performed_date"]:
            data["performed_date"] = datetime.utcnow()

        # Create record
        record_data = {
            "property_id": data["property_id"],
            "booking_id": data["booking_id"],
            "service_id": booking.service_id,
            "provider_id": booking.provider_id,
            "warranty_id": data.get("warranty_id"),
            "description": data.get("description", "Service completed"),
            "parts_used": data.get("parts_used"),
            "cost": data.get("cost", booking.agreed_price),
            "performed_date": data["performed_date"],
            "evidence_paths": data.get("evidence_paths", []),
            "notes": data.get("notes")
        }

        record = await self.maintenance_repo.create(record_data)
        await self.session.flush()

        app_logger.info(f"Maintenance record created: {record.id} for booking {data['booking_id']}")
        return record

    async def get_maintenance_record(
        self,
        record_id: UUID,
        user_id: UUID,
        user_role: str
    ) -> MaintenanceRecord:
        """
        Get maintenance record with authorization.
        """
        record = await self.maintenance_repo.get_with_details(record_id)
        if not record:
            raise NotFoundError("Maintenance record", str(record_id))

        # Check authorization
        if user_role == "CUSTOMER":
            # Check if customer owns the property
            property = await self.property_repo.get(record.property_id)
            customer = await self.customer_repo.get_by_user(user_id)
            if not property or not customer or property.customer_id != customer.id:
                raise ValidationError("You don't have permission to view this record")
        elif user_role == "ADMIN":
            pass  # Admin can view all
        else:
            raise ValidationError("You don't have permission to view this record")

        return record

    async def get_property_maintenance(
        self,
        property_id: UUID,
        user_id: UUID,
        limit: int = 50,
        offset: int = 0
    ) -> Tuple[List[MaintenanceRecord], int]:
        """
        Get maintenance records for a property.
        """
        # Verify user owns the property
        property = await self.property_repo.get(property_id)
        if not property:
            raise NotFoundError("Property", str(property_id))

        customer = await self.customer_repo.get_by_user(user_id)
        if not customer or property.customer_id != customer.id:
            raise ValidationError("You don't have permission to view this property")

        return await self.maintenance_repo.get_by_property(property_id, limit, offset)

    async def get_customer_maintenance(
        self,
        user_id: UUID,
        limit: int = 50,
        offset: int = 0
    ) -> Tuple[List[MaintenanceRecord], int]:
        """
        Get all maintenance records for a customer.
        """
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        return await self.maintenance_repo.get_by_customer(customer.id, limit, offset)

    async def get_maintenance_timeline(
        self,
        property_id: UUID,
        user_id: UUID,
        limit: int = 50,
        offset: int = 0
    ) -> List[Dict[str, Any]]:
        """
        Get chronological maintenance timeline for a property.
        """
        # Verify user owns the property
        property = await self.property_repo.get(property_id)
        if not property:
            raise NotFoundError("Property", str(property_id))

        customer = await self.customer_repo.get_by_user(user_id)
        if not customer or property.customer_id != customer.id:
            raise ValidationError("You don't have permission to view this property")

        return await self.maintenance_repo.get_timeline(property_id, limit, offset)

    async def update_maintenance_record(
        self,
        record_id: UUID,
        user_id: UUID,
        data: Dict[str, Any]
    ) -> MaintenanceRecord:
        """
        Update a maintenance record.
        """
        record = await self.maintenance_repo.get(record_id)
        if not record:
            raise NotFoundError("Maintenance record", str(record_id))

        # Check if user owns the property
        property = await self.property_repo.get(record.property_id)
        customer = await self.customer_repo.get_by_user(user_id)
        if not property or not customer or property.customer_id != customer.id:
            raise ValidationError("You don't have permission to update this record")

        updated = await self.maintenance_repo.update(record_id, data)
        await self.session.flush()

        app_logger.info(f"Maintenance record updated: {record_id}")
        return updated

    async def delete_maintenance_record(
        self,
        record_id: UUID,
        user_id: UUID
    ) -> bool:
        """
        Delete a maintenance record.
        """
        record = await self.maintenance_repo.get(record_id)
        if not record:
            raise NotFoundError("Maintenance record", str(record_id))

        # Check if user owns the property
        property = await self.property_repo.get(record.property_id)
        customer = await self.customer_repo.get_by_user(user_id)
        if not property or not customer or property.customer_id != customer.id:
            raise ValidationError("You don't have permission to delete this record")

        result = await self.maintenance_repo.delete(record_id)
        await self.session.flush()

        app_logger.info(f"Maintenance record deleted: {record_id}")
        return result
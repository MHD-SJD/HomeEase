"""
Customer service for customer management.
"""

from typing import Optional, Dict, Any, Tuple, List
from uuid import UUID
from datetime import datetime

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.customer import Customer
from app.models.user import User, UserRole
from app.repositories.customer_repository import CustomerRepository
from app.repositories.user_repository import UserRepository
from app.repositories.address_repository import AddressRepository
from app.repositories.emergency_contact_repository import EmergencyContactRepository
from app.core.exceptions import NotFoundError, ConflictError, ValidationError, ForbiddenError
from app.core.logging import app_logger
from app.core.security import generate_secret_key


class CustomerService:
    """Service for customer management."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.customer_repo = CustomerRepository(session)
        self.user_repo = UserRepository(session)
        self.address_repo = AddressRepository(session)
        self.emergency_contact_repo = EmergencyContactRepository(session)

    async def create_customer_profile(self, user_id: UUID, data: Dict[str, Any]) -> Customer:
        """Create a customer profile for a user."""
        # Check if user exists and is a customer
        user = await self.user_repo.get(user_id)
        if not user:
            raise NotFoundError("User", str(user_id))

        if user.role != UserRole.CUSTOMER:
            raise ValidationError("User must have CUSTOMER role")

        # Check if customer profile already exists
        existing = await self.customer_repo.get_by_user(user_id)
        if existing:
            raise ConflictError("Customer profile already exists")

        # Create customer profile
        customer = await self.customer_repo.create(user_id, data)

        # Create default notification preferences
        from app.models.notification_preference import NotificationPreference
        prefs = NotificationPreference(customer_id=customer.id)
        self.session.add(prefs)
        await self.session.flush()

        app_logger.info(f"Customer profile created for user: {user_id}")

        return customer

    async def get_customer_profile(self, user_id: UUID) -> Optional[Customer]:
        """Get customer profile for a user."""
        customer = await self.customer_repo.get_by_user_with_details(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")
        return customer

    async def get_customer_profile_by_id(self, customer_id: UUID) -> Optional[Customer]:
        """Get customer profile by ID."""
        customer = await self.customer_repo.get_with_details(customer_id)
        if not customer:
            raise NotFoundError("Customer", str(customer_id))
        return customer

    async def update_customer_profile(self, user_id: UUID, data: Dict[str, Any]) -> Customer:
        """Update customer profile."""
        # Get customer
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        # Update customer fields
        customer_data = {}
        user_data = {}

        # Separate customer and user fields
        for key, value in data.items():
            if hasattr(Customer, key):
                customer_data[key] = value
            elif key == "full_name" and hasattr(User, key):
                user_data[key] = value

        # Update customer
        if customer_data:
            customer = await self.customer_repo.update(customer.id, customer_data)

        # Update user
        if user_data:
            await self.user_repo.update(user_id, user_data)

        await self.session.flush()
        await self.session.refresh(customer)

        app_logger.info(f"Customer profile updated for user: {user_id}")

        return customer

    async def update_profile_image(self, user_id: UUID, image_path: str) -> Customer:
        """Update customer profile image."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        # Delete old image if exists
        if customer.profile_image:
            # TODO: Delete from storage
            pass

        customer = await self.customer_repo.update_profile_image(customer.id, image_path)
        await self.session.flush()

        app_logger.info(f"Profile image updated for user: {user_id}")

        return customer

    async def delete_customer_account(self, user_id: UUID) -> bool:
        """Delete (deactivate) customer account."""
        user = await self.user_repo.get(user_id)
        if not user:
            raise NotFoundError("User", str(user_id))

        # Soft delete - deactivate user
        user.is_active = False
        await self.session.flush()

        app_logger.info(f"Customer account deactivated: {user_id}")

        return True

    async def add_address(self, user_id: UUID, address_data: Dict[str, Any]) -> Dict[str, Any]:
        """Add address to customer profile."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        # Validate address type
        valid_types = ["HOME", "WORK", "OTHER"]
        if address_data.get("address_type") and address_data["address_type"] not in valid_types:
            raise ValidationError(f"Invalid address type. Must be one of: {', '.join(valid_types)}")

        # If no address exists, make this default
        existing_count = await self.address_repo.count_by_customer(customer.id)
        if existing_count == 0:
            address_data["is_default"] = True

        address = await self.address_repo.create(customer.id, address_data)
        await self.session.flush()

        app_logger.info(f"Address added for customer: {customer.id}")

        return {"id": address.id, "message": "Address added successfully"}

    async def get_addresses(self, user_id: UUID) -> List[Dict[str, Any]]:
        """Get all addresses for a customer."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        addresses = await self.address_repo.get_by_customer(customer.id)
        return [self._address_to_dict(addr) for addr in addresses]

    async def get_address(self, user_id: UUID, address_id: UUID) -> Dict[str, Any]:
        """Get a specific address."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        address = await self.address_repo.get(address_id)
        if not address or address.customer_id != customer.id:
            raise NotFoundError("Address", str(address_id))

        return self._address_to_dict(address)

    async def update_address(self, user_id: UUID, address_id: UUID, data: Dict[str, Any]) -> Dict[str, Any]:
        """Update an address."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        address = await self.address_repo.get(address_id)
        if not address or address.customer_id != customer.id:
            raise NotFoundError("Address", str(address_id))

        # Validate address type if provided
        if "address_type" in data and data["address_type"]:
            valid_types = ["HOME", "WORK", "OTHER"]
            if data["address_type"] not in valid_types:
                raise ValidationError(f"Invalid address type. Must be one of: {', '.join(valid_types)}")

        address = await self.address_repo.update(address_id, data)
        await self.session.flush()

        app_logger.info(f"Address updated: {address_id}")

        return self._address_to_dict(address)

    async def delete_address(self, user_id: UUID, address_id: UUID) -> bool:
        """Delete an address."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        address = await self.address_repo.get(address_id)
        if not address or address.customer_id != customer.id:
            raise NotFoundError("Address", str(address_id))

        # Check if it's the only address
        count = await self.address_repo.count_by_customer(customer.id)
        if count <= 1:
            raise ValidationError("Cannot delete the last address. Add another address first.")

        result = await self.address_repo.delete(address_id)
        await self.session.flush()

        app_logger.info(f"Address deleted: {address_id}")

        return result

    async def set_default_address(self, user_id: UUID, address_id: UUID) -> Dict[str, Any]:
        """Set an address as default."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        address = await self.address_repo.get(address_id)
        if not address or address.customer_id != customer.id:
            raise NotFoundError("Address", str(address_id))

        address = await self.address_repo.set_default(address_id)
        await self.session.flush()

        app_logger.info(f"Default address set: {address_id}")

        return self._address_to_dict(address)

    async def add_emergency_contact(self, user_id: UUID, contact_data: Dict[str, Any]) -> Dict[str, Any]:
        """Add emergency contact to customer profile."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        # If no contacts exist, make this primary
        existing_count = await self.emergency_contact_repo.count_by_customer(customer.id)
        if existing_count == 0:
            contact_data["is_primary"] = True

        contact = await self.emergency_contact_repo.create(customer.id, contact_data)
        await self.session.flush()

        app_logger.info(f"Emergency contact added for customer: {customer.id}")

        return {"id": contact.id, "message": "Emergency contact added successfully"}

    async def get_emergency_contacts(self, user_id: UUID) -> List[Dict[str, Any]]:
        """Get all emergency contacts for a customer."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        contacts = await self.emergency_contact_repo.get_by_customer(customer.id)
        return [self._contact_to_dict(contact) for contact in contacts]

    async def get_emergency_contact(self, user_id: UUID, contact_id: UUID) -> Dict[str, Any]:
        """Get a specific emergency contact."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        contact = await self.emergency_contact_repo.get(contact_id)
        if not contact or contact.customer_id != customer.id:
            raise NotFoundError("Emergency contact", str(contact_id))

        return self._contact_to_dict(contact)

    async def update_emergency_contact(self, user_id: UUID, contact_id: UUID, data: Dict[str, Any]) -> Dict[str, Any]:
        """Update an emergency contact."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        contact = await self.emergency_contact_repo.get(contact_id)
        if not contact or contact.customer_id != customer.id:
            raise NotFoundError("Emergency contact", str(contact_id))

        contact = await self.emergency_contact_repo.update(contact_id, data)
        await self.session.flush()

        app_logger.info(f"Emergency contact updated: {contact_id}")

        return self._contact_to_dict(contact)

    async def delete_emergency_contact(self, user_id: UUID, contact_id: UUID) -> bool:
        """Delete an emergency contact."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        contact = await self.emergency_contact_repo.get(contact_id)
        if not contact or contact.customer_id != customer.id:
            raise NotFoundError("Emergency contact", str(contact_id))

        # Check if it's the only contact
        count = await self.emergency_contact_repo.count_by_customer(customer.id)
        if count <= 1:
            raise ValidationError("Cannot delete the only emergency contact. Add another contact first.")

        result = await self.emergency_contact_repo.delete(contact_id)
        await self.session.flush()

        app_logger.info(f"Emergency contact deleted: {contact_id}")

        return result

    async def set_primary_contact(self, user_id: UUID, contact_id: UUID) -> Dict[str, Any]:
        """Set an emergency contact as primary."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        contact = await self.emergency_contact_repo.get(contact_id)
        if not contact or contact.customer_id != customer.id:
            raise NotFoundError("Emergency contact", str(contact_id))

        contact = await self.emergency_contact_repo.set_primary(contact_id)
        await self.session.flush()

        app_logger.info(f"Primary contact set: {contact_id}")

        return self._contact_to_dict(contact)

    async def update_notification_preferences(self, user_id: UUID, data: Dict[str, Any]) -> Dict[str, Any]:
        """Update customer notification preferences."""
        customer = await self.customer_repo.get_by_user(user_id)
        if not customer:
            raise NotFoundError("Customer", f"user_id={user_id}")

        prefs = customer.notification_preference
        if not prefs:
            from app.models.notification_preference import NotificationPreference
            prefs = NotificationPreference(customer_id=customer.id)
            self.session.add(prefs)
            await self.session.flush()

        for key, value in data.items():
            if value is not None and hasattr(prefs, key):
                setattr(prefs, key, value)

        await self.session.flush()
        await self.session.refresh(prefs)

        app_logger.info(f"Notification preferences updated for customer: {customer.id}")

        return {key: getattr(prefs, key) for key in data.keys()}

    def _address_to_dict(self, address) -> Dict[str, Any]:
        """Convert address to dictionary."""
        return {
            "id": str(address.id),
            "address_line1": address.address_line1,
            "address_line2": address.address_line2,
            "city": address.city,
            "district": address.district,
            "state": address.state,
            "postal_code": address.postal_code,
            "country": address.country,
            "latitude": float(address.latitude) if address.latitude else None,
            "longitude": float(address.longitude) if address.longitude else None,
            "address_type": address.address_type,
            "is_default": address.is_default,
            "is_active": address.is_active,
            "label": address.label,
            "full_address": address.full_address,
            "created_at": address.created_at.isoformat() if address.created_at else None,
            "updated_at": address.updated_at.isoformat() if address.updated_at else None,
        }

    def _contact_to_dict(self, contact) -> Dict[str, Any]:
        """Convert contact to dictionary."""
        return {
            "id": str(contact.id),
            "full_name": contact.full_name,
            "relationship": contact.relationship,
            "phone": contact.phone,
            "email": contact.email,
            "is_primary": contact.is_primary,
            "is_active": contact.is_active,
            "notes": contact.notes,
            "created_at": contact.created_at.isoformat() if contact.created_at else None,
            "updated_at": contact.updated_at.isoformat() if contact.updated_at else None,
        }
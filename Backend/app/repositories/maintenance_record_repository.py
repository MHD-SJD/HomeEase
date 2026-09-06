"""
Maintenance record repository.
"""

from typing import Optional, List, Tuple
from uuid import UUID
from datetime import datetime

from sqlalchemy import select, and_, func
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.maintenance_record import MaintenanceRecord


class MaintenanceRecordRepository:
    """Repository for MaintenanceRecord model operations."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(self, data: dict) -> MaintenanceRecord:
        """Create a new maintenance record."""
        record = MaintenanceRecord(**data)
        self.session.add(record)
        await self.session.flush()
        await self.session.refresh(record)
        return record

    async def get(self, record_id: UUID) -> Optional[MaintenanceRecord]:
        """Get maintenance record by ID."""
        query = select(MaintenanceRecord).where(MaintenanceRecord.id == record_id)
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_with_details(self, record_id: UUID) -> Optional[MaintenanceRecord]:
        """Get maintenance record with related data."""
        query = (
            select(MaintenanceRecord)
            .where(MaintenanceRecord.id == record_id)
            .options(
                selectinload(MaintenanceRecord.property),
                selectinload(MaintenanceRecord.booking),
                selectinload(MaintenanceRecord.service),
                selectinload(MaintenanceRecord.provider),
                selectinload(MaintenanceRecord.warranty),
            )
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_property(
        self,
        property_id: UUID,
        limit: int = 50,
        offset: int = 0
    ) -> Tuple[List[MaintenanceRecord], int]:
        """Get maintenance records by property."""
        query = select(MaintenanceRecord).where(
            MaintenanceRecord.property_id == property_id
        ).order_by(MaintenanceRecord.performed_date.desc())

        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        query = query.offset(offset).limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def get_by_booking(self, booking_id: UUID) -> Optional[MaintenanceRecord]:
        """Get maintenance record by booking ID."""
        query = select(MaintenanceRecord).where(
            MaintenanceRecord.booking_id == booking_id
        )
        result = await self.session.execute(query)
        return result.scalar_one_or_none()

    async def get_by_customer(
        self,
        customer_id: UUID,
        limit: int = 50,
        offset: int = 0
    ) -> Tuple[List[MaintenanceRecord], int]:
        """Get maintenance records by customer (via properties)."""
        from app.models.property import Property
        property_ids_query = select(Property.id).where(Property.customer_id == customer_id)

        query = select(MaintenanceRecord).where(
            MaintenanceRecord.property_id.in_(property_ids_query)
        ).order_by(MaintenanceRecord.performed_date.desc())

        count_query = select(func.count()).select_from(query.subquery())
        count_result = await self.session.execute(count_query)
        total = count_result.scalar() or 0

        query = query.offset(offset).limit(limit)
        result = await self.session.execute(query)
        return result.scalars().all(), total

    async def update(self, record_id: UUID, data: dict) -> Optional[MaintenanceRecord]:
        """Update maintenance record."""
        record = await self.get(record_id)
        if not record:
            return None
        for key, value in data.items():
            if value is not None and hasattr(record, key):
                setattr(record, key, value)
        await self.session.flush()
        await self.session.refresh(record)
        return record

    async def delete(self, record_id: UUID) -> bool:
        """Delete maintenance record (soft delete)."""
        record = await self.get(record_id)
        if not record:
            return False
        record.is_active = False
        await self.session.flush()
        return True

    async def get_timeline(
        self,
        property_id: UUID,
        limit: int = 50,
        offset: int = 0
    ) -> List[dict]:
        """Get maintenance timeline for a property."""
        records, total = await self.get_by_property(property_id, limit, offset)

        timeline = []
        for record in records:
            timeline.append({
                "id": record.id,
                "date": record.performed_date,
                "service_name": record.service_name,
                "provider_name": record.provider_name,
                "description": record.description,
                "cost": float(record.cost) if record.cost else None,
                "warranty_id": record.warranty_id,
                "warranty_qr": record.warranty.qr_code_identifier if record.warranty else None,
                "type": "maintenance"
            })

        return timeline
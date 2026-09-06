"""
Add warranty and maintenance tables.

Revision ID: 009
Revises: 008
Create Date: 2024-01-09 00:00:00.000000
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID, ENUM

# revision identifiers, used by Alembic.
revision: str = '009'
down_revision: Union[str, None] = '008'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Add warranty and maintenance tables."""

    # Create enums
    warranty_status_enum = ENUM(
        'ACTIVE', 'EXPIRED', 'CLAIMED', 'VOIDED',
        name='warranty_status',
        create_type=True
    )
    warranty_status_enum.create(op.get_bind(), checkfirst=True)

    property_type_enum = ENUM(
        'APARTMENT', 'HOUSE', 'COMMERCIAL', 'VILLA', 'OFFICE', 'OTHER',
        name='property_type',
        create_type=True
    )
    property_type_enum.create(op.get_bind(), checkfirst=True)

    # Create warranties table
    op.create_table(
        'warranties',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('booking_id', UUID(as_uuid=True), nullable=False),
        sa.Column('customer_id', UUID(as_uuid=True), nullable=False),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('service_description', sa.Text, nullable=False),
        sa.Column('parts_replaced', sa.Text, nullable=True),
        sa.Column('start_date', sa.DateTime, nullable=False, server_default=sa.text('now()')),
        sa.Column('expiry_date', sa.DateTime, nullable=False),
        sa.Column('terms', sa.Text, nullable=True),
        sa.Column('qr_code_identifier', sa.String(100), nullable=False),
        sa.Column('status', warranty_status_enum, nullable=False, server_default='ACTIVE'),
        sa.Column('claimed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('voided_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('voided_reason', sa.Text, nullable=True),
        sa.Column('warranty_duration_days', sa.Integer, nullable=False, server_default='90'),
        sa.Column('metadata', sa.JSON, nullable=True, server_default='{}'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['booking_id'], ['bookings.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['customer_id'], ['customers.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('booking_id', name='uq_warranties_booking_id'),
        sa.UniqueConstraint('qr_code_identifier', name='uq_warranties_qr_code'),
    )

    op.create_index('ix_warranties_customer', 'warranties', ['customer_id'])
    op.create_index('ix_warranties_provider', 'warranties', ['provider_id'])
    op.create_index('ix_warranties_status', 'warranties', ['status'])
    op.create_index('ix_warranties_expiry', 'warranties', ['expiry_date'])

    # Create properties table
    op.create_table(
        'properties',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('customer_id', UUID(as_uuid=True), nullable=False),
        sa.Column('name', sa.String(100), nullable=False),
        sa.Column('address', sa.Text, nullable=False),
        sa.Column('latitude', sa.DECIMAL(10, 8), nullable=True),
        sa.Column('longitude', sa.DECIMAL(11, 8), nullable=True),
        sa.Column('property_type', property_type_enum, nullable=False, server_default='HOUSE'),
        sa.Column('rooms', sa.Integer, nullable=True),
        sa.Column('floor_area', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('year_built', sa.Integer, nullable=True),
        sa.Column('is_default', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('is_active', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('notes', sa.Text, nullable=True),
        sa.Column('metadata', sa.JSON, nullable=True, server_default='{}'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['customer_id'], ['customers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )

    op.create_index('ix_properties_customer', 'properties', ['customer_id'])
    op.create_index('ix_properties_customer_default', 'properties', ['customer_id', 'is_default'])
    op.create_index('ix_properties_type', 'properties', ['property_type'])
    op.create_index('ix_properties_location', 'properties', ['latitude', 'longitude'])

    # Create maintenance_records table
    op.create_table(
        'maintenance_records',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('property_id', UUID(as_uuid=True), nullable=False),
        sa.Column('booking_id', UUID(as_uuid=True), nullable=False),
        sa.Column('service_id', UUID(as_uuid=True), nullable=False),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('warranty_id', UUID(as_uuid=True), nullable=True),
        sa.Column('description', sa.Text, nullable=False),
        sa.Column('parts_used', sa.Text, nullable=True),
        sa.Column('cost', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('performed_date', sa.DateTime, nullable=False, server_default=sa.text('now()')),
        sa.Column('evidence_paths', sa.JSON, nullable=True, server_default='[]'),
        sa.Column('notes', sa.Text, nullable=True),
        sa.Column('is_active', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['property_id'], ['properties.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['booking_id'], ['bookings.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['service_id'], ['services.id'], ondelete='RESTRICT'),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['warranty_id'], ['warranties.id'], ondelete='SET NULL'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('booking_id', name='uq_maintenance_records_booking_id'),
    )

    op.create_index('ix_maintenance_records_property', 'maintenance_records', ['property_id'])
    op.create_index('ix_maintenance_records_service', 'maintenance_records', ['service_id'])
    op.create_index('ix_maintenance_records_provider', 'maintenance_records', ['provider_id'])
    op.create_index('ix_maintenance_records_performed', 'maintenance_records', ['performed_date'])
    op.create_index('ix_maintenance_records_warranty', 'maintenance_records', ['warranty_id'])


def downgrade() -> None:
    """Drop warranty and maintenance tables."""
    op.drop_table('maintenance_records')
    op.drop_table('properties')
    op.drop_table('warranties')
    op.execute('DROP TYPE IF EXISTS property_type')
    op.execute('DROP TYPE IF EXISTS warranty_status')
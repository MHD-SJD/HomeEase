"""
Add bookings tables.

Revision ID: 007
Revises: 006
Create Date: 2024-01-07 00:00:00.000000
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID, ENUM

# revision identifiers, used by Alembic.
revision: str = '007'
down_revision: Union[str, None] = '006'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Add bookings tables."""

    # Create enums
    booking_status_enum = ENUM(
        'PENDING_PROVIDER_ACCEPTANCE', 'CONFIRMED', 'PROVIDER_ON_THE_WAY',
        'PROVIDER_ARRIVED', 'SERVICE_IN_PROGRESS', 'SERVICE_COMPLETED',
        'CUSTOMER_CONFIRMED', 'CANCELLED', 'REASSIGNMENT_IN_PROGRESS',
        'DISPUTED',
        name='booking_status',
        create_type=True
    )
    booking_status_enum.create(op.get_bind(), checkfirst=True)

    booking_type_enum = ENUM(
        'DIRECT_SELECTION', 'QUICK_BOOKING', 'REVERSE_BIDDING',
        name='booking_type',
        create_type=True
    )
    booking_type_enum.create(op.get_bind(), checkfirst=True)

    # Create bookings table
    op.create_table(
        'bookings',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('customer_id', UUID(as_uuid=True), nullable=False),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('service_id', UUID(as_uuid=True), nullable=False),
        sa.Column('service_request_id', UUID(as_uuid=True), nullable=True),
        sa.Column('quotation_id', UUID(as_uuid=True), nullable=True),
        sa.Column('booking_type', booking_type_enum, nullable=False, server_default='DIRECT_SELECTION'),
        sa.Column('scheduled_date', sa.DateTime, nullable=False),
        sa.Column('scheduled_time', sa.String(10), nullable=False),
        sa.Column('location_lat', sa.DECIMAL(10, 8), nullable=True),
        sa.Column('location_lng', sa.DECIMAL(11, 8), nullable=True),
        sa.Column('address', sa.Text, nullable=True),
        sa.Column('agreed_price', sa.DECIMAL(10, 2), nullable=False),
        sa.Column('status', booking_status_enum, nullable=False, server_default='PENDING_PROVIDER_ACCEPTANCE'),
        sa.Column('customer_notes', sa.Text, nullable=True),
        sa.Column('provider_notes', sa.Text, nullable=True),
        sa.Column('started_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('completed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('cancelled_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('cancellation_reason', sa.Text, nullable=True),
        sa.Column('cancelled_by', UUID(as_uuid=True), nullable=True),
        sa.Column('confirmed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('customer_confirmed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('metadata', sa.JSON, nullable=True, server_default='{}'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['customer_id'], ['customers.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['service_id'], ['services.id'], ondelete='RESTRICT'),
        sa.ForeignKeyConstraint(['service_request_id'], ['service_requests.id'], ondelete='SET NULL'),
        sa.ForeignKeyConstraint(['quotation_id'], ['quotations.id'], ondelete='SET NULL'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('quotation_id', name='uq_bookings_quotation_id'),
        sa.CheckConstraint(
            "scheduled_date >= CURRENT_DATE",
            name='ck_bookings_scheduled_date_not_past'
        ),
    )

    # Create indexes
    op.create_index('ix_bookings_customer_status', 'bookings', ['customer_id', 'status'])
    op.create_index('ix_bookings_provider_status', 'bookings', ['provider_id', 'status'])
    op.create_index('ix_bookings_service', 'bookings', ['service_id'])
    op.create_index('ix_bookings_scheduled_date', 'bookings', ['scheduled_date'])
    op.create_index('ix_bookings_status', 'bookings', ['status'])

    # Create booking_status_history table
    op.create_table(
        'booking_status_history',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('booking_id', UUID(as_uuid=True), nullable=False),
        sa.Column('status', booking_status_enum, nullable=False),
        sa.Column('changed_by', UUID(as_uuid=True), nullable=True),
        sa.Column('changed_by_role', sa.String(20), nullable=True),
        sa.Column('notes', sa.Text, nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['booking_id'], ['bookings.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_booking_status_history_booking', 'booking_status_history', ['booking_id'])
    op.create_index('ix_booking_status_history_created', 'booking_status_history', ['created_at'])

    # Create cancellation_records table
    op.create_table(
        'cancellation_records',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('booking_id', UUID(as_uuid=True), nullable=False),
        sa.Column('cancelled_by', UUID(as_uuid=True), nullable=False),
        sa.Column('cancelled_by_role', sa.String(20), nullable=False),
        sa.Column('reason', sa.Text, nullable=False),
        sa.Column('initiated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('confirmed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('is_automatic', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('refund_processed', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('refund_amount', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('notes', sa.Text, nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['booking_id'], ['bookings.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('booking_id', name='uq_cancellation_records_booking_id'),
    )
    op.create_index('ix_cancellation_records_booking', 'cancellation_records', ['booking_id'])


def downgrade() -> None:
    """Drop bookings tables."""
    op.drop_table('cancellation_records')
    op.drop_table('booking_status_history')
    op.drop_table('bookings')
    op.execute('DROP TYPE IF EXISTS booking_type')
    op.execute('DROP TYPE IF EXISTS booking_status')
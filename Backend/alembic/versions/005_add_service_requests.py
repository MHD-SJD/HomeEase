"""
Add service requests tables.

Revision ID: 005
Revises: 004
Create Date: 2024-01-05 00:00:00.000000
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID, ENUM

# revision identifiers, used by Alembic.
revision: str = '005'
down_revision: Union[str, None] = '004'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Add service requests tables."""

    # Create enums
    request_urgency_enum = ENUM(
        'LOW', 'MEDIUM', 'HIGH', 'EMERGENCY',
        name='request_urgency',
        create_type=True
    )
    request_urgency_enum.create(op.get_bind(), checkfirst=True)

    request_status_enum = ENUM(
        'DRAFT', 'PUBLISHED', 'QUOTING', 'ACCEPTED', 'BOOKED', 'EXPIRED', 'CANCELLED',
        name='request_status',
        create_type=True
    )
    request_status_enum.create(op.get_bind(), checkfirst=True)

    # Create service_requests table
    op.create_table(
        'service_requests',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('customer_id', UUID(as_uuid=True), nullable=False),
        sa.Column('service_id', UUID(as_uuid=True), nullable=False),
        sa.Column('description', sa.Text, nullable=True),
        sa.Column('location_lat', sa.DECIMAL(10, 8), nullable=True),
        sa.Column('location_lng', sa.DECIMAL(11, 8), nullable=True),
        sa.Column('address', sa.Text, nullable=True),
        sa.Column('preferred_date', sa.DateTime, nullable=True),
        sa.Column('preferred_time', sa.String(10), nullable=True),
        sa.Column('duration_estimate', sa.Integer, nullable=True),
        sa.Column('urgency', request_urgency_enum, nullable=False, server_default='MEDIUM'),
        sa.Column('estimated_budget', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('status', request_status_enum, nullable=False, server_default='DRAFT'),
        sa.Column('published_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('expires_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('accepted_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('cancelled_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('cancellation_reason', sa.Text, nullable=True),
        sa.Column('metadata', sa.JSON, nullable=True, server_default='{}'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['customer_id'], ['customers.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['service_id'], ['services.id'], ondelete='RESTRICT'),
        sa.PrimaryKeyConstraint('id'),
    )

    # Create indexes
    op.create_index('ix_service_requests_customer_status', 'service_requests', ['customer_id', 'status'])
    op.create_index('ix_service_requests_service_status', 'service_requests', ['service_id', 'status'])
    op.create_index('ix_service_requests_status_published', 'service_requests', ['status', 'published_at'])
    op.create_index('ix_service_requests_location', 'service_requests', ['location_lat', 'location_lng'])

    # Create request_images table
    op.create_table(
        'request_images',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('request_id', UUID(as_uuid=True), nullable=False),
        sa.Column('file_path', sa.String(500), nullable=False),
        sa.Column('file_name', sa.String(255), nullable=False),
        sa.Column('file_size', sa.Integer, nullable=False),
        sa.Column('mime_type', sa.String(100), nullable=False),
        sa.Column('is_primary', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('uploaded_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['request_id'], ['service_requests.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_request_images_request_id', 'request_images', ['request_id'])


def downgrade() -> None:
    """Drop service requests tables."""
    op.drop_table('request_images')
    op.drop_table('service_requests')

    # Drop enums
    op.execute('DROP TYPE IF EXISTS request_status')
    op.execute('DROP TYPE IF EXISTS request_urgency')
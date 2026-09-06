"""
Add customer tables.

Revision ID: 002
Revises: 001
Create Date: 2024-01-02 00:00:00.000000
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

# revision identifiers, used by Alembic.
revision: str = '002'
down_revision: Union[str, None] = '001'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Add customer tables."""
    # Create customers table
    op.create_table(
        'customers',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('user_id', UUID(as_uuid=True), nullable=False),
        sa.Column('profile_image', sa.String(500), nullable=True),
        sa.Column('date_of_birth', sa.DateTime, nullable=True),
        sa.Column('preferred_language', sa.String(10), nullable=False, server_default='en'),
        sa.Column('timezone', sa.String(50), nullable=False, server_default='Asia/Colombo'),
        sa.Column('bio', sa.Text, nullable=True),
        sa.Column('profile_completed', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_customers_user_id', 'customers', ['user_id'], unique=True)

    # Create customer_addresses table
    op.create_table(
        'customer_addresses',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('customer_id', UUID(as_uuid=True), nullable=False),
        sa.Column('address_line1', sa.String(255), nullable=False),
        sa.Column('address_line2', sa.String(255), nullable=True),
        sa.Column('city', sa.String(100), nullable=False),
        sa.Column('district', sa.String(100), nullable=True),
        sa.Column('state', sa.String(100), nullable=True),
        sa.Column('postal_code', sa.String(20), nullable=True),
        sa.Column('country', sa.String(100), nullable=False, server_default='Sri Lanka'),
        sa.Column('latitude', sa.DECIMAL(10, 8), nullable=True),
        sa.Column('longitude', sa.DECIMAL(11, 8), nullable=True),
        sa.Column('address_type', sa.String(50), nullable=False, server_default='HOME'),
        sa.Column('is_default', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('is_active', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('label', sa.String(50), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['customer_id'], ['customers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_customer_addresses_customer_id', 'customer_addresses', ['customer_id'])
    op.create_index('ix_customer_addresses_customer_default', 'customer_addresses', ['customer_id', 'is_default'])
    op.create_index('ix_customer_addresses_location', 'customer_addresses', ['latitude', 'longitude'])

    # Create emergency_contacts table
    op.create_table(
        'emergency_contacts',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('customer_id', UUID(as_uuid=True), nullable=False),
        sa.Column('full_name', sa.String(100), nullable=False),
        sa.Column('relationship', sa.String(50), nullable=False),
        sa.Column('phone', sa.String(20), nullable=False),
        sa.Column('email', sa.String(255), nullable=True),
        sa.Column('is_primary', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('is_active', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('notes', sa.String(255), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['customer_id'], ['customers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_emergency_contacts_customer_id', 'emergency_contacts', ['customer_id'])
    op.create_index('ix_emergency_contacts_customer_primary', 'emergency_contacts', ['customer_id', 'is_primary'])

    # Create notification_preferences table
    op.create_table(
        'notification_preferences',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('customer_id', UUID(as_uuid=True), nullable=False),
        sa.Column('booking_updates', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('quotes', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('promotions', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('sos_alerts', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('warranty_reminders', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('payment_updates', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('email_notifications', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('sms_notifications', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('push_notifications', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('quiet_hours_start', sa.String(5), nullable=True),
        sa.Column('quiet_hours_end', sa.String(5), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['customer_id'], ['customers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_notification_preferences_customer_id', 'notification_preferences', ['customer_id'], unique=True)


def downgrade() -> None:
    """Drop customer tables."""
    op.drop_table('notification_preferences')
    op.drop_table('emergency_contacts')
    op.drop_table('customer_addresses')
    op.drop_table('customers')
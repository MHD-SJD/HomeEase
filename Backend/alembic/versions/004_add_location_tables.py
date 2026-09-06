"""
Add location fields for customers and providers.

Revision ID: 004
Revises: 003
Create Date: 2024-01-04 00:00:00.000000
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

# revision identifiers, used by Alembic.
revision: str = '004'
down_revision: Union[str, None] = '003'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Add location fields."""

    # Add location fields to customers
    op.add_column('customers',
        sa.Column('last_latitude', sa.DECIMAL(10, 8), nullable=True)
    )
    op.add_column('customers',
        sa.Column('last_longitude', sa.DECIMAL(11, 8), nullable=True)
    )
    op.add_column('customers',
        sa.Column('last_location_updated', sa.DateTime(timezone=True), nullable=True)
    )
    op.add_column('customers',
        sa.Column('saved_home_location_lat', sa.DECIMAL(10, 8), nullable=True)
    )
    op.add_column('customers',
        sa.Column('saved_home_location_lng', sa.DECIMAL(11, 8), nullable=True)
    )

    # Add geocoding fields to customer_addresses
    op.add_column('customer_addresses',
        sa.Column('place_id', sa.String(255), nullable=True)
    )
    op.add_column('customer_addresses',
        sa.Column('formatted_address', sa.Text, nullable=True)
    )
    op.add_column('customer_addresses',
        sa.Column('geocoding_accuracy', sa.String(50), nullable=True)
    )

    # Add location fields to service_providers
    op.add_column('service_providers',
        sa.Column('service_latitude', sa.DECIMAL(10, 8), nullable=True)
    )
    op.add_column('service_providers',
        sa.Column('service_longitude', sa.DECIMAL(11, 8), nullable=True)
    )
    op.add_column('service_providers',
        sa.Column('service_address', sa.Text, nullable=True)
    )

    # Create indexes for location queries
    op.create_index('ix_customers_last_location', 'customers', ['last_latitude', 'last_longitude'])
    op.create_index('ix_customers_home_location', 'customers', ['saved_home_location_lat', 'saved_home_location_lng'])
    op.create_index('ix_service_providers_service_location', 'service_providers', ['service_latitude', 'service_longitude'])


def downgrade() -> None:
    """Remove location fields."""
    op.drop_index('ix_service_providers_service_location', table_name='service_providers')
    op.drop_index('ix_customers_home_location', table_name='customers')
    op.drop_index('ix_customers_last_location', table_name='customers')

    op.drop_column('service_providers', 'service_address')
    op.drop_column('service_providers', 'service_longitude')
    op.drop_column('service_providers', 'service_latitude')

    op.drop_column('customer_addresses', 'geocoding_accuracy')
    op.drop_column('customer_addresses', 'formatted_address')
    op.drop_column('customer_addresses', 'place_id')

    op.drop_column('customers', 'saved_home_location_lng')
    op.drop_column('customers', 'saved_home_location_lat')
    op.drop_column('customers', 'last_location_updated')
    op.drop_column('customers', 'last_longitude')
    op.drop_column('customers', 'last_latitude')
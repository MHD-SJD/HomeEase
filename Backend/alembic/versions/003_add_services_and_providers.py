"""
Add services and providers tables.

Revision ID: 003
Revises: 002
Create Date: 2024-01-03 00:00:00.000000
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID, ENUM

# revision identifiers, used by Alembic.
revision: str = '003'
down_revision: Union[str, None] = '002'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Add services and providers tables."""

    # Create enums
    verification_status_enum = ENUM(
        'PENDING', 'UNDER_REVIEW', 'VERIFIED', 'REJECTED', 'SUSPENDED',
        name='verification_status',
        create_type=True
    )
    verification_status_enum.create(op.get_bind(), checkfirst=True)

    document_type_enum = ENUM(
        'ID_PROOF', 'BUSINESS_LICENSE', 'INSURANCE', 'CERTIFICATION',
        'QUALIFICATION', 'PROFILE_PHOTO', 'OTHER',
        name='document_type',
        create_type=True
    )
    document_type_enum.create(op.get_bind(), checkfirst=True)

    document_status_enum = ENUM(
        'PENDING', 'UNDER_REVIEW', 'VERIFIED', 'REJECTED',
        name='document_status',
        create_type=True
    )
    document_status_enum.create(op.get_bind(), checkfirst=True)

    caregiver_specialization_enum = ENUM(
        'ELDER_CARE', 'CHILDCARE', 'HOME_NURSING', 'DISABILITY_CARE',
        'PALLIATIVE_CARE', 'RESPITE_CARE',
        name='caregiver_specialization',
        create_type=True
    )
    caregiver_specialization_enum.create(op.get_bind(), checkfirst=True)

    # Create service_categories table
    op.create_table(
        'service_categories',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('name', sa.String(100), nullable=False, unique=True),
        sa.Column('slug', sa.String(100), nullable=False, unique=True),
        sa.Column('description', sa.Text, nullable=True),
        sa.Column('parent_id', UUID(as_uuid=True), nullable=True),
        sa.Column('icon', sa.String(50), nullable=True),
        sa.Column('display_order', sa.Integer, nullable=False, server_default='0'),
        sa.Column('is_active', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['parent_id'], ['service_categories.id'], ondelete='SET NULL'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_service_categories_parent', 'service_categories', ['parent_id'])
    op.create_index('ix_service_categories_active', 'service_categories', ['is_active'])

    # Create services table
    op.create_table(
        'services',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('category_id', UUID(as_uuid=True), nullable=False),
        sa.Column('name', sa.String(150), nullable=False),
        sa.Column('slug', sa.String(150), nullable=False, unique=True),
        sa.Column('description', sa.Text, nullable=True),
        sa.Column('base_price', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('estimated_duration', sa.Integer, nullable=True),
        sa.Column('is_active', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('requires_quote', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('display_order', sa.Integer, nullable=False, server_default='0'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['category_id'], ['service_categories.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_services_category_active', 'services', ['category_id', 'is_active'])
    op.create_index('ix_services_name', 'services', ['name'])
    op.create_index('ix_services_slug', 'services', ['slug'])

    # Create service_providers table
    op.create_table(
        'service_providers',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('user_id', UUID(as_uuid=True), nullable=False),
        sa.Column('company_name', sa.String(100), nullable=True),
        sa.Column('description', sa.Text, nullable=True),
        sa.Column('profile_image', sa.String(500), nullable=True),
        sa.Column('experience_years', sa.Integer, nullable=False, server_default='0'),
        sa.Column('rating_avg', sa.DECIMAL(3, 2), nullable=False, server_default='0.00'),
        sa.Column('rating_count', sa.Integer, nullable=False, server_default='0'),
        sa.Column('jobs_completed', sa.Integer, nullable=False, server_default='0'),
        sa.Column('verification_status', verification_status_enum, nullable=False, server_default='PENDING'),
        sa.Column('verified_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('verified_by', UUID(as_uuid=True), nullable=True),
        sa.Column('rejection_reason', sa.Text, nullable=True),
        sa.Column('is_available', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('hourly_rate', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('service_area_radius', sa.Integer, nullable=False, server_default='10'),
        sa.Column('response_time_avg', sa.Integer, nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['verified_by'], ['users.id']),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_service_providers_user_id', 'service_providers', ['user_id'], unique=True)
    op.create_index('ix_service_providers_verification_status', 'service_providers', ['verification_status'])
    op.create_index('ix_service_providers_rating', 'service_providers', ['rating_avg', 'rating_count'])
    op.create_index('ix_service_providers_availability', 'service_providers', ['is_available', 'verification_status'])

    # Create caregivers table
    op.create_table(
        'caregivers',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('specialization', caregiver_specialization_enum, nullable=False),
        sa.Column('qualifications', sa.JSON, nullable=True),
        sa.Column('certifications', sa.JSON, nullable=True),
        sa.Column('experience_years', sa.Integer, nullable=False, server_default='0'),
        sa.Column('is_verified', sa.Boolean, nullable=False, server_default='false'),
        sa.Column('verified_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_caregivers_provider_id', 'caregivers', ['provider_id'], unique=True)

    # Create provider_services table
    op.create_table(
        'provider_services',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('service_id', UUID(as_uuid=True), nullable=False),
        sa.Column('price', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('estimated_duration', sa.Integer, nullable=True),
        sa.Column('is_active', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['service_id'], ['services.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_provider_services_provider_service', 'provider_services', ['provider_id', 'service_id'], unique=True)
    op.create_index('ix_provider_services_active', 'provider_services', ['is_active'])

    # Create provider_availability table
    op.create_table(
        'provider_availability',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('day_of_week', sa.Integer, nullable=False),
        sa.Column('start_time', sa.Time, nullable=False),
        sa.Column('end_time', sa.Time, nullable=False),
        sa.Column('is_available', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('notes', sa.String(255), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('provider_id', 'day_of_week', name='uq_provider_day'),
    )
    op.create_index('ix_provider_availability_day', 'provider_availability', ['day_of_week'])
    op.create_index('ix_provider_availability_available', 'provider_availability', ['is_available'])

    # Create provider_documents table
    op.create_table(
        'provider_documents',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('document_type', document_type_enum, nullable=False),
        sa.Column('file_path', sa.String(500), nullable=False),
        sa.Column('file_name', sa.String(255), nullable=False),
        sa.Column('file_size', sa.Integer, nullable=False),
        sa.Column('mime_type', sa.String(100), nullable=False),
        sa.Column('status', document_status_enum, nullable=False, server_default='PENDING'),
        sa.Column('verified_by', UUID(as_uuid=True), nullable=True),
        sa.Column('verified_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('rejection_reason', sa.Text, nullable=True),
        sa.Column('is_active', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['verified_by'], ['users.id']),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_provider_documents_type', 'provider_documents', ['document_type'])
    op.create_index('ix_provider_documents_status', 'provider_documents', ['status'])

    # Create provider_locations table
    op.create_table(
        'provider_locations',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('latitude', sa.DECIMAL(10, 8), nullable=False),
        sa.Column('longitude', sa.DECIMAL(11, 8), nullable=False),
        sa.Column('accuracy', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('last_updated', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_provider_locations_provider_id', 'provider_locations', ['provider_id'], unique=True)
    op.create_index('ix_provider_locations_coordinates', 'provider_locations', ['latitude', 'longitude'])
    op.create_index('ix_provider_locations_last_updated', 'provider_locations', ['last_updated'])


def downgrade() -> None:
    """Drop all tables."""
    op.drop_table('provider_locations')
    op.drop_table('provider_documents')
    op.drop_table('provider_availability')
    op.drop_table('provider_services')
    op.drop_table('caregivers')
    op.drop_table('service_providers')
    op.drop_table('services')
    op.drop_table('service_categories')

    # Drop enums
    op.execute('DROP TYPE IF EXISTS caregiver_specialization')
    op.execute('DROP TYPE IF EXISTS document_status')
    op.execute('DROP TYPE IF EXISTS document_type')
    op.execute('DROP TYPE IF EXISTS verification_status')
"""
Add quotations tables.

Revision ID: 006
Revises: 005
Create Date: 2024-01-06 00:00:00.000000
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID, ENUM

# revision identifiers, used by Alembic.
revision: str = '006'
down_revision: Union[str, None] = '005'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Add quotations tables."""

    # Create quotation_status enum
    quotation_status_enum = ENUM(
        'DRAFT', 'SUBMITTED', 'ACCEPTED', 'REJECTED', 'EXPIRED', 'WITHDRAWN',
        name='quotation_status',
        create_type=True
    )
    quotation_status_enum.create(op.get_bind(), checkfirst=True)

    # Create quotations table
    op.create_table(
        'quotations',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('request_id', UUID(as_uuid=True), nullable=False),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('price', sa.DECIMAL(10, 2), nullable=False),
        sa.Column('message', sa.Text, nullable=True),
        sa.Column('estimated_duration', sa.Integer, nullable=True),
        sa.Column('status', quotation_status_enum, nullable=False, server_default='DRAFT'),
        sa.Column('is_private', sa.Boolean, nullable=False, server_default='true'),
        sa.Column('accepted_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('rejected_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('expires_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('withdrawn_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['request_id'], ['service_requests.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )

    # Create indexes
    op.create_index('ix_quotations_request_provider', 'quotations', ['request_id', 'provider_id'], unique=True)
    op.create_index('ix_quotations_status', 'quotations', ['status'])
    op.create_index('ix_quotations_expires_at', 'quotations', ['expires_at'])
    op.create_index('ix_quotations_request_status', 'quotations', ['request_id', 'status'])

    # Create quotation_status_history table
    op.create_table(
        'quotation_status_history',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('quotation_id', UUID(as_uuid=True), nullable=False),
        sa.Column('status', quotation_status_enum, nullable=False),
        sa.Column('changed_by', UUID(as_uuid=True), nullable=True),
        sa.Column('notes', sa.Text, nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['quotation_id'], ['quotations.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )

    op.create_index('ix_quotation_status_history_quotation', 'quotation_status_history', ['quotation_id'])
    op.create_index('ix_quotation_status_history_created', 'quotation_status_history', ['created_at'])


def downgrade() -> None:
    """Drop quotations tables."""
    op.drop_table('quotation_status_history')
    op.drop_table('quotations')
    op.execute('DROP TYPE IF EXISTS quotation_status')
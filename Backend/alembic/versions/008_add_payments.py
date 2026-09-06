"""
Add payments tables.

Revision ID: 008
Revises: 007
Create Date: 2024-01-08 00:00:00.000000
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID, ENUM

# revision identifiers, used by Alembic.
revision: str = '008'
down_revision: Union[str, None] = '007'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Add payments tables."""

    # Create enums
    payment_status_enum = ENUM(
        'PENDING', 'AUTHORIZED', 'HELD', 'RELEASED', 'REFUNDED', 'FAILED', 'DISPUTED', 'CANCELLED',
        name='payment_status',
        create_type=True
    )
    payment_status_enum.create(op.get_bind(), checkfirst=True)

    payment_method_enum = ENUM(
        'CREDIT_CARD', 'DEBIT_CARD', 'BANK_TRANSFER', 'DIGITAL_WALLET', 'CASH', 'OTHER',
        name='payment_method',
        create_type=True
    )
    payment_method_enum.create(op.get_bind(), checkfirst=True)

    payment_gateway_enum = ENUM(
        'STRIPE', 'PAYHERE', 'IPAY', 'OTHER',
        name='payment_gateway',
        create_type=True
    )
    payment_gateway_enum.create(op.get_bind(), checkfirst=True)

    escrow_status_enum = ENUM(
        'PENDING', 'AUTHORIZED', 'HELD', 'RELEASED', 'REFUNDED', 'PARTIALLY_REFUNDED',
        name='escrow_status',
        create_type=True
    )
    escrow_status_enum.create(op.get_bind(), checkfirst=True)

    transaction_type_enum = ENUM(
        'AUTHORIZATION', 'CAPTURE', 'RELEASE', 'REFUND', 'PARTIAL_REFUND', 'VOID', 'FAILURE',
        name='transaction_type',
        create_type=True
    )
    transaction_type_enum.create(op.get_bind(), checkfirst=True)

    transaction_status_enum = ENUM(
        'PENDING', 'SUCCESS', 'FAILED', 'PENDING_REVIEW',
        name='transaction_status',
        create_type=True
    )
    transaction_status_enum.create(op.get_bind(), checkfirst=True)

    # Create payments table
    op.create_table(
        'payments',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('booking_id', UUID(as_uuid=True), nullable=False),
        sa.Column('customer_id', UUID(as_uuid=True), nullable=False),
        sa.Column('provider_id', UUID(as_uuid=True), nullable=False),
        sa.Column('amount', sa.DECIMAL(10, 2), nullable=False),
        sa.Column('status', payment_status_enum, nullable=False, server_default='PENDING'),
        sa.Column('payment_method', payment_method_enum, nullable=False, server_default='OTHER'),
        sa.Column('payment_gateway', payment_gateway_enum, nullable=False, server_default='OTHER'),
        sa.Column('gateway_transaction_id', sa.String(255), nullable=True),
        sa.Column('gateway_customer_id', sa.String(255), nullable=True),
        sa.Column('idempotency_key', sa.String(255), nullable=True),
        sa.Column('initiated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('authorized_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('held_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('released_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('refunded_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('failed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('failure_reason', sa.Text, nullable=True),
        sa.Column('refund_reason', sa.Text, nullable=True),
        sa.Column('metadata', sa.JSON, nullable=True, server_default='{}'),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['booking_id'], ['bookings.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['customer_id'], ['customers.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['provider_id'], ['service_providers.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('booking_id', name='uq_payments_booking_id'),
        sa.UniqueConstraint('idempotency_key', name='uq_payments_idempotency_key'),
    )

    # Create indexes
    op.create_index('ix_payments_customer_status', 'payments', ['customer_id', 'status'])
    op.create_index('ix_payments_provider_status', 'payments', ['provider_id', 'status'])
    op.create_index('ix_payments_gateway_transaction', 'payments', ['gateway_transaction_id'])
    op.create_index('ix_payments_status', 'payments', ['status'])

    # Create escrow_transactions table
    op.create_table(
        'escrow_transactions',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('payment_id', UUID(as_uuid=True), nullable=False),
        sa.Column('booking_id', UUID(as_uuid=True), nullable=False),
        sa.Column('amount', sa.DECIMAL(10, 2), nullable=False),
        sa.Column('status', escrow_status_enum, nullable=False, server_default='PENDING'),
        sa.Column('gateway_escrow_id', sa.String(255), nullable=True),
        sa.Column('held_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('released_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('refunded_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('partial_refund_amount', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('release_reference', sa.String(255), nullable=True),
        sa.Column('refund_reference', sa.String(255), nullable=True),
        sa.Column('notes', sa.Text, nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['payment_id'], ['payments.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['booking_id'], ['bookings.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('payment_id', name='uq_escrow_transactions_payment_id'),
    )
    op.create_index('ix_escrow_transactions_booking', 'escrow_transactions', ['booking_id'])
    op.create_index('ix_escrow_transactions_status', 'escrow_transactions', ['status'])

    # Create payment_transactions table
    op.create_table(
        'payment_transactions',
        sa.Column('id', UUID(as_uuid=True), primary_key=True, default=sa.text('uuid_generate_v4()')),
        sa.Column('payment_id', UUID(as_uuid=True), nullable=False),
        sa.Column('transaction_type', transaction_type_enum, nullable=False),
        sa.Column('status', transaction_status_enum, nullable=False, server_default='PENDING'),
        sa.Column('amount', sa.DECIMAL(10, 2), nullable=True),
        sa.Column('gateway_transaction_id', sa.String(255), nullable=True),
        sa.Column('gateway_response', sa.JSON, nullable=True),
        sa.Column('error_message', sa.Text, nullable=True),
        sa.Column('metadata', sa.JSON, nullable=True, server_default='{}'),
        sa.Column('initiated_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.Column('completed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()')),
        sa.ForeignKeyConstraint(['payment_id'], ['payments.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_payment_transactions_payment', 'payment_transactions', ['payment_id'])
    op.create_index('ix_payment_transactions_gateway', 'payment_transactions', ['gateway_transaction_id'])
    op.create_index('ix_payment_transactions_type', 'payment_transactions', ['transaction_type'])
    op.create_index('ix_payment_transactions_status', 'payment_transactions', ['status'])


def downgrade() -> None:
    """Drop payments tables."""
    op.drop_table('payment_transactions')
    op.drop_table('escrow_transactions')
    op.drop_table('payments')
    op.execute('DROP TYPE IF EXISTS transaction_status')
    op.execute('DROP TYPE IF EXISTS transaction_type')
    op.execute('DROP TYPE IF EXISTS escrow_status')
    op.execute('DROP TYPE IF EXISTS payment_gateway')
    op.execute('DROP TYPE IF EXISTS payment_method')
    op.execute('DROP TYPE IF EXISTS payment_status')
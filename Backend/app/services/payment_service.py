"""
Payment service for payment processing.
"""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID
from datetime import datetime

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.payment import Payment, PaymentStatus, PaymentMethod, PaymentGateway
from app.models.escrow_transaction import EscrowTransaction, EscrowStatus
from app.models.payment_transaction import PaymentTransaction, TransactionType, TransactionStatus
from app.repositories.payment_repository import PaymentRepository
from app.repositories.escrow_transaction_repository import EscrowTransactionRepository
from app.repositories.booking_repository import BookingRepository
from app.repositories.customer_repository import CustomerRepository
from app.repositories.provider_repository import ProviderRepository
from app.services.payment_gateway import PaymentGatewayFactory
from app.core.exceptions import (
    NotFoundError, ValidationError, ConflictError, BusinessError
)
from app.core.logging import app_logger


class PaymentService:
    """Service for payment processing."""

    def __init__(self, session: AsyncSession):
        self.session = session
        self.payment_repo = PaymentRepository(session)
        self.escrow_repo = EscrowTransactionRepository(session)
        self.booking_repo = BookingRepository(session)
        self.customer_repo = CustomerRepository(session)
        self.provider_repo = ProviderRepository(session)
        self.gateway = None

    def _get_gateway(self, gateway: PaymentGateway = PaymentGateway.STRIPE):
        """Get payment gateway instance."""
        return PaymentGatewayFactory.get_gateway(gateway.value)

    # ----- Payment Initiation -----

    async def initiate_payment(
        self,
        booking_id: UUID,
        payment_method: PaymentMethod = PaymentMethod.OTHER,
        idempotency_key: Optional[str] = None
    ) -> Dict[str, Any]:
        """
        Initiate a payment for a booking.
        """
        # Check idempotency
        if idempotency_key:
            existing = await self.payment_repo.get_by_idempotency_key(idempotency_key)
            if existing:
                return {
                    "payment_id": existing.id,
                    "booking_id": existing.booking_id,
                    "amount": float(existing.amount),
                    "status": existing.status,
                    "message": "Payment already initiated",
                    "existing": True
                }

        # Get booking
        booking = await self.booking_repo.get_with_details(booking_id)
        if not booking:
            raise NotFoundError("Booking", str(booking_id))

        if booking.status not in ["CONFIRMED", "SERVICE_IN_PROGRESS", "SERVICE_COMPLETED"]:
            raise ValidationError(f"Cannot initiate payment for booking in '{booking.status}' status")

        # Check if payment already exists
        existing_payment = await self.payment_repo.get_by_booking(booking_id)
        if existing_payment:
            if existing_payment.status in [PaymentStatus.PENDING, PaymentStatus.AUTHORIZED]:
                return {
                    "payment_id": existing_payment.id,
                    "booking_id": booking_id,
                    "amount": float(existing_payment.amount),
                    "status": existing_payment.status,
                    "message": "Payment already initiated",
                    "existing": True
                }
            elif existing_payment.status == PaymentStatus.HELD:
                return {
                    "payment_id": existing_payment.id,
                    "booking_id": booking_id,
                    "amount": float(existing_payment.amount),
                    "status": existing_payment.status,
                    "message": "Payment is already held in escrow",
                    "existing": True
                }

        # Create payment record
        payment_data = {
            "booking_id": booking_id,
            "customer_id": booking.customer_id,
            "provider_id": booking.provider_id,
            "amount": booking.agreed_price,
            "payment_method": payment_method,
            "payment_gateway": PaymentGateway.STRIPE,
            "idempotency_key": idempotency_key,
            "status": PaymentStatus.PENDING
        }

        payment = await self.payment_repo.create(payment_data)

        # Get gateway
        gateway = self._get_gateway(PaymentGateway.STRIPE)

        # Create payment intent
        try:
            payment_intent = await gateway.create_payment_intent(
                amount=float(payment.amount),
                currency="LKR",
                metadata={
                    "booking_id": str(booking_id),
                    "payment_id": str(payment.id),
                    "customer_id": str(booking.customer_id)
                }
            )

            # Update payment with gateway data
            if payment_intent.get("payment_intent_id"):
                payment.gateway_transaction_id = payment_intent["payment_intent_id"]

            # Create transaction record
            transaction = PaymentTransaction(
                payment_id=payment.id,
                transaction_type=TransactionType.AUTHORIZATION,
                status=TransactionStatus.PENDING,
                amount=payment.amount,
                gateway_transaction_id=payment_intent.get("payment_intent_id"),
                metadata={"payment_intent": payment_intent}
            )
            self.session.add(transaction)

            await self.session.flush()

            app_logger.info(f"Payment initiated: {payment.id} for booking {booking_id}")

            return {
                "payment_id": payment.id,
                "booking_id": booking_id,
                "amount": float(payment.amount),
                "status": payment.status,
                "gateway_url": payment_intent.get("url"),
                "client_secret": payment_intent.get("client_secret"),
                "requires_action": payment_intent.get("status") == "requires_confirmation",
                "message": "Payment initiated successfully"
            }

        except Exception as e:
            app_logger.error(f"Payment initiation failed: {str(e)}")
            await self.payment_repo.fail(payment.id, str(e))
            await self.session.flush()
            raise BusinessError(f"Payment initiation failed: {str(e)}")

    # ----- Payment Authorization -----

    async def authorize_payment(
        self,
        payment_id: UUID,
        gateway_transaction_id: str
    ) -> Payment:
        """
        Authorize a payment after gateway confirmation.
        """
        payment = await self.payment_repo.get(payment_id)
        if not payment:
            raise NotFoundError("Payment", str(payment_id))

        if payment.status != PaymentStatus.PENDING:
            raise ValidationError(f"Cannot authorize payment in '{payment.status}' status")

        # Update payment
        payment = await self.payment_repo.authorize(payment_id, gateway_transaction_id)

        # Update transaction
        await self.session.execute(
            update(PaymentTransaction)
            .where(
                and_(
                    PaymentTransaction.payment_id == payment_id,
                    PaymentTransaction.transaction_type == TransactionType.AUTHORIZATION
                )
            )
            .values(
                status=TransactionStatus.SUCCESS,
                completed_at=func.now()
            )
        )

        # Create escrow transaction
        escrow = await self.escrow_repo.create({
            "payment_id": payment_id,
            "booking_id": payment.booking_id,
            "amount": payment.amount,
            "status": EscrowStatus.AUTHORIZED,
            "gateway_escrow_id": gateway_transaction_id
        })

        await self.session.flush()

        app_logger.info(f"Payment authorized: {payment_id}")
        return payment

    # ----- Escrow Management -----

    async def hold_payment(self, payment_id: UUID) -> Dict[str, Any]:
        """
        Hold payment in escrow.
        This is called when service is confirmed.
        """
        payment = await self.payment_repo.get_with_details(payment_id)
        if not payment:
            raise NotFoundError("Payment", str(payment_id))

        if payment.status != PaymentStatus.AUTHORIZED:
            raise ValidationError(f"Cannot hold payment in '{payment.status}' status")

        # Get escrow
        escrow = await self.escrow_repo.get_by_payment(payment_id)
        if not escrow:
            raise ValidationError("Escrow transaction not found")

        # Hold in escrow
        escrow = await self.escrow_repo.hold(escrow.id)

        # Update payment status
        payment = await self.payment_repo.hold(payment_id)

        # Create transaction
        transaction = PaymentTransaction(
            payment_id=payment_id,
            transaction_type=TransactionType.CAPTURE,
            status=TransactionStatus.SUCCESS,
            amount=payment.amount,
            gateway_transaction_id=payment.gateway_transaction_id,
            completed_at=func.now()
        )
        self.session.add(transaction)

        await self.session.flush()

        app_logger.info(f"Payment held in escrow: {payment_id}")

        return {
            "payment_id": payment_id,
            "amount": float(payment.amount),
            "status": payment.status,
            "escrow_status": escrow.status,
            "message": "Payment held in escrow"
        }

    async def release_payment(
        self,
        payment_id: UUID,
        release_reference: Optional[str] = None,
        notes: Optional[str] = None
    ) -> Dict[str, Any]:
        """
        Release payment from escrow.
        This is called when customer confirms service completion.
        """
        payment = await self.payment_repo.get_with_details(payment_id)
        if not payment:
            raise NotFoundError("Payment", str(payment_id))

        if payment.status != PaymentStatus.HELD:
            raise ValidationError(f"Cannot release payment in '{payment.status}' status")

        # Get escrow
        escrow = await self.escrow_repo.get_by_payment(payment_id)
        if not escrow:
            raise ValidationError("Escrow transaction not found")

        if escrow.status != EscrowStatus.HELD:
            raise ValidationError(f"Cannot release escrow in '{escrow.status}' status")

        # Get gateway
        gateway = self._get_gateway(payment.payment_gateway)

        # Release funds
        try:
            result = await gateway.capture_payment(
                payment.gateway_transaction_id,
                float(payment.amount)
            )

            # Update escrow
            escrow = await self.escrow_repo.release(escrow.id, release_reference or result.get("transaction_id"))

            # Update payment
            payment = await self.payment_repo.release(payment_id)

            # Create transaction
            transaction = PaymentTransaction(
                payment_id=payment_id,
                transaction_type=TransactionType.RELEASE,
                status=TransactionStatus.SUCCESS,
                amount=payment.amount,
                gateway_transaction_id=result.get("transaction_id"),
                completed_at=func.now()
            )
            self.session.add(transaction)

            await self.session.flush()

            app_logger.info(f"Payment released: {payment_id}")

            return {
                "payment_id": payment_id,
                "amount": float(payment.amount),
                "status": payment.status,
                "escrow_status": escrow.status,
                "release_reference": escrow.release_reference,
                "message": "Payment released successfully"
            }

        except Exception as e:
            app_logger.error(f"Payment release failed: {str(e)}")
            raise BusinessError(f"Payment release failed: {str(e)}")

    async def refund_payment(
        self,
        payment_id: UUID,
        amount: Optional[float] = None,
        reason: str = "Refund requested",
        notes: Optional[str] = None
    ) -> Dict[str, Any]:
        """
        Refund a payment.
        """
        payment = await self.payment_repo.get_with_details(payment_id)
        if not payment:
            raise NotFoundError("Payment", str(payment_id))

        if not payment.can_refund:
            raise ValidationError(f"Cannot refund payment in '{payment.status}' status")

        # Validate refund amount
        refund_amount = amount or float(payment.amount)
        if refund_amount > float(payment.amount):
            raise ValidationError("Refund amount cannot exceed payment amount")

        # Get escrow
        escrow = await self.escrow_repo.get_by_payment(payment_id)
        if not escrow:
            raise ValidationError("Escrow transaction not found")

        # Get gateway
        gateway = self._get_gateway(payment.payment_gateway)

        try:
            result = await gateway.refund_payment(
                payment.gateway_transaction_id,
                refund_amount,
                reason
            )

            # Update escrow
            escrow = await self.escrow_repo.refund(
                escrow.id,
                refund_amount if refund_amount < float(payment.amount) else None,
                result.get("refund_id")
            )

            # Update payment
            if refund_amount >= float(payment.amount):
                payment = await self.payment_repo.refund(payment_id, reason)
            else:
                # Partial refund - keep payment status but track refund
                payment = await self.payment_repo.update(
                    payment_id,
                    {"refund_reason": reason, "refunded_at": func.now()}
                )

            # Create transaction
            transaction = PaymentTransaction(
                payment_id=payment_id,
                transaction_type=TransactionType.REFUND if refund_amount >= float(payment.amount) else TransactionType.PARTIAL_REFUND,
                status=TransactionStatus.SUCCESS,
                amount=refund_amount,
                gateway_transaction_id=result.get("refund_id"),
                completed_at=func.now()
            )
            self.session.add(transaction)

            await self.session.flush()

            app_logger.info(f"Payment refunded: {payment_id}, amount={refund_amount}")

            return {
                "payment_id": payment_id,
                "amount": float(payment.amount),
                "refunded_amount": refund_amount,
                "status": payment.status,
                "escrow_status": escrow.status,
                "refund_reference": escrow.refund_reference,
                "message": f"Payment {'fully' if refund_amount >= float(payment.amount) else 'partially'} refunded"
            }

        except Exception as e:
            app_logger.error(f"Payment refund failed: {str(e)}")
            raise BusinessError(f"Payment refund failed: {str(e)}")

    async def dispute_payment(
        self,
        payment_id: UUID,
        reason: str,
        description: str,
        evidence: Optional[List[str]] = None
    ) -> Payment:
        """
        Mark payment as disputed.
        """
        payment = await self.payment_repo.get(payment_id)
        if not payment:
            raise NotFoundError("Payment", str(payment_id))

        if not payment.can_dispute:
            raise ValidationError(f"Cannot dispute payment in '{payment.status}' status")

        payment = await self.payment_repo.dispute(payment_id)

        # Add dispute notes to metadata
        metadata = payment.metadata or {}
        disputes = metadata.get("disputes", [])
        disputes.append({
            "reason": reason,
            "description": description,
            "evidence": evidence or [],
            "created_at": datetime.utcnow().isoformat()
        })
        metadata["disputes"] = disputes

        payment = await self.payment_repo.update(
            payment_id,
            {"metadata": metadata}
        )

        await self.session.flush()

        app_logger.warning(f"Payment disputed: {payment_id}")

        return payment

    # ----- Payment Status -----

    async def get_payment_status(self, payment_id: UUID, user_id: UUID, user_role: str) -> Dict[str, Any]:
        """
        Get payment status with authorization.
        """
        payment = await self.payment_repo.get_with_details(payment_id)
        if not payment:
            raise NotFoundError("Payment", str(payment_id))

        # Check authorization
        if user_role == "CUSTOMER":
            if payment.customer_id != user_id:
                raise ValidationError("You don't have permission to view this payment")
        elif user_role in ["SERVICE_PROVIDER", "CAREGIVER"]:
            if payment.provider_id != user_id:
                raise ValidationError("You don't have permission to view this payment")
        elif user_role != "ADMIN":
            raise ValidationError("Invalid user role")

        # Get escrow
        escrow = await self.escrow_repo.get_by_payment(payment_id)

        return {
            "payment": payment,
            "escrow": escrow,
            "can_release": payment.can_release if escrow and escrow.can_release else False,
            "can_refund": payment.can_refund if escrow and escrow.can_refund else False,
            "can_dispute": payment.can_dispute
        }

    # ----- Payment Triggers -----

    async def handle_booking_confirmation(self, booking_id: UUID) -> Dict[str, Any]:
        """
        Handle booking confirmation - trigger payment release.
        """
        payment = await self.payment_repo.get_by_booking(booking_id)
        if not payment:
            return {"message": "No payment found for booking"}

        if payment.status == PaymentStatus.HELD:
            return await self.release_payment(payment.id)

        return {"message": f"Payment is not held (status: {payment.status})"}

    async def handle_booking_cancellation(self, booking_id: UUID, reason: str) -> Dict[str, Any]:
        """
        Handle booking cancellation - trigger refund if applicable.
        """
        payment = await self.payment_repo.get_by_booking(booking_id)
        if not payment:
            return {"message": "No payment found for booking"}

        if payment.status in [PaymentStatus.HELD, PaymentStatus.AUTHORIZED]:
            return await self.refund_payment(
                payment.id,
                reason=f"Booking cancelled: {reason}"
            )

        return {"message": f"Payment not refundable (status: {payment.status})"}

    # ----- Admin Operations -----

    async def admin_force_release(self, payment_id: UUID, admin_id: UUID, notes: str) -> Dict[str, Any]:
        """
        Admin forced release of payment.
        """
        payment = await self.payment_repo.get(payment_id)
        if not payment:
            raise NotFoundError("Payment", str(payment_id))

        if payment.status != PaymentStatus.HELD:
            raise ValidationError(f"Cannot release payment in '{payment.status}' status")

        # Update metadata
        metadata = payment.metadata or {}
        metadata["admin_release"] = {
            "admin_id": str(admin_id),
            "notes": notes,
            "released_at": datetime.utcnow().isoformat()
        }

        payment = await self.payment_repo.update(payment_id, {"metadata": metadata})

        # Release payment
        result = await self.release_payment(payment_id, "admin_override")

        app_logger.warning(f"Admin forced payment release: {payment_id} by {admin_id}")

        return result

    async def get_payment_statistics(self) -> Dict[str, Any]:
        """
        Get payment statistics for admin dashboard.
        """
        total_held = await self.escrow_repo.get_total_held_amount()

        return {
            "total_held": total_held,
            "pending_release": await self.payment_repo.count_by_status(PaymentStatus.HELD),
            "pending_refund": await self.payment_repo.count_by_status(PaymentStatus.AUTHORIZED),
            "total_completed": await self.payment_repo.count_by_status(PaymentStatus.RELEASED),
            "total_disputed": await self.payment_repo.count_by_status(PaymentStatus.DISPUTED),
        }
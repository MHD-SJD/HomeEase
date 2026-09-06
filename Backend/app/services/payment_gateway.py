"""
Payment gateway abstraction layer.
Provides a unified interface for multiple payment gateways.
"""

from typing import Optional, Dict, Any
from abc import ABC, abstractmethod
from uuid import UUID
from decimal import Decimal

from app.core.config import settings
from app.core.logging import app_logger


class PaymentGatewayInterface(ABC):
    """Abstract interface for payment gateways."""

    @abstractmethod
    async def authorize_payment(
        self,
        amount: float,
        currency: str = "LKR",
        customer_id: Optional[str] = None,
        metadata: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        """Authorize a payment."""
        pass

    @abstractmethod
    async def capture_payment(
        self,
        authorization_id: str,
        amount: Optional[float] = None
    ) -> Dict[str, Any]:
        """Capture an authorized payment."""
        pass

    @abstractmethod
    async def refund_payment(
        self,
        transaction_id: str,
        amount: Optional[float] = None,
        reason: Optional[str] = None
    ) -> Dict[str, Any]:
        """Refund a payment."""
        pass

    @abstractmethod
    async def void_payment(self, transaction_id: str) -> Dict[str, Any]:
        """Void a payment."""
        pass

    @abstractmethod
    async def get_payment_status(self, transaction_id: str) -> Dict[str, Any]:
        """Get payment status."""
        pass

    @abstractmethod
    async def create_customer(self, email: str, name: str) -> Dict[str, Any]:
        """Create a customer in the payment gateway."""
        pass

    @abstractmethod
    async def create_payment_intent(
        self,
        amount: float,
        currency: str = "LKR",
        customer_id: Optional[str] = None,
        metadata: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        """Create a payment intent."""
        pass


class StripeGateway(PaymentGatewayInterface):
    """Stripe payment gateway implementation."""

    def __init__(self):
        # In production, initialize Stripe client
        app_logger.info("Stripe gateway initialized (placeholder)")

    async def authorize_payment(
        self,
        amount: float,
        currency: str = "LKR",
        customer_id: Optional[str] = None,
        metadata: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        """Authorize a payment with Stripe."""
        # Placeholder implementation
        app_logger.info(f"Stripe authorize: amount={amount}, currency={currency}")
        return {
            "success": True,
            "transaction_id": f"stripe_auth_{UUID(int=1)}",
            "status": "authorized",
            "amount": amount,
            "currency": currency
        }

    async def capture_payment(
        self,
        authorization_id: str,
        amount: Optional[float] = None
    ) -> Dict[str, Any]:
        """Capture an authorized payment."""
        app_logger.info(f"Stripe capture: authorization_id={authorization_id}")
        return {
            "success": True,
            "transaction_id": authorization_id,
            "status": "captured",
            "amount": amount
        }

    async def refund_payment(
        self,
        transaction_id: str,
        amount: Optional[float] = None,
        reason: Optional[str] = None
    ) -> Dict[str, Any]:
        """Refund a payment."""
        app_logger.info(f"Stripe refund: transaction_id={transaction_id}, amount={amount}")
        return {
            "success": True,
            "refund_id": f"refund_{UUID(int=1)}",
            "status": "refunded",
            "amount": amount
        }

    async def void_payment(self, transaction_id: str) -> Dict[str, Any]:
        """Void a payment."""
        app_logger.info(f"Stripe void: transaction_id={transaction_id}")
        return {
            "success": True,
            "status": "voided"
        }

    async def get_payment_status(self, transaction_id: str) -> Dict[str, Any]:
        """Get payment status."""
        return {
            "success": True,
            "transaction_id": transaction_id,
            "status": "succeeded"
        }

    async def create_customer(self, email: str, name: str) -> Dict[str, Any]:
        """Create a Stripe customer."""
        app_logger.info(f"Stripe create customer: email={email}")
        return {
            "success": True,
            "customer_id": f"cus_{UUID(int=1)}"
        }

    async def create_payment_intent(
        self,
        amount: float,
        currency: str = "LKR",
        customer_id: Optional[str] = None,
        metadata: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        """Create a payment intent."""
        app_logger.info(f"Stripe create payment intent: amount={amount}")
        return {
            "success": True,
            "payment_intent_id": f"pi_{UUID(int=1)}",
            "client_secret": f"secret_{UUID(int=1)}",
            "status": "requires_confirmation"
        }


class PayHereGateway(PaymentGatewayInterface):
    """PayHere payment gateway implementation."""

    def __init__(self):
        app_logger.info("PayHere gateway initialized (placeholder)")

    async def authorize_payment(
        self,
        amount: float,
        currency: str = "LKR",
        customer_id: Optional[str] = None,
        metadata: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        app_logger.info(f"PayHere authorize: amount={amount}")
        return {
            "success": True,
            "transaction_id": f"payhere_auth_{UUID(int=1)}",
            "status": "authorized",
            "amount": amount
        }

    async def capture_payment(
        self,
        authorization_id: str,
        amount: Optional[float] = None
    ) -> Dict[str, Any]:
        return {
            "success": True,
            "transaction_id": authorization_id,
            "status": "captured"
        }

    async def refund_payment(
        self,
        transaction_id: str,
        amount: Optional[float] = None,
        reason: Optional[str] = None
    ) -> Dict[str, Any]:
        return {
            "success": True,
            "refund_id": f"refund_{UUID(int=1)}",
            "status": "refunded"
        }

    async def void_payment(self, transaction_id: str) -> Dict[str, Any]:
        return {"success": True, "status": "voided"}

    async def get_payment_status(self, transaction_id: str) -> Dict[str, Any]:
        return {"success": True, "transaction_id": transaction_id, "status": "succeeded"}

    async def create_customer(self, email: str, name: str) -> Dict[str, Any]:
        return {"success": True, "customer_id": f"ph_cus_{UUID(int=1)}"}

    async def create_payment_intent(
        self,
        amount: float,
        currency: str = "LKR",
        customer_id: Optional[str] = None,
        metadata: Optional[Dict[str, Any]] = None
    ) -> Dict[str, Any]:
        return {
            "success": True,
            "payment_intent_id": f"ph_pi_{UUID(int=1)}",
            "client_secret": f"ph_secret_{UUID(int=1)}",
            "status": "requires_confirmation"
        }


class PaymentGatewayFactory:
    """Factory for creating payment gateway instances."""

    GATEWAYS = {
        "STRIPE": StripeGateway,
        "PAYHERE": PayHereGateway,
        "IPAY": PayHereGateway,  # Use PayHere as placeholder
        "OTHER": PayHereGateway,
    }

    @classmethod
    def get_gateway(cls, gateway_name: str) -> PaymentGatewayInterface:
        """Get a payment gateway instance."""
        gateway_class = cls.GATEWAYS.get(gateway_name.upper(), PayHereGateway)
        return gateway_class()
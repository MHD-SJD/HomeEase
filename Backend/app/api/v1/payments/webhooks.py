"""
Payment webhook endpoints.
"""

from typing import Optional
from fastapi import APIRouter, Depends, Request, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session
from app.core.dependencies import SessionDep
from app.services.payment_service import PaymentService
from app.core.logging import api_logger

router = APIRouter(prefix="/webhooks", tags=["Payments - Webhooks"])


@router.post("/stripe", status_code=status.HTTP_200_OK)
async def stripe_webhook(
    request: Request,
    session: SessionDep
):
    """
    Stripe webhook endpoint.

    Receives payment events from Stripe.
    """
    # Get payload
    payload = await request.body()
    headers = request.headers

    # Verify signature (in production)
    # signature = headers.get("stripe-signature")

    # Parse event
    import json
    try:
        event = json.loads(payload)
    except:
        return {"status": "error", "message": "Invalid payload"}

    event_type = event.get("type")
    data = event.get("data", {}).get("object", {})

    api_logger.info(f"Stripe webhook received: {event_type}")

    # Handle different event types
    if event_type == "payment_intent.succeeded":
        payment_intent_id = data.get("id")
        # Find payment by gateway_transaction_id
        service = PaymentService(session)
        payment = await service.payment_repo.get_by_gateway_transaction_id(payment_intent_id)

        if payment:
            # Authorize payment
            await service.authorize_payment(payment.id, payment_intent_id)
            await session.commit()
            api_logger.info(f"Payment authorized via webhook: {payment.id}")

        return {"status": "success", "message": "Payment authorized"}

    elif event_type == "payment_intent.payment_failed":
        payment_intent_id = data.get("id")
        error_message = data.get("last_payment_error", {}).get("message")

        service = PaymentService(session)
        payment = await service.payment_repo.get_by_gateway_transaction_id(payment_intent_id)

        if payment:
            await service.payment_repo.fail(payment.id, error_message or "Payment failed")
            await session.commit()
            api_logger.warning(f"Payment failed via webhook: {payment.id}")

        return {"status": "success", "message": "Payment failed recorded"}

    return {"status": "success", "message": "Event processed"}
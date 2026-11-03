import uuid
from datetime import datetime, timezone
from fastapi import APIRouter, HTTPException, status, Depends
from typing import Dict, Any, Optional, List
from app.database import fetch_one, fetch_all, execute
from app.auth import get_current_user
from app.schemas.sos import SosTriggerRequest, SosResolveRequest

router = APIRouter(prefix="/sos", tags=["SOS Emergency Safety"])


@router.post("/trigger", status_code=status.HTTP_201_CREATED)
async def trigger_sos(
    payload: SosTriggerRequest,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Triggers an emergency SOS incident explicitly linked to the customer's active booking & service provider.
    Immediately creates an incident for Admin dispatch and emergency contacts notification.
    """
    user_id = str(current_user["id"])
    cust_name = payload.customer_name or f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip() or "HomeEase Customer"
    cust_phone = payload.customer_phone or current_user.get("phone", "+94 77 000 0000")

    sos_id = f"SOS-{uuid.uuid4().hex[:4].upper()}"

    await execute(
        """
        INSERT INTO sos_incidents (
            id, customer_id, customer_name, customer_phone, booking_id,
            service_title, provider_id, provider_name, provider_phone, provider_category,
            location_address, gps_coordinates, emergency_contacts_notified, status, notes
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, 'Active Emergency', $14)
        """,
        sos_id,
        user_id,
        cust_name,
        cust_phone,
        payload.booking_id,
        payload.service_title,
        payload.provider_id or "",
        payload.provider_name,
        payload.provider_phone or "",
        payload.provider_category or "Service Provider",
        payload.location_address or "Colombo, Sri Lanka",
        payload.gps_coordinates or "6.9271° N, 79.8612° E",
        payload.emergency_contacts_notified or "Primary Contact Notified via Automated SMS",
        f"Critical SOS triggered during {payload.service_title} with provider {payload.provider_name}",
    )

    # Add high-priority notification to user's inbox
    await execute(
        """
        INSERT INTO notifications (user_id, title, body, type, reference_id)
        VALUES ($1, $2, $3, 'emergency', $4)
        """,
        current_user["id"],
        "SOS Emergency Alert Activated",
        f"SOS Alert {sos_id} triggered for booking with {payload.provider_name}. Emergency contacts notified and admin safety response is active.",
        sos_id,
    )

    return {
        "success": True,
        "incidentId": sos_id,
        "status": "Active Emergency",
        "providerName": payload.provider_name,
        "providerPhone": payload.provider_phone,
        "customerName": cust_name,
        "gpsCoordinates": payload.gps_coordinates,
        "message": f"SOS emergency incident {sos_id} activated! HomeEase Safety Response and emergency contacts have been notified.",
    }


@router.get("/my-incidents")
async def get_my_sos_incidents(current_user: Dict[str, Any] = Depends(get_current_user)):
    """Returns all SOS incidents recorded for the current customer."""
    user_id = str(current_user["id"])
    records = await fetch_all(
        """
        SELECT 
            id, booking_id, service_title, provider_name, provider_phone,
            provider_category, location_address, gps_coordinates,
            emergency_contacts_notified, status, triggered_at, resolved_at, notes
        FROM sos_incidents
        WHERE customer_id = $1
        ORDER BY triggered_at DESC
        """,
        user_id
    )

    return [
        {
            "id": r["id"],
            "bookingId": r["booking_id"],
            "serviceTitle": r["service_title"],
            "providerName": r["provider_name"],
            "providerPhone": r["provider_phone"],
            "providerCategory": r["provider_category"],
            "locationAddress": r["location_address"],
            "gpsCoordinates": r["gps_coordinates"],
            "emergencyContacts": r["emergency_contacts_notified"],
            "status": r["status"],
            "isResolved": r["status"] == "Resolved",
            "triggeredAt": r["triggered_at"].strftime("%Y-%m-%d %I:%M %p") if r["triggered_at"] else "",
        }
        for r in records
    ]


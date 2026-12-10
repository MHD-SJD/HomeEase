from fastapi import APIRouter, Depends, HTTPException, status, Query
from typing import List, Optional
import uuid

from app.database import get_db_pool
from app.auth import get_current_user
from app.schemas.request import (
    ServiceRequestCreate,
    ServiceRequestResponse,
    QuotationCreate,
    QuotationResponse,
)

router = APIRouter(prefix="/requests", tags=["Service Requests & Quotations"])


async def cleanup_old_selected_requests(conn):
    """Delete accepted service_requests 7 days after customer selected a provider."""
    await conn.execute(
        """
        DELETE FROM service_requests
        WHERE LOWER(status) = 'accepted'
          AND COALESCE(selected_at, updated_at, created_at) <= CURRENT_TIMESTAMP - INTERVAL '7 days'
        """
    )


@router.post("", response_model=ServiceRequestResponse, status_code=status.HTTP_201_CREATED)
async def create_service_request(
    payload: ServiceRequestCreate,
    current_user: dict = Depends(get_current_user),
):
    """
    Customer creates a service request post ("Add a Post").
    Includes title, who need, location (address_line/city), date, time, description.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        cat_id = None
        category_name = (payload.who_need or "General").strip()
        is_custom = False

        if payload.who_need and payload.who_need.strip():
            existing_cat = await conn.fetchrow(
                "SELECT id, name FROM service_categories WHERE LOWER(name) = LOWER($1)",
                payload.who_need.strip(),
            )
            if existing_cat:
                cat_id = existing_cat["id"]
                category_name = existing_cat["name"]
            else:
                is_custom = True
        elif payload.category_id:
            try:
                cat_id = uuid.UUID(payload.category_id)
                cat_row = await conn.fetchrow("SELECT name FROM service_categories WHERE id = $1", cat_id)
                if cat_row:
                    category_name = cat_row["name"]
            except ValueError:
                cat_id = None

        contact_number = (payload.contact_number or current_user.get("phone") or "").strip() or None
        additional_contact_number = (payload.additional_contact_number or "").strip() or None
        contact_email = (payload.contact_email or current_user.get("email") or "").strip() or None

        row = await conn.fetchrow(
            """
            INSERT INTO service_requests (
                customer_id, category_id, category_name, title, description, who_need,
                preferred_date, preferred_start_time, address_line, city,
                contact_number, additional_contact_number, contact_email,
                status, is_custom_category
            ) VALUES (
                $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, 'open', $14
            )
            RETURNING id, customer_id, category_id, category_name, title, description, who_need,
                      preferred_date, preferred_start_time, address_line, city,
                      contact_number, additional_contact_number, contact_email,
                      status, is_custom_category, created_at
            """,
            current_user["id"],
            cat_id,
            category_name,
            payload.title,
            payload.description,
            payload.who_need or category_name,
            payload.preferred_date,
            payload.preferred_start_time,
            payload.address_line,
            payload.city,
            contact_number,
            additional_contact_number,
            contact_email,
            is_custom,
        )

        # If customer requested a custom "Other" service, log it for Admin to review and add
        if is_custom and payload.who_need and payload.who_need.strip():
            cust_name = f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip() or "Customer"
            await conn.execute(
                """
                INSERT INTO category_requests (
                    category_name, customer_id, customer_name, post_id, status
                ) VALUES ($1, $2, $3, $4, 'pending')
                """,
                payload.who_need.strip(),
                current_user["id"],
                cust_name,
                row["id"],
            )

        # Notify providers
        providers = await conn.fetch("SELECT id FROM users WHERE role = 'PROVIDER'")
        for p in providers:
            await conn.execute(
                """
                INSERT INTO notifications (user_id, title, body, type, reference_id)
                VALUES ($1, $2, $3, 'NEW_REQUEST', $4)
                """,
                p["id"],
                "New Service Request Available",
                f"New request posted: '{payload.title}' in {payload.city or 'your area'}.",
                str(row["id"]),
            )

        data = dict(row)
        data["id"] = str(data["id"])
        data["customer_id"] = str(data["customer_id"])
        data["category_id"] = str(data["category_id"]) if data["category_id"] else None
        data["preferred_date"] = str(data["preferred_date"]) if data["preferred_date"] else None
        return data


@router.get("/me", response_model=List[ServiceRequestResponse])
async def get_my_service_requests(
    current_user: dict = Depends(get_current_user),
    status_filter: Optional[str] = Query(None, alias="status"),
):
    """List service requests created by the currently logged-in customer."""
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        await cleanup_old_selected_requests(conn)
        query = """
            SELECT id, customer_id, category_id, title, description, who_need,
                   preferred_date, preferred_start_time, address_line, city,
                   contact_number, additional_contact_number, contact_email,
                   status, selected_provider_name, selected_at, created_at
            FROM service_requests
            WHERE customer_id = $1
              AND (
                LOWER(status) = 'accepted'
                OR preferred_date IS NULL
                OR preferred_date >= (NOW() AT TIME ZONE 'Asia/Colombo')::date
              )
        """
        params = [current_user["id"]]
        if status_filter:
            params.append(status_filter.lower())
            query += f" AND LOWER(status) = ${len(params)}"

        query += " ORDER BY created_at DESC"
        rows = await conn.fetch(query, *params)
        results = []
        for r in rows:
            d = dict(r)
            d["id"] = str(d["id"])
            d["customer_id"] = str(d["customer_id"])
            d["category_id"] = str(d["category_id"]) if d["category_id"] else None
            d["preferred_date"] = str(d["preferred_date"]) if d["preferred_date"] else None
            results.append(d)
        return results


@router.get("", response_model=List[ServiceRequestResponse])
async def list_open_service_requests(
    category_id: Optional[str] = None,
    city: Optional[str] = None,
    limit: int = 50,
    offset: int = 0,
):
    """
    List open service request posts.
    Allows service providers or public users to browse requests to submit quotations.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        await cleanup_old_selected_requests(conn)
        conditions = [
            "status = 'open'",
            "(preferred_date IS NULL OR preferred_date >= (NOW() AT TIME ZONE 'Asia/Colombo')::date)",
        ]
        params = []

        if category_id:
            try:
                c_uuid = uuid.UUID(category_id)
                params.append(c_uuid)
                conditions.append(f"category_id = ${len(params)}")
            except ValueError:
                pass

        if city:
            params.append(f"%{city}%")
            conditions.append(f"city ILIKE ${len(params)}")

        where_clause = " WHERE " + " AND ".join(conditions)

        params.append(limit)
        limit_param = len(params)
        params.append(offset)
        offset_param = len(params)

        query = f"""
            SELECT id, customer_id, category_id, title, description, who_need,
                   preferred_date, preferred_start_time, address_line, city,
                   contact_number, additional_contact_number, contact_email,
                   status, created_at
            FROM service_requests
            {where_clause}
            ORDER BY created_at DESC
            LIMIT ${limit_param} OFFSET ${offset_param}
        """

        rows = await conn.fetch(query, *params)
        results = []
        for r in rows:
            d = dict(r)
            d["id"] = str(d["id"])
            d["customer_id"] = str(d["customer_id"])
            d["category_id"] = str(d["category_id"]) if d["category_id"] else None
            d["preferred_date"] = str(d["preferred_date"]) if d["preferred_date"] else None
            results.append(d)
        return results


@router.get("/{request_id}", response_model=ServiceRequestResponse)
async def get_service_request_detail(
    request_id: uuid.UUID,
):
    """Get details of a specific service request post."""
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        row = await conn.fetchrow(
            """
            SELECT id, customer_id, category_id, title, description, who_need,
                   preferred_date, preferred_start_time, address_line, city,
                   contact_number, additional_contact_number, contact_email,
                   status, created_at
            FROM service_requests
            WHERE id = $1
            """,
            request_id,
        )
        if not row:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Service request not found.",
            )
        d = dict(row)
        d["id"] = str(d["id"])
        d["customer_id"] = str(d["customer_id"])
        d["category_id"] = str(d["category_id"]) if d["category_id"] else None
        d["preferred_date"] = str(d["preferred_date"]) if d["preferred_date"] else None
        return d


from app.schemas.request import (
    ServiceRequestCreate,
    ServiceRequestResponse,
    ServiceRequestUpdate,
    QuotationCreate,
    QuotationResponse,
)


@router.put("/{request_id}", response_model=ServiceRequestResponse)
async def update_service_request(
    request_id: uuid.UUID,
    payload: ServiceRequestUpdate,
    current_user: dict = Depends(get_current_user),
):
    """
    Customer updates their open service request post details.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        req = await conn.fetchrow("SELECT * FROM service_requests WHERE id = $1", request_id)
        if not req:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Service request not found.")
        if req["customer_id"] != current_user["id"]:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Unauthorized to edit this request.")

        row = await conn.fetchrow(
            """
            UPDATE service_requests
            SET title = COALESCE($2, title),
                description = COALESCE($3, description),
                who_need = COALESCE($4, who_need),
                preferred_date = COALESCE($5, preferred_date),
                preferred_start_time = COALESCE($6, preferred_start_time),
                address_line = COALESCE($7, address_line),
                city = COALESCE($8, city)
            WHERE id = $1
            RETURNING id, customer_id, category_id, title, description, who_need,
                      preferred_date, preferred_start_time, address_line, city,
                      status, created_at
            """,
            request_id,
            payload.title,
            payload.description,
            payload.who_need,
            payload.preferred_date,
            payload.preferred_start_time,
            payload.address_line,
            payload.city,
        )
        d = dict(row)
        d["id"] = str(d["id"])
        d["customer_id"] = str(d["customer_id"])
        d["category_id"] = str(d["category_id"]) if d["category_id"] else None
        d["preferred_date"] = str(d["preferred_date"]) if d["preferred_date"] else None
        return d


@router.delete("/{request_id}")
async def delete_service_request(
    request_id: uuid.UUID,
    current_user: dict = Depends(get_current_user),
):
    """
    Customer cancels or removes their service request post.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        req = await conn.fetchrow("SELECT customer_id FROM service_requests WHERE id = $1", request_id)
        if not req:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Service request not found.")
        if req["customer_id"] != current_user["id"]:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Unauthorized to delete this request.")

        await conn.execute("DELETE FROM service_requests WHERE id = $1", request_id)
        return {"message": "Service request deleted successfully.", "request_id": str(request_id)}


# ==========================================
# QUOTATIONS WORKFLOW
# ==========================================

@router.post("/{request_id}/quotations", response_model=QuotationResponse, status_code=status.HTTP_201_CREATED)
async def submit_quotation(
    request_id: uuid.UUID,
    payload: QuotationCreate,
    current_user: dict = Depends(get_current_user),
):
    """
    Service providers submit a quotation with their proposed price and notes for an open request.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        # Verify request exists, is open, and preferred_date has not passed
        req = await conn.fetchrow(
            """
            SELECT id, customer_id, title, status, preferred_date,
                   (preferred_date IS NOT NULL AND preferred_date < (NOW() AT TIME ZONE 'Asia/Colombo')::date) AS is_expired
            FROM service_requests WHERE id = $1
            """,
            request_id,
        )
        if not req:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Service request not found.",
            )
        if req["is_expired"]:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="This post has expired because the requested service date has passed.",
            )
        if req["status"].lower() != "open":
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Cannot submit quotation on request with status '{req['status']}'.",
            )

        # Get provider profile ID if exists
        prov_prof = await conn.fetchrow(
            "SELECT id, first_name, last_name FROM provider_profiles WHERE user_id = $1",
            current_user["id"],
        )
        provider_profile_id = prov_prof["id"] if prov_prof else None
        provider_name = (
            f"{prov_prof['first_name']} {prov_prof['last_name']}"
            if prov_prof
            else current_user.get("full_name", payload.provider_name or "Care Provider")
        )

        q_row = await conn.fetchrow(
            """
            INSERT INTO quotations (request_id, provider_id, provider_name, price, note, status)
            VALUES ($1, $2, $3, $4, $5, 'pending')
            RETURNING id, request_id, provider_id, provider_name, price, note, status, created_at
            """,
            request_id,
            provider_profile_id,
            provider_name,
            payload.price,
            payload.note,
        )

        # Notify customer
        await conn.execute(
            """
            INSERT INTO notifications (user_id, title, body, type, reference_id)
            VALUES ($1, $2, $3, 'NEW_QUOTATION', $4)
            """,
            req["customer_id"],
            "New Quotation Received",
            f"{provider_name} offered LKR {payload.price:,.2f} for '{req['title']}'.",
            str(q_row["id"]),
        )

        data = dict(q_row)
        data["id"] = str(data["id"])
        data["request_id"] = str(data["request_id"])
        data["provider_id"] = str(data["provider_id"]) if data["provider_id"] else None
        return data


@router.get("/{request_id}/quotations", response_model=List[QuotationResponse])
async def list_quotations_for_request(
    request_id: uuid.UUID,
):
    """
    List all quotations for a specific service request.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        rows = await conn.fetch(
            """
            SELECT id, request_id, provider_id, provider_name, provider_phone, provider_category, provider_avatar, price, note, status, created_at
            FROM quotations
            WHERE request_id = $1
            ORDER BY price ASC, created_at ASC
            """,
            request_id,
        )
        results = []
        for r in rows:
            d = dict(r)
            d["id"] = str(d["id"])
            d["request_id"] = str(d["request_id"])
            d["provider_id"] = str(d["provider_id"]) if d["provider_id"] else None
            results.append(d)
        return results


@router.post("/{request_id}/quotations/{quotation_id}/accept", status_code=status.HTTP_200_OK)
async def accept_quotation(
    request_id: uuid.UUID,
    quotation_id: uuid.UUID,
    current_user: dict = Depends(get_current_user),
):
    """
    Customer accepts a quotation from a service provider.
    Accepts the quotation, rejects others, marks request as accepted,
    and automatically creates a confirmed booking.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        async with conn.transaction():
            req = await conn.fetchrow(
                "SELECT * FROM service_requests WHERE id = $1 FOR UPDATE",
                request_id,
            )
            if not req:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail="Service request not found.",
                )
            if req["customer_id"] != current_user["id"]:
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="You are not authorized to accept quotations for this request.",
                )

            quote = await conn.fetchrow(
                "SELECT * FROM quotations WHERE id = $1 AND request_id = $2 FOR UPDATE",
                quotation_id,
                request_id,
            )
            if not quote:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail="Quotation not found.",
                )

            # Accept quotation & reject others
            await conn.execute(
                "UPDATE quotations SET status = 'accepted' WHERE id = $1",
                quotation_id,
            )
            await conn.execute(
                "UPDATE quotations SET status = 'rejected' WHERE request_id = $1 AND id != $2",
                request_id,
                quotation_id,
            )

            # Mark request as accepted and record selection timestamp & provider
            provider_name = quote["provider_name"] or "Care Provider"
            await conn.execute(
                """
                UPDATE service_requests
                SET status = 'accepted',
                    selected_at = CURRENT_TIMESTAMP,
                    selected_provider_name = $2,
                    updated_at = CURRENT_TIMESTAMP
                WHERE id = $1
                """,
                request_id,
                provider_name,
            )

            # Create confirmed booking in bookings table
            service_title = req["title"] or "Home Care Service"
            category_name = req["who_need"] or "General Care"
            scheduled_date = req["preferred_date"]
            scheduled_time = req["preferred_start_time"] or "09:00 AM - 11:00 AM"
            address_line = req["address_line"] or "Colombo, Sri Lanka"
            city = req["city"] or "Colombo"
            quote_price = float(quote["price"])
            notes = f"Accepted post quotation from {provider_name}. Agreed fee: LKR {quote_price:,.2f}. Request note: {req['description'] or ''}"
            cust_name = f"{current_user.get('first_name', '')} {current_user.get('last_name', '')}".strip() or "Customer"
            cust_phone = current_user.get("phone") or ""

            booking_row = await conn.fetchrow(
                """
                INSERT INTO bookings (
                    customer_id, provider_profile_id, request_id, quotation_id,
                    caregiver_name, service_title, category_name,
                    scheduled_date, scheduled_time, address_line, city, notes, status,
                    amount, escrow_status, customer_name, customer_phone
                ) VALUES (
                    $1, $2, $3, $4,
                    $5, $6, $7,
                    $8, $9, $10, $11, $12, 'Confirmed',
                    $13, 'held', $14, $15
                )
                RETURNING id
                """,
                req["customer_id"],
                quote["provider_id"],
                request_id,
                quotation_id,
                provider_name,
                service_title,
                category_name,
                scheduled_date,
                scheduled_time,
                address_line,
                city,
                notes,
                quote_price,
                cust_name,
                cust_phone,
            )

            # Deduct quotation service amount + 10% platform charge from selected provider's wallet
            fee = round(quote_price * 0.10, 2)
            total_deduct = round(quote_price + fee, 2)
            if quote["provider_id"] and quote_price > 0:
                await conn.execute(
                    """
                    UPDATE provider_profiles
                    SET wallet_balance = wallet_balance - $1,
                        updated_at = CURRENT_TIMESTAMP
                    WHERE id = $2
                    """,
                    total_deduct,
                    quote["provider_id"],
                )
                await conn.execute(
                    """
                    INSERT INTO wallet_transactions (
                        provider_id, type, amount, description, reference_id, status
                    )
                    VALUES ($1, 'SERVICE_FEE', $2, $3, $4, 'Completed')
                    """,
                    str(quote["provider_id"]),
                    quote_price,
                    f"Quotation amount (LKR {quote_price:,.2f}) deducted upon customer selection for '{req['title']}'",
                    str(quotation_id),
                )
                await conn.execute(
                    """
                    INSERT INTO wallet_transactions (
                        provider_id, type, amount, description, reference_id, status
                    )
                    VALUES ($1, 'PLATFORM_FEE', $2, $3, $4, 'Completed')
                    """,
                    str(quote["provider_id"]),
                    fee,
                    f"Platform service charge (10% = LKR {fee:,.2f}) deducted upon customer quotation acceptance",
                    str(quotation_id),
                )

            # Notify customer of confirmed booking
            await conn.execute(
                """
                INSERT INTO notifications (user_id, title, body, type, reference_id)
                VALUES ($1, $2, $3, 'booking', $4)
                """,
                req["customer_id"],
                f"Booking Confirmed - {provider_name}",
                f"Your quotation for '{req['title']}' has been accepted. Booking with {provider_name} is now Confirmed.",
                str(booking_row["id"]),
            )

            return {
                "message": f"Quotation of LKR {quote_price:,.2f} accepted successfully. LKR {quote_price:,.2f} + 10% platform fee (LKR {fee:,.2f}) = LKR {total_deduct:,.2f} deducted from provider wallet. Booking confirmed.",
                "request_id": str(request_id),
                "quotation_id": str(quotation_id),
                "booking_id": str(booking_row["id"]),
                "amount": float(quote_price),
                "platform_fee": float(fee),
                "total_deducted": float(total_deduct),
                "provider_name": provider_name,
            }


@router.post("/{request_id}/quotations/{quotation_id}/reject", status_code=status.HTTP_200_OK)
async def reject_quotation(
    request_id: uuid.UUID,
    quotation_id: uuid.UUID,
    current_user: dict = Depends(get_current_user),
):
    """
    Customer declines/rejects an individual quotation.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        req = await conn.fetchrow("SELECT customer_id FROM service_requests WHERE id = $1", request_id)
        if not req:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Service request not found.")
        if req["customer_id"] != current_user["id"]:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Unauthorized.")

        await conn.execute(
            "UPDATE quotations SET status = 'rejected' WHERE id = $1 AND request_id = $2",
            quotation_id,
            request_id,
        )
        return {"message": "Quotation rejected successfully.", "quotation_id": str(quotation_id)}

from fastapi import APIRouter
from typing import List, Dict, Any

from app.database import get_db_pool

router = APIRouter(prefix="/services", tags=["Services & Statistics"])


@router.get("/categories")
async def list_service_categories() -> List[Dict[str, Any]]:
    """
    Get all active service categories.
    Used for home page service icons, filters, quick booking, and request posting.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        rows = await conn.fetch(
            """
            SELECT id, name, description, icon_name, color, bg, created_at
            FROM service_categories
            ORDER BY created_at ASC, name ASC
            """
        )
        results = []
        for r in rows:
            d = dict(r)
            d["id"] = str(d["id"])
            results.append(d)
        return results


@router.get("/stats")
async def get_dashboard_counts() -> Dict[str, Any]:
    """
    Get home page statistics and counts:
    - total active providers
    - available services
    - total bookings
    - open service requests
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        providers_count = await conn.fetchval(
            "SELECT COUNT(*) FROM provider_profiles WHERE is_available = TRUE"
        )
        services_count = await conn.fetchval(
            "SELECT COUNT(*) FROM service_categories"
        )
        bookings_count = await conn.fetchval(
            "SELECT COUNT(*) FROM bookings WHERE LOWER(status) IN ('requested', 'confirmed', 'pending')"
        )
        open_requests_count = await conn.fetchval(
            "SELECT COUNT(*) FROM service_requests WHERE LOWER(status) = 'open'"
        )

        return {
            "active_providers": providers_count or 0,
            "services_count": services_count or 0,
            "active_bookings": bookings_count or 0,
            "open_requests": open_requests_count or 0,
        }


@router.get("/popular")
async def get_popular_services() -> List[Dict[str, Any]]:
    """
    Get top popular service categories for the customer home page carousel.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        rows = await conn.fetch(
            """
            SELECT c.id, c.name, c.description, c.icon_name,
                   COUNT(b.id) AS booking_count
            FROM service_categories c
            LEFT JOIN bookings b ON LOWER(b.category_name) = LOWER(c.name)
            GROUP BY c.id, c.name, c.description, c.icon_name
            ORDER BY booking_count DESC, c.name ASC
            LIMIT 6
            """
        )
        return [
            {
                "id": str(r["id"]),
                "name": r["name"],
                "description": r["description"],
                "icon_name": r["icon_name"],
                "booking_count": int(r["booking_count"] or 0),
            }
            for r in rows
        ]


@router.get("/categories/{category_id}")
async def get_category_detail(category_id: str) -> Dict[str, Any]:
    """
    Retrieves details of a specific service category.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        row = await conn.fetchrow(
            """
            SELECT id, name, description, icon_name, created_at
            FROM service_categories
            WHERE id = $1
            """,
            category_id,
        )
        if not row:
            from fastapi import HTTPException, status
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Category not found.")

        d = dict(row)
        d["id"] = str(d["id"])
        return d

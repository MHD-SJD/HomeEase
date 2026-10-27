from fastapi import APIRouter, Depends, HTTPException, status
from typing import List, Dict, Any
import uuid

from app.database import get_db_pool
from app.auth import get_current_user
from app.schemas.notification import NotificationResponse, UnreadCountResponse

router = APIRouter(prefix="/notifications", tags=["Notifications"])


@router.get("", response_model=List[NotificationResponse])
async def get_my_notifications(
    current_user: Dict[str, Any] = Depends(get_current_user),
    limit: int = 50,
):
    """
    Get all notifications for the currently logged-in customer.
    Displayed when viewing the inbox or notification list.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        rows = await conn.fetch(
            """
            SELECT id, user_id, title, body, type, reference_id, is_read, created_at
            FROM notifications
            WHERE user_id = $1
            ORDER BY created_at DESC
            LIMIT $2
            """,
            current_user["id"],
            limit,
        )
        results = []
        for r in rows:
            d = dict(r)
            d["id"] = str(d["id"])
            d["user_id"] = str(d["user_id"])
            results.append(d)
        return results


@router.get("/unread-count", response_model=UnreadCountResponse)
async def get_unread_count(
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """
    Returns the count of unread notifications for badge counters on the mobile app.
    """
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        count = await conn.fetchval(
            "SELECT COUNT(*) FROM notifications WHERE user_id = $1 AND is_read = FALSE",
            current_user["id"],
        )
        return UnreadCountResponse(unread_count=int(count or 0))


@router.post("/{notification_id}/read", response_model=NotificationResponse)
async def mark_notification_read(
    notification_id: uuid.UUID,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Mark a single notification as read."""
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        row = await conn.fetchrow(
            """
            UPDATE notifications
            SET is_read = TRUE
            WHERE id = $1 AND user_id = $2
            RETURNING id, user_id, title, body, type, reference_id, is_read, created_at
            """,
            notification_id,
            current_user["id"],
        )
        if not row:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Notification not found.",
            )
        d = dict(row)
        d["id"] = str(d["id"])
        d["user_id"] = str(d["user_id"])
        return d


@router.post("/read-all")
async def mark_all_notifications_read(
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Mark all notifications for the logged-in customer as read."""
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        await conn.execute(
            """
            UPDATE notifications
            SET is_read = TRUE
            WHERE user_id = $1 AND is_read = FALSE
            """,
            current_user["id"],
        )
        return {"message": "All notifications marked as read."}


@router.delete("/{notification_id}")
async def delete_notification(
    notification_id: uuid.UUID,
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Deletes a single notification from customer inbox."""
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        res = await conn.execute(
            "DELETE FROM notifications WHERE id = $1 AND user_id = $2",
            notification_id,
            current_user["id"],
        )
        if res == "DELETE 0":
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notification not found.")
        return {"message": "Notification deleted.", "notification_id": str(notification_id)}


@router.delete("")
async def clear_all_notifications(
    current_user: Dict[str, Any] = Depends(get_current_user),
):
    """Clears all notifications for the logged-in customer."""
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        await conn.execute(
            "DELETE FROM notifications WHERE user_id = $1",
            current_user["id"],
        )
        return {"message": "All notifications cleared."}

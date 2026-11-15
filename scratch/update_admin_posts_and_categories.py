import os

path = r'backend/app/routers/admin.py'
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()

has_crlf = '\r\n' in text
text = text.replace('\r\n', '\n')

old_list_posts = """@router.get("/posts")

async def list_posts():

    \"\"\"Returns all customer reverse bidding posts and provider quotations.\"\"\"

    records = await fetch_all(

        \"\"\"

        SELECT 

            sr.id, sr.title, sr.description, sr.category_name, sr.address_line, sr.city,

            sr.preferred_date, sr.preferred_start_time, sr.status, sr.created_at,

            u.first_name, u.last_name, u.phone,

            (SELECT COUNT(*) FROM quotations q WHERE q.request_id = sr.id) AS quotations_count

        FROM service_requests sr

        JOIN users u ON u.id = sr.customer_id

        ORDER BY sr.created_at DESC

        \"\"\"

    )

    return [

        {

            "id": str(r["id"]),

            "postId": f"POST-{str(r['id'])[:6].upper()}",

            "title": r["title"],

            "description": r["description"],

            "category": r["category_name"] or "General",

            "customerName": f"{r['first_name']} {r['last_name']}".strip(),

            "customerPhone": r["phone"],

            "city": r["city"] or "Colombo",

            "address": r["address_line"],

            "preferredDate": r["preferred_date"].strftime("%Y-%m-%d") if r["preferred_date"] else "Flexible",

            "status": r["status"],

            "quotationsCount": r["quotations_count"] or 0,

            "postedAt": r["created_at"].strftime("%Y-%m-%d %I:%M %p") if r["created_at"] else "",

        }

        for r in records

    ]"""

new_list_posts = """@router.get("/posts")
async def list_posts():
    \"\"\"Returns all customer reverse bidding posts, provider quotations, and custom category flags.\"\"\"
    records = await fetch_all(
        \"\"\"
        SELECT 
            sr.id, sr.title, sr.description, sr.category_name, sr.who_need, sr.is_custom_category,
            sr.address_line, sr.city, sr.preferred_date, sr.preferred_start_time, sr.status, sr.created_at,
            u.first_name, u.last_name, u.phone,
            (SELECT COUNT(*) FROM quotations q WHERE q.request_id = sr.id) AS quotations_count,
            (SELECT id FROM service_categories sc WHERE LOWER(sc.name) = LOWER(COALESCE(sr.who_need, sr.category_name))) AS matched_category_id
        FROM service_requests sr
        JOIN users u ON u.id = sr.customer_id
        ORDER BY sr.created_at DESC
        \"\"\"
    )
    return [
        {
            "id": str(r["id"]),
            "postId": f"POST-{str(r['id'])[:6].upper()}",
            "title": r["title"],
            "description": r["description"],
            "category": r["category_name"] or r["who_need"] or "General",
            "whoNeed": r["who_need"] or r["category_name"] or "General",
            "isCustomCategory": bool(r.get("is_custom_category")) or (r.get("matched_category_id") is None),
            "customerName": f"{r['first_name']} {r['last_name']}".strip(),
            "customerPhone": r["phone"],
            "city": r["city"] or "Colombo",
            "address": r["address_line"],
            "preferredDate": r["preferred_date"].strftime("%Y-%m-%d") if r["preferred_date"] else "Flexible",
            "status": r["status"],
            "quotationsCount": r["quotations_count"] or 0,
            "postedAt": r["created_at"].strftime("%Y-%m-%d %I:%M %p") if r["created_at"] else "",
        }
        for r in records
    ]

# ─────────────────────────────────────────────────────────────────────────────
#  Customer Custom Category Requests ("Other" option in Add Post)
# ─────────────────────────────────────────────────────────────────────────────

@router.get("/category-requests")
async def list_category_requests():
    \"\"\"
    Returns all custom service categories requested by customers through the 'Other' option.
    Admin can review them and click 'Add Category' to officially add them to the platform.
    \"\"\"
    records = await fetch_all(
        \"\"\"
        SELECT cr.id, cr.category_name, cr.customer_name, cr.post_id, cr.status, cr.created_at, cr.approved_at,
               sr.title AS post_title, sr.description AS post_description, sr.city
        FROM category_requests cr
        LEFT JOIN service_requests sr ON sr.id = cr.post_id
        ORDER BY cr.created_at DESC
        \"\"\"
    )
    return [
        {
            "id": str(r["id"]),
            "categoryName": r["category_name"],
            "customerName": r["customer_name"] or "Customer",
            "postId": f"POST-{str(r['post_id'])[:6].upper()}" if r["post_id"] else "",
            "rawPostId": str(r["post_id"]) if r["post_id"] else "",
            "postTitle": r["post_title"] or "",
            "postDescription": r["post_description"] or "",
            "city": r["city"] or "Colombo",
            "status": r["status"] or "pending",
            "requestedAt": r["created_at"].strftime("%Y-%m-%d %I:%M %p") if r["created_at"] else "",
            "approvedAt": r["approved_at"].strftime("%Y-%m-%d %I:%M %p") if r["approved_at"] else None,
        }
        for r in records
    ]


@router.post("/categories/add")
@router.post("/category-requests/{request_id}/approve")
async def add_service_category(request_id: Optional[str] = None, payload: Optional[Dict[str, Any]] = None):
    \"\"\"
    Admin officially approves/adds a customer-requested category to the platform.
    - Inserts into `service_categories`
    - Updates matching service_requests with the new category_id
    - Marks category_requests as 'approved'
    - Notifies the customer that their requested category has been officially added!
    \"\"\"
    p = payload or {}
    category_name = (p.get("name") or p.get("category_name") or p.get("categoryName") or "").strip()

    if not category_name and request_id:
        req = await fetch_one("SELECT category_name FROM category_requests WHERE id::text = $1", request_id)
        if req:
            category_name = req["category_name"]

    if not category_name:
        raise HTTPException(status_code=400, detail="Category name is required.")

    description = p.get("description") or f"Certified {category_name} home and emergency specialists."
    icon_name = p.get("icon_name") or p.get("icon") or "handyman"
    color = p.get("color") or "#2BAAAA"
    bg = p.get("bg") or "#E8F8F8"

    # 1. Insert into service_categories
    cat_record = await fetch_one(
        \"\"\"
        INSERT INTO service_categories (name, description, icon_name, color, bg)
        VALUES ($1, $2, $3, $4, $5)
        ON CONFLICT (name) DO UPDATE
            SET description = EXCLUDED.description,
                icon_name = EXCLUDED.icon_name,
                updated_at = CURRENT_TIMESTAMP
        RETURNING id, name, description, icon_name, color, bg, created_at
        \"\"\",
        category_name, description, icon_name, color, bg
    )
    new_cat_id = cat_record["id"]

    # 2. Update service_requests matching this category name
    await execute(
        \"\"\"
        UPDATE service_requests
        SET category_id = $1,
            category_name = $2,
            is_custom_category = FALSE,
            updated_at = CURRENT_TIMESTAMP
        WHERE LOWER(who_need) = LOWER($2) OR LOWER(category_name) = LOWER($2)
        \"\"\",
        new_cat_id, category_name
    )

    # 3. Update status in category_requests
    await execute(
        \"\"\"
        UPDATE category_requests
        SET status = 'approved', approved_at = CURRENT_TIMESTAMP
        WHERE LOWER(category_name) = LOWER($1)
        \"\"\",
        category_name
    )

    # 4. Notify customers
    cust_rows = await fetch_all(
        \"SELECT customer_id FROM service_requests WHERE category_id = $1\",
        new_cat_id
    )
    for cr in cust_rows:
        if cr.get(\"customer_id\"):
            await execute(
                \"\"\"
                INSERT INTO notifications (user_id, title, body, type)
                VALUES ($1, $2, $3, 'system')
                \"\"\",
                cr[\"customer_id\"],
                f\"Requested Service Approved: {category_name}\",
                f\"Great news! Your requested service '{category_name}' has been reviewed by the Administrator and officially added to HomeEase! Providers can now register and accept jobs under this trade.\"
            )

    return {
        \"success\": True,
        \"message\": f\"Category '{category_name}' successfully added to official platform catalog!\",
        \"category\": {
            \"id\": str(cat_record[\"id\"]),
            \"name\": cat_record[\"name\"],
            \"description\": cat_record[\"description\"],
            \"iconName\": cat_record[\"icon_name\"],
            \"color\": cat_record[\"color\"],
            \"bg\": cat_record[\"bg\"],
        }
    }"""

if old_list_posts in text:
    text = text.replace(old_list_posts, new_list_posts, 1)
    if has_crlf:
        text = text.replace('\n', '\r\n')
    with open(path, 'w', encoding='utf-8') as f:
        f.write(text)
    print("SUCCESS: Updated admin.py with category requests endpoints")
else:
    print("FAILED: old_list_posts not found")


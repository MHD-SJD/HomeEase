import requests
import json
import time

BASE_URL = "http://127.0.0.1:8000/api/v1"

def print_separator(title):
    print("\n" + "=" * 65)
    print(f"  {title}")
    print("=" * 65)

def run_tests():
    ts = int(time.time())
    custom_trade_name = f"Solar Technician {ts}"

    # 1. Customer registers / logs in
    print_separator("TEST 1: Customer Logs In & Posts with 'Other' (Custom Category)")
    login_res = requests.post(f"{BASE_URL}/auth/login", json={
        "email": "customer@homeease.lk",
        "password": "password123"
    })
    assert login_res.status_code == 200, f"Customer login failed: {login_res.text}"
    token = login_res.json().get("access_token")
    headers = {"Authorization": f"Bearer {token}"}
    print(">>> Customer logged in successfully!")

    # 2. Customer creates post selecting 'Other' -> specifies custom trade
    post_payload = {
        "title": f"Need urgent inverter repair for rooftop solar ({ts})",
        "description": "Inverter is showing error 04. Need an expert technician to test grid synchronization.",
        "who_need": custom_trade_name,
        "preferred_date": "2026-11-20",
        "preferred_start_time": "10:00 AM",
        "address_line": "No. 45, High Level Road, Nugegoda",
        "city": "Nugegoda"
    }
    post_res = requests.post(f"{BASE_URL}/requests", json=post_payload, headers=headers)
    assert post_res.status_code in (200, 201), f"Post creation failed: {post_res.text}"
    post_data = post_res.json()
    created_post_id = post_data["id"]
    assert post_data.get("is_custom_category") is True, "Post should be marked as is_custom_category=True!"
    assert post_data.get("who_need") == custom_trade_name
    print(f">>> SUCCESS: Customer created post with custom category '{custom_trade_name}'!")
    print(f"    Post ID: {created_post_id} | is_custom_category: {post_data.get('is_custom_category')}")

    # 3. Admin views Posts & Category Requests
    print_separator("TEST 2: Admin Views Post and Sees 'Action Needed / Custom Category'")
    admin_posts = requests.get(f"{BASE_URL}/admin/posts").json()
    matching_post = next((p for p in admin_posts if p.get("id") == created_post_id), None)
    assert matching_post is not None, "Post must appear in Admin posts list!"
    assert matching_post.get("isCustomCategory") is True, "Admin post record must flag isCustomCategory=True"
    assert matching_post.get("category") == custom_trade_name
    print(f">>> SUCCESS: Admin found post with isCustomCategory=True! Category: '{matching_post.get('category')}'")

    cat_requests = requests.get(f"{BASE_URL}/admin/category-requests").json()
    matching_req = next((r for r in cat_requests if r.get("categoryName") == custom_trade_name), None)
    assert matching_req is not None, "Category request must be recorded in category_requests table!"
    req_id = matching_req["id"]
    print(f">>> SUCCESS: Found in Admin Category Requests list! (Req ID: {req_id}, Status: {matching_req['status']})")

    # 4. Admin Approves and Adds Category to Platform
    print_separator("TEST 3: Admin Approves & Officially Adds Category to Platform")
    approve_res = requests.post(f"{BASE_URL}/admin/categories/add", json={
        "name": custom_trade_name,
        "description": "Certified rooftop solar, hybrid inverter, and photovoltaic panel specialists.",
        "icon": "solar_power",
        "color": "#F59E0B",
        "request_id": req_id
    })
    assert approve_res.status_code == 200, f"Add category failed: {approve_res.text}"
    appr_data = approve_res.json()
    assert appr_data.get("success") is True
    print(f">>> SUCCESS: {appr_data.get('message')}")

    # 5. Verify Post is now officially cataloged
    print_separator("TEST 4: Verify Post Updated & Category Appears Globally")
    updated_posts = requests.get(f"{BASE_URL}/admin/posts").json()
    verified_post = next((p for p in updated_posts if p.get("id") == created_post_id), None)
    assert verified_post is not None
    assert verified_post.get("isCustomCategory") is False, "Post should now be cataloged (isCustomCategory=False)!"
    print(">>> SUCCESS: Post is now officially linked to the new platform category!")

    # Verify category exists in global categories list for mobile apps
    categories = requests.get(f"{BASE_URL}/services/categories").json()
    found_in_categories = any(c.get("name") == custom_trade_name for c in categories)
    assert found_in_categories is True, "Newly added category must appear in global GET /services/categories!"
    print(f">>> SUCCESS: '{custom_trade_name}' is now active in global /services/categories for all apps!")

    # Verify customer received notification
    notifications = requests.get(f"{BASE_URL}/notifications", headers=headers).json()
    notif = next((n for n in notifications if custom_trade_name in n.get("title", "") or custom_trade_name in n.get("body", "")), None)
    assert notif is not None, "Customer should receive notification about approved category!"
    print(f">>> SUCCESS: Customer received notification: '{notif.get('title')}'")

    print("\n" + "=" * 65)
    print("  CUSTOMER 'OTHER' -> ADMIN APPROVE FLOW 100% VERIFIED!")
    print("=" * 65 + "\n")

if __name__ == "__main__":
    run_tests()


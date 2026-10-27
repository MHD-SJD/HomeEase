import asyncio
import httpx
import time

BASE_URL = "http://127.0.0.1:8000"

async def test_all():
    print(f"Connecting to {BASE_URL}...")
    async with httpx.AsyncClient(base_url=BASE_URL, timeout=10.0) as client:
        # 1. Health check
        res = await client.get("/health")
        print(f"1. Health check: {res.status_code} -> {res.json()}")
        assert res.status_code == 200

        # 2. Services Categories
        res = await client.get("/api/v1/services/categories")
        categories = res.json()
        print(f"2. Service Categories: {res.status_code} -> {len(categories)} categories found")
        assert res.status_code == 200
        assert len(categories) > 0
        first_cat_id = categories[0]["id"]

        # 3. Service Providers List
        res = await client.get("/api/v1/profiles/providers")
        providers = res.json()
        print(f"3. Providers List: {res.status_code} -> {len(providers)} providers found")
        assert res.status_code == 200
        assert len(providers) > 0
        provider_id = providers[0]["id"]
        provider_name = f"{providers[0]['first_name']} {providers[0]['last_name']}"

        # 4. User Registration (Customer)
        ts = int(time.time())
        reg_payload = {
            "email": f"customer_{ts}@example.com",
            "password": "Password123!",
            "full_name": "Nimal Perera",
            "phone": "0771234567",
            "street_no": "No 45",
            "city": "Colombo",
            "hometown": "Nugegoda",
            "full_address": "No 45, Highlevel Road, Nugegoda, Colombo",
        }
        res = await client.post("/api/v1/auth/register", json=reg_payload)
        print(f"4. User Registration: {res.status_code}")
        assert res.status_code == 201
        tokens = res.json()
        access_token = tokens["access_token"]
        auth_headers = {"Authorization": f"Bearer {access_token}"}

        # 5. Get Customer Profile
        res = await client.get("/api/v1/profiles/me", headers=auth_headers)
        print(f"5. Customer Profile: {res.status_code} -> City: {res.json()['city']}")
        assert res.status_code == 200

        # 6. Update Profile
        update_payload = {"city": "Mount Lavinia", "bio": "Looking for elderly care for parents."}
        res = await client.put("/api/v1/profiles/me", json=update_payload, headers=auth_headers)
        print(f"6. Update Profile: {res.status_code} -> City updated to: {res.json()['city']}")
        assert res.status_code == 200

        # 7. Create Direct Booking
        booking_payload = {
            "provider_profile_id": provider_id,
            "caregiver_name": provider_name,
            "service_title": "Elderly Care Assistant",
            "category_name": "Elderly Care",
            "scheduled_date": "2026-11-05",
            "scheduled_time": "08:00 AM - 10:00 AM",
            "address_line": "No 45, Highlevel Road, Nugegoda",
            "city": "Colombo",
            "notes": "Elderly companion care needed."
        }
        res = await client.post("/api/v1/bookings", json=booking_payload, headers=auth_headers)
        print(f"7. Create Booking: {res.status_code} -> Status: {res.json()['status']}")
        assert res.status_code == 201
        booking = res.json()
        booking_id = booking["id"]

        # 8. List Customer Bookings
        res = await client.get("/api/v1/bookings/me", headers=auth_headers)
        bookings = res.json()
        print(f"8. My Bookings: {res.status_code} -> {len(bookings)} bookings found")
        assert res.status_code == 200

        # 9. Create Service Request Post ("Add a Post")
        post_payload = {
            "title": "Need weekend nursing assistance",
            "category_id": str(first_cat_id),
            "who_need": "Grandmother, 76 years old",
            "description": "Looking for certified nurse for post-op care.",
            "preferred_date": "2026-11-10",
            "preferred_start_time": "08:00 AM - 12:00 PM",
            "address_line": "No 12 Flower Road, Colombo 07",
            "city": "Colombo"
        }
        res = await client.post("/api/v1/requests", json=post_payload, headers=auth_headers)
        print(f"9. Create Service Request Post: {res.status_code} -> {res.json()['title']}")
        assert res.status_code == 201
        request_post = res.json()
        request_id = request_post["id"]

        # 10. List Customer Requests
        res = await client.get("/api/v1/requests/me", headers=auth_headers)
        requests = res.json()
        print(f"10. My Requests: {res.status_code} -> {len(requests)} requests found")
        assert res.status_code == 200

        # 11. Notifications & Unread Count
        res = await client.get("/api/v1/notifications", headers=auth_headers)
        notifications = res.json()
        print(f"11. Notifications: {res.status_code} -> {len(notifications)} notifications found")
        assert res.status_code == 200

        res = await client.get("/api/v1/notifications/unread-count", headers=auth_headers)
        print(f"12. Unread Count: {res.status_code} -> {res.json()}")
        assert res.status_code == 200
        assert "unread_count" in res.json()

        # 13. Dashboard Stats & Popular Services
        res = await client.get("/api/v1/services/stats")
        print(f"13. Dashboard Stats: {res.status_code} -> {res.json()}")
        assert res.status_code == 200

        res = await client.get("/api/v1/services/popular")
        print(f"14. Popular Services: {res.status_code} -> {len(res.json())} items")
        assert res.status_code == 200

        # 15. Booking Update / Reschedule
        resched_payload = {
            "scheduled_time": "10:00 AM - 12:00 PM",
            "notes": "Rescheduled by customer to 10:00 AM"
        }
        res = await client.put(f"/api/v1/bookings/{booking_id}", json=resched_payload, headers=auth_headers)
        print(f"15. Reschedule Booking: {res.status_code} -> Time: {res.json().get('scheduled_start_time')}")
        assert res.status_code == 200

        # 16. Customer Provider Review & Rating
        rev_payload = {
            "rating": 5.0,
            "comment": "Outstanding, compassionate care. Highly recommended!"
        }
        res = await client.post(f"/api/v1/profiles/providers/{provider_id}/reviews", json=rev_payload, headers=auth_headers)
        print(f"16. Submit Review: {res.status_code} -> Rating: {res.json().get('rating')}")
        assert res.status_code == 201

        res = await client.get(f"/api/v1/profiles/providers/{provider_id}/reviews")
        print(f"17. List Reviews: {res.status_code} -> {len(res.json())} reviews found")
        assert res.status_code == 200

        # 18. Change Password
        pw_payload = {
            "old_password": "Password123!",
            "new_password": "NewSecurePassword456!"
        }
        res = await client.post("/api/v1/auth/change-password", json=pw_payload, headers=auth_headers)
        print(f"18. Change Password: {res.status_code} -> {res.json()['message']}")
        assert res.status_code == 200

        # 19. Logout
        res = await client.post("/api/v1/auth/logout", headers=auth_headers)
        print(f"19. Customer Logout: {res.status_code} -> {res.json()['message']}")
        assert res.status_code == 200

        print("\n" + "="*75)
        print("ALL 19 CUSTOMER MOBILE APPLICATION BACKEND TESTS PASSED SUCCESSFULLY!")
        print("="*75 + "\n")

if __name__ == "__main__":
    asyncio.run(test_all())

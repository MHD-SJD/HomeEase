import asyncio
import httpx
import uuid

BASE_URL = "http://127.0.0.1:8000/api"

async def main():
    async with httpx.AsyncClient(base_url=BASE_URL, timeout=30.0) as client:
        print("\n========================================================")
        print("  STEP 1: Check initial provider availability on 2026-11-05")
        print("========================================================")
        res = await client.get("/profiles/providers", params={"date": "2026-11-05", "category": "Plumber"})
        assert res.status_code == 200, f"Failed: {res.text}"
        providers = res.json()
        print(f"Found {len(providers)} plumber providers.")
        kasun = next((p for p in providers if "Kasun" in p["first_name"] or "Kasun" in p.get("headline", "")), providers[0])
        print(f"Provider: {kasun['first_name']} {kasun['last_name']} (ID: {kasun['profile_id']})")
        print(f"Status on 2026-11-05: is_busy={kasun['is_busy']}, availability_status={kasun['availability_status']}")
        
        # Clean up any leftover test bookings for this date to ensure clean test
        from app.database import connect_db, execute
        await connect_db()
        await execute(
            "DELETE FROM bookings WHERE caregiver_name LIKE '%Kasun%' AND scheduled_date = '2026-11-05'::date"
        )
        
        # Re-check to confirm Free
        res = await client.get("/profiles/providers", params={"date": "2026-11-05", "category": "Plumber"})
        kasun = next((p for p in res.json() if p["profile_id"] == kasun["profile_id"]))
        assert kasun["is_busy"] is False, "Kasun should initially be Free"
        assert kasun["availability_status"] == "Free", "Kasun should be Free"
        print(">>> CONFIRMED: Kasun is initially Free on 2026-11-05.")

        print("\n========================================================")
        print("  STEP 2: Customer logs in & books Kasun on 2026-11-05")
        print("========================================================")
        # Login customer
        login_res = await client.post("/auth/login", json={"email": "customer@homeease.lk", "password": "Password123!"})
        if login_res.status_code != 200:
            login_res = await client.post("/auth/login", json={"email": "sajjad@gmail.com", "password": "Password123!"})
        assert login_res.status_code == 200, f"Customer login failed: {login_res.text}"
        cust_token = login_res.json()["access_token"]
        cust_headers = {"Authorization": f"Bearer {cust_token}"}

        book_payload = {
            "provider_profile_id": kasun["profile_id"],
            "caregiver_name": f"{kasun['first_name']} {kasun['last_name']}",
            "service_title": "Pipeline Emergency Repair",
            "category_name": "Plumber",
            "scheduled_date": "2026-11-05",
            "scheduled_time": "09:00 AM - 11:00 AM",
            "address_line": "No. 45, Galle Road",
            "city": "Colombo 03",
            "notes": "Urgent pipe leakage in kitchen",
        }
        book_res = await client.post("/bookings", json=book_payload, headers=cust_headers)
        assert book_res.status_code == 201, f"Booking creation failed: {book_res.text}"
        booking = book_res.json()
        booking_id = booking["id"]
        print(f">>> Booking created successfully! Booking ID: {booking_id}, Status: {booking['status']}")

        print("\n========================================================")
        print("  STEP 3: Verify Kasun dynamically becomes 'Busy' on 2026-11-05")
        print("========================================================")
        res2 = await client.get("/profiles/providers", params={"date": "2026-11-05", "category": "Plumber"})
        kasun2 = next((p for p in res2.json() if p["profile_id"] == kasun["profile_id"]))
        print(f"Provider status on 2026-11-05: is_busy={kasun2['is_busy']}, availability_status={kasun2['availability_status']}")
        print(f"Busy Reason: {kasun2['busy_reason']}")
        assert kasun2["is_busy"] is True, "Kasun should now be Busy on 2026-11-05"
        assert kasun2["availability_status"] == "Busy", "Status should be Busy"
        print(">>> CONFIRMED: Kasun is dynamically marked Busy on 2026-11-05!")

        print("\n========================================================")
        print("  STEP 4: Verify double-booking is rejected while Busy")
        print("========================================================")
        conflict_res = await client.post("/bookings", json=book_payload, headers=cust_headers)
        print(f"Double booking response status: {conflict_res.status_code}")
        print(f"Response: {conflict_res.json()}")
        assert conflict_res.status_code == 400, "Should reject double booking on busy date"
        print(">>> CONFIRMED: Double-booking correctly prevented while provider is Busy!")

        print("\n========================================================")
        print("  STEP 5: Provider checks orders & accepts the request")
        print("========================================================")
        orders_res = await client.get("/orders")
        assert orders_res.status_code == 200, f"Failed to get orders: {orders_res.text}"
        orders = orders_res.json()
        target_order = next((o for o in orders if o["id"] == booking_id), None)
        assert target_order is not None, f"Order {booking_id} should be visible in /orders"
        print(f"Found order: {target_order['orderNumber']} | {target_order['title']} | Status: {target_order['status']}")

        accept_res = await client.post(f"/orders/{booking_id}/accept")
        assert accept_res.status_code == 200, f"Failed to accept order: {accept_res.text}"
        print(f">>> Provider accepted booking: {accept_res.json()}")

        print("\n========================================================")
        print("  STEP 6: Provider finishes job (3 hours) & marks Complete")
        print("========================================================")
        complete_res = await client.post(f"/orders/{booking_id}/complete")
        assert complete_res.status_code == 200, f"Failed to complete job: {complete_res.text}"
        print(f">>> Provider completed job: {complete_res.json()}")

        print("\n========================================================")
        print("  STEP 7: Verify Kasun dynamically returns to 'Free' on 2026-11-05")
        print("========================================================")
        res3 = await client.get("/profiles/providers", params={"date": "2026-11-05", "category": "Plumber"})
        kasun3 = next((p for p in res3.json() if p["profile_id"] == kasun["profile_id"]))
        print(f"Provider status on 2026-11-05: is_busy={kasun3['is_busy']}, availability_status={kasun3['availability_status']}")
        assert kasun3["is_busy"] is False, "Kasun must now be Free after completion"
        assert kasun3["availability_status"] == "Free", "Kasun availability must be Free"
        print(">>> CONFIRMED: Kasun dynamically returned to Free after job completed!")

        print("\n========================================================")
        print("  STEP 8: Customer can now book Kasun again for 2026-11-05")
        print("========================================================")
        book_res_2 = await client.post("/bookings", json=book_payload, headers=cust_headers)
        assert book_res_2.status_code == 201, f"Re-booking failed: {book_res_2.text}"
        print(f">>> Customer successfully booked Kasun again: ID {book_res_2.json()['id']}")

        print("\n========================================================")
        print("  ALL TESTS PASSED WITH 100% SUCCESS!")
        print("========================================================\n")

if __name__ == "__main__":
    asyncio.run(main())

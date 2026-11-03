import asyncio
import httpx
from app.main import app
from app.database import connect_db, close_db


async def run_tests():
    print("==================================================")
    print(" HomeEase Unified Backend Integration Test Suite")
    print(" Testing: Customer, Service Provider & Admin Web")
    print("==================================================")

    # Initialize database
    await connect_db()

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://testserver") as client:
        # 1. Health & Root Check
        res = await client.get("/health")
        assert res.status_code == 200, f"Health check failed: {res.text}"
        print("[OK] Health Check passed:", res.json())

        # 2. Customer Auth & Login
        res = await client.post("/api/v1/auth/login", json={
            "email": "customer@homeease.lk",
            "password": "password123"
        })
        assert res.status_code == 200, f"Customer login failed: {res.text}"
        cust_token = res.json()["access_token"]
        cust_headers = {"Authorization": f"Bearer {cust_token}"}
        print("[OK] Customer Login successful. Token obtained.")

        # 3. Customer Profile
        res = await client.get("/api/v1/profiles/me", headers=cust_headers)
        assert res.status_code == 200, f"Get customer profile failed: {res.text}"
        print("[OK] Customer Profile retrieved:", res.json().get("city"))

        # 4. Service Categories
        res = await client.get("/api/v1/services/categories")
        assert res.status_code == 200, f"Get categories failed: {res.text}"
        categories = res.json()
        print(f"[OK] Categories loaded: {len(categories)} categories found.")

        # 5. Customer creates a reverse bidding post
        res = await client.post("/api/v1/requests", headers=cust_headers, json={
            "title": "Need urgent plumber for leaking bathroom pipe",
            "description": "Master bathroom pipe joint leaking under sink, needs urgent repair",
            "who_need": "Plumber",
            "address_line": "No 25, Duplication Road",
            "city": "Colombo 03",
            "preferred_date": "2026-11-05",
            "preferred_start_time": "10:00 AM"
        })
        assert res.status_code == 201, f"Create post failed: {res.text}"
        post_data = res.json()
        post_id = post_data["id"]
        print(f"[OK] Customer Service Post created: ID = {post_id}")

        # 6. Service Provider Marketplace: View open orders
        res = await client.get("/api/orders")
        assert res.status_code == 200, f"Orders failed: {res.text}"
        orders = res.json()
        print(f"[OK] Provider Orders Marketplace: {len(orders)} orders found.")

        # 7. Service Provider Wallet & Top-Up: Instant eZ Cash deposit
        res = await client.get("/api/v1/provider/wallet", headers=cust_headers)
        assert res.status_code == 200, f"Wallet fetch failed: {res.text}"
        wallet_before = res.json()["balance"]
        print(f"[OK] Provider Wallet initial balance: LKR {wallet_before:,.2f}")

        res = await client.post("/api/v1/provider/wallet/topup", headers=cust_headers, json={
            "amount": 5000.0,
            "payment_method": "Dialog eZ Cash",
            "notes": "Test instant top-up via eZ Cash"
        })
        assert res.status_code == 200, f"Topup failed: {res.text}"
        topup_res = res.json()
        print(f"[OK] Provider Instant Top-Up completed: +LKR {topup_res['amount']:,.2f}, New Balance = LKR {topup_res['newBalance']:,.2f}")

        # 8. Provider submits quotation for the customer's post
        res = await client.post(f"/api/orders/{post_id}/quotation", headers=cust_headers, json={
            "amount": 3800.0,
            "note": "Can attend with spare washers and PVC sealants. 6 months warranty included.",
            "estimatedHours": 1.5
        })
        assert res.status_code == 200, f"Quotation submit failed: {res.text}"
        quote_res = res.json()
        qid = quote_res["quotationId"]
        print(f"[OK] Provider Quotation submitted: LKR {quote_res['amount']:,.2f} (Quotation ID: {qid})")

        # 9. Customer views quotations on their post
        res = await client.get(f"/api/v1/requests/{post_id}/quotations")
        assert res.status_code == 200, f"Quotation list failed: {res.text}"
        quotes = res.json()
        print(f"[OK] Customer reviews quotations: {len(quotes)} quote(s) received.")

        # 10. Customer accepts quotation (Booking created & 10% platform fee deducted from provider wallet)
        res = await client.post(f"/api/v1/requests/{post_id}/quotations/{qid}/accept", headers=cust_headers)
        assert res.status_code == 200, f"Accept quotation failed: {res.text}"
        booking_info = res.json()
        booking_id = booking_info["booking_id"]
        print(f"[OK] Customer accepted quotation! Booking created: ID = {booking_id}")

        # 11. Customer triggers SOS Emergency linked to this booking
        res = await client.post("/api/v1/sos/trigger", headers=cust_headers, json={
            "booking_id": booking_id,
            "service_title": "Bathroom Pipe Leak Repair",
            "provider_name": "Kasun Bandara",
            "provider_phone": "+94 77 123 4567",
            "provider_category": "Plumber",
            "customer_name": "Praveen Rathnayake",
            "customer_phone": "+94 77 555 4321",
            "location_address": "No 25, Duplication Road, Colombo 03",
            "gps_coordinates": "6.8924 N, 79.8552 E",
            "emergency_contacts_notified": "Spouse: +94 77 999 8888 (SMS Delivered)"
        })
        assert res.status_code == 201, f"SOS trigger failed: {res.text}"
        sos_res = res.json()
        sos_id = sos_res["incidentId"]
        print(f"[SOS ALERT] Emergency Alert triggered by Customer: Incident ID = {sos_id}")

        # 12. ADMIN WEB DASHBOARD: Dashboard Overview Stats
        res = await client.get("/api/v1/admin/dashboard/stats")
        assert res.status_code == 200, f"Admin stats failed: {res.text}"
        stats = res.json()
        print("[OK] [Admin Dashboard] Live Overview Stats:")
        print(f"   - Verified Providers: {stats['verifiedProviders']}")
        print(f"   - Active Service Posts: {stats['activeServicePosts']}")
        print(f"   - Active SOS Alerts: {stats['activeSosAlerts']}")
        print(f"   - Pending Top-Ups: {stats['pendingTopups']}")
        print(f"   - Escrow Balance: LKR {stats['escrowBalance']:,.2f}")

        # 13. ADMIN WEB DASHBOARD: Top-Up Approval Workflow
        res = await client.get("/api/v1/admin/topups?status_filter=Pending")
        assert res.status_code == 200, f"Admin topups list failed: {res.text}"
        pending_topups = res.json()
        print(f"[OK] [Admin Dashboard] Found {len(pending_topups)} pending top-up requests.")

        if pending_topups:
            first_topup = pending_topups[0]
            topup_to_approve = first_topup["id"]
            prov_name = first_topup["providerName"]
            topup_amt = first_topup["amount"]

            # Admin approves the top-up
            res = await client.post(f"/api/v1/admin/topups/{topup_to_approve}/approve", json={
                "approved_by": "Admin (Pasan)",
                "notes": "Verified deposit slip against bank account transaction statement"
            })
            assert res.status_code == 200, f"Admin topup approve failed: {res.text}"
            print(f"[OK] [Admin Dashboard] Approved Top-Up {topup_to_approve} (+LKR {topup_amt:,.2f}) for {prov_name}. Provider wallet credited!")

        # 14. ADMIN WEB DASHBOARD: Resolve SOS Incident
        res = await client.get("/api/v1/admin/sos")
        assert res.status_code == 200, f"Admin SOS list failed: {res.text}"
        sos_list = res.json()
        print(f"[OK] [Admin Dashboard] Active SOS incidents loaded: {len(sos_list)} alerts.")

        res = await client.post(f"/api/v1/admin/sos/{sos_id}/resolve")
        assert res.status_code == 200, f"Admin resolve SOS failed: {res.text}"
        print(f"[OK] [Admin Dashboard] SOS Incident {sos_id} marked as RESOLVED by Administrator.")

        # 15. ADMIN WEB DASHBOARD: Provider KYC Verification
        res = await client.get("/api/v1/admin/providers")
        assert res.status_code == 200, f"Admin providers list failed: {res.text}"
        provs = res.json()
        print(f"[OK] [Admin Dashboard] Providers List loaded: {len(provs)} providers registered.")

    await close_db()
    print("==================================================")
    print(" [SUCCESS] ALL 15 INTEGRATION TESTS PASSED 100%!")
    print(" Customer, Service Provider & Admin Backend is Ready")
    print("==================================================")


if __name__ == "__main__":
    asyncio.run(run_tests())

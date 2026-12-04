import asyncio
import httpx
import uuid
import time

BASE_URL = "http://127.0.0.1:8000/api"

async def main():
    async with httpx.AsyncClient(base_url=BASE_URL, timeout=30.0) as client:
        ts = int(time.time())

        print("\n========================================================")
        print("  TEST 1: Customer registers -> NO ADMIN APPROVAL NEEDED")
        print("========================================================")
        cust_email = f"auto_cust_{ts}@example.com"
        cust_payload = {
            "fullName": "Auto Customer",
            "firstName": "Auto",
            "lastName": "Customer",
            "email": cust_email,
            "password": "Password123!",
            "phone": "+94 77 999 1122",
            "role": "customer",
            "city": "Colombo",
        }
        reg_res = await client.post("/auth/register", json=cust_payload)
        assert reg_res.status_code in (200, 201), f"Customer registration failed: {reg_res.text}"
        reg_data = reg_res.json()
        print("Customer register response:", reg_data.get("requires_approval"), reg_data.get("token") is not None)
        assert reg_data.get("requires_approval") in (False, None), "Customer should NOT require admin approval!"
        assert "token" in reg_data or "access_token" in reg_data, "Customer should immediately receive auth tokens!"
        print(">>> SUCCESS: Customer registered and received token immediately without approval!")

        print("\n--- Testing Customer Login Immediately ---")
        login_res = await client.post("/auth/login", json={"email": cust_email, "password": "Password123!"})
        assert login_res.status_code == 200, f"Customer login failed: {login_res.text}"
        print(">>> SUCCESS: Customer logged in immediately!")

        print("\n========================================================")
        print("  TEST 2: Admin views, suspends, edits customer")
        print("========================================================")
        cust_list_res = await client.get("/admin/customers")
        assert cust_list_res.status_code == 200
        customers = cust_list_res.json()
        target_cust = next((c for c in customers if c["email"] == cust_email), None)
        assert target_cust is not None, "Newly registered customer must appear in Admin customer list"
        cust_id = target_cust["id"]
        print(f"Customer in Admin: {target_cust['name']} ({cust_id}) | Status: {target_cust['status']}")
        assert target_cust["status"] == "Active", "Customer should initially be Active"

        # Admin suspends customer
        tog_res = await client.post(f"/admin/customers/{cust_id}/toggle-status")
        assert tog_res.status_code == 200
        print("Admin suspended customer:", tog_res.json())

        # Suspended customer cannot log in
        susp_login = await client.post("/auth/login", json={"email": cust_email, "password": "Password123!"})
        print(f"Suspended login response status: {susp_login.status_code}")
        assert susp_login.status_code == 403, "Suspended customer must be forbidden from logging in"
        print(">>> SUCCESS: Suspended customer correctly blocked!")

        # Admin reactivates customer
        react_res = await client.post(f"/admin/customers/{cust_id}/toggle-status")
        assert react_res.status_code == 200
        print("Admin reactivated customer:", react_res.json())

        # Customer logs in again
        relogin = await client.post("/auth/login", json={"email": cust_email, "password": "Password123!"})
        assert relogin.status_code == 200, "Reactivated customer can log in again"
        print(">>> SUCCESS: Reactivated customer logged in successfully!")

        # Admin edits customer details
        edit_res = await client.put(f"/admin/customers/{cust_id}", json={
            "first_name": "UpdatedAuto",
            "last_name": "CustomerEdited",
            "phone": "+94 77 888 7766",
            "city": "Kandy",
            "address": "No. 100, Hill Street, Kandy"
        })
        assert edit_res.status_code == 200
        print("Admin updated customer:", edit_res.json())

        print("\n========================================================")
        print("  TEST 3: Service Provider registers -> MUST BE APPROVED")
        print("========================================================")
        prov_email = f"auto_prov_{ts}@example.com"
        prov_payload = {
            "fullName": "Auto Plumber",
            "firstName": "Auto",
            "lastName": "Plumber",
            "email": prov_email,
            "password": "Password123!",
            "phone": "+94 71 555 4433",
            "role": "service_provider",
            "category": "Plumber",
            "city": "Colombo",
        }
        prov_reg = await client.post("/auth/register", json=prov_payload)
        assert prov_reg.status_code in (200, 201)
        prov_data = prov_reg.json()
        print("Provider register response:", prov_data.get("requires_approval"), prov_data.get("approval_status"))
        assert prov_data.get("requires_approval") is True, "Service provider MUST require admin approval!"
        assert prov_data.get("approval_status") == "pending", "Status must be pending"
        print(">>> SUCCESS: Provider registration correctly requires Admin approval!")

        print("\n--- Verify Provider CANNOT log in before admin approval ---")
        prov_login_fail = await client.post("/auth/login", json={"email": prov_email, "password": "Password123!"})
        print(f"Provider login before approval: {prov_login_fail.status_code} - {prov_login_fail.json()}")
        assert prov_login_fail.status_code == 403, "Provider MUST get 403 before approval"
        print(">>> SUCCESS: Provider successfully blocked until Admin approves!")

        print("\n========================================================")
        print("  TEST 4: Admin views provider & clicks Approve")
        print("========================================================")
        prov_list_res = await client.get("/admin/providers")
        assert prov_list_res.status_code == 200
        providers = prov_list_res.json()
        target_prov = next((p for p in providers if p.get("email") == prov_email or prov_email in str(p)), None)
        assert target_prov is not None, "Provider must appear in Admin provider list"
        prov_id = target_prov["id"]
        print(f"Provider in Admin: {target_prov['name']} ({prov_id}) | Status: {target_prov['verificationStatus']}")
        assert target_prov["verificationStatus"] == "Pending Verification", "Must be Pending Verification"

        # Admin clicks Approve & Verify
        app_prov_res = await client.post(f"/admin/providers/{prov_id}/verify", json={"status": "Verified"})
        assert app_prov_res.status_code == 200
        print("Admin approved provider:", app_prov_res.json())

        print("\n--- Verify Provider CAN NOW log in after admin approval ---")
        prov_login_ok = await client.post("/auth/login", json={"email": prov_email, "password": "Password123!"})
        assert prov_login_ok.status_code == 200, f"Provider should now be able to log in: {prov_login_ok.text}"
        print(">>> SUCCESS: Service provider successfully logged in after Admin approved!")

        print("\n========================================================")
        print("  ALL CUSTOMER & PROVIDER APPROVAL RULES 100% VERIFIED!")
        print("========================================================\n")

if __name__ == "__main__":
    asyncio.run(main())

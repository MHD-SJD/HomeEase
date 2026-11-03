import asyncio
import httpx

BASE_URL = "http://127.0.0.1:8000/api/admin"

async def main():
    async with httpx.AsyncClient(base_url=BASE_URL, timeout=30.0) as client:
        print("\n--- TEST 1: Fetch Customers ---")
        res = await client.get("/customers")
        assert res.status_code == 200, f"Failed: {res.text}"
        customers = res.json()
        print(f"Total customers: {len(customers)}")
        
        # Find or select a customer
        test_cust = customers[0]
        cust_id = test_cust["id"]
        print(f"Testing with customer: {test_cust['name']} ({cust_id})")

        print("\n--- TEST 2: Approve Customer ---")
        app_res = await client.post(f"/customers/{cust_id}/approve")
        assert app_res.status_code == 200, f"Approve failed: {app_res.text}"
        print(f"Approve customer response: {app_res.json()}")

        print("\n--- TEST 3: Reject Customer ---")
        rej_res = await client.post(f"/customers/{cust_id}/reject")
        assert rej_res.status_code == 200, f"Reject failed: {rej_res.text}"
        print(f"Reject customer response: {rej_res.json()}")

        print("\n--- TEST 4: Re-approve Customer (leave in active state) ---")
        app_res_2 = await client.post(f"/customers/{cust_id}/approve")
        assert app_res_2.status_code == 200
        print(f"Re-approve response: {app_res_2.json()}")

        print("\n--- TEST 5: Toggle Customer Status ---")
        tog_res = await client.post(f"/customers/{cust_id}/toggle-status")
        assert tog_res.status_code == 200, f"Toggle failed: {tog_res.text}"
        print(f"Toggle response: {tog_res.json()}")

        print("\n--- TEST 6: Fetch Providers ---")
        pres = await client.get("/providers")
        assert pres.status_code == 200, f"Failed: {pres.text}"
        providers = pres.json()
        print(f"Total providers: {len(providers)}")
        test_prov = next((p for p in providers if p.get("verificationStatus") == "Pending Verification"), providers[0])
        prov_id = test_prov["id"]
        print(f"Testing with provider: {test_prov['name']} ({prov_id}) - current verif: {test_prov.get('verificationStatus')}")

        print("\n--- TEST 7: Verify/Approve Provider ---")
        ver_res = await client.post(f"/providers/{prov_id}/verify", json={"status": "Verified"})
        assert ver_res.status_code == 200, f"Verify provider failed: {ver_res.text}"
        print(f"Verify provider response: {ver_res.json()}")

        print("\n--- TEST 8: Reject Provider ---")
        prej_res = await client.post(f"/providers/{prov_id}/reject")
        assert prej_res.status_code == 200, f"Reject provider failed: {prej_res.text}"
        print(f"Reject provider response: {prej_res.json()}")

        print("\n--- TEST 9: Reactivate Provider ---")
        react_res = await client.post(f"/providers/{prov_id}/reactivate")
        assert react_res.status_code == 200, f"Reactivate failed: {react_res.text}"
        print(f"Reactivate provider response: {react_res.json()}")

        print("\n=================================================")
        print("  ALL ADMIN APPROVE & REJECT BUTTON TESTS PASSED!")
        print("=================================================\n")

if __name__ == "__main__":
    asyncio.run(main())


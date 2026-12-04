import asyncio
import httpx
import json

BASE_URL = "http://127.0.0.1:8000"

async def test_oauth_suite():
    print("==================================================")
    print("Testing Real-World OAuth 2.0 & Social Auth Suite")
    print("==================================================")

    async with httpx.AsyncClient(base_url=BASE_URL, follow_redirects=False) as client:
        # 1. Test Authorize redirect
        print("\n--- 1. Testing /api/v1/auth/oauth/google/authorize ---")
        res = await client.get(
            "/api/v1/auth/oauth/google/authorize",
            params={
                "role": "customer",
                "redirect_uri": "http://127.0.0.1:55432/callback",
                "action": "login",
            }
        )
        print(f"Status Code: {res.status_code}")
        location = res.headers.get("location", "")
        print(f"Redirect Location: {location}")
        assert res.status_code in (302, 307), f"Expected redirect, got {res.status_code}"
        assert "/oauth/portal" in location or "accounts.google.com" in location

        # 2. Test OAuth Portal Page rendering
        print("\n--- 2. Testing /api/v1/auth/oauth/portal ---")
        portal_res = await client.get(
            "/api/v1/auth/oauth/portal",
            params={
                "provider": "google",
                "role": "customer",
                "redirect_uri": "http://127.0.0.1:55432/callback",
                "action": "login",
            }
        )
        print(f"Status: {portal_res.status_code}, Length: {len(portal_res.text)}")
        assert portal_res.status_code == 200
        assert "accounts.google.com/gsi/client" in portal_res.text
        assert "Sign in with Google" in portal_res.text
        print("✓ OAuth Portal Page successfully rendered with Google Identity Services!")

        # 3. Test Real Customer Social Login (e.g. real Google account)
        test_email = f"real.google.user.{int(asyncio.get_event_loop().time())}@gmail.com"
        print(f"\n--- 3. Testing Real Customer Registration via Google: {test_email} ---")
        login_res = await client.post(
            "/api/v1/auth/social-login",
            json={
                "provider": "google",
                "email": test_email,
                "fullName": "Real Google Tester",
                "socialId": "google_sub_1092837465",
                "avatarUrl": "https://lh3.googleusercontent.com/a/sample-photo",
                "role": "customer",
            }
        )
        print(f"Status: {login_res.status_code}")
        data = login_res.json()
        print(f"Response: access_token={data.get('access_token')[:15]}..., user={data.get('user', {}).get('email')}, approval_status={data.get('user', {}).get('approval_status')}")
        assert login_res.status_code == 200
        assert data.get("access_token") is not None
        assert data.get("user", {}).get("approval_status") == "approved"
        print("✓ Customer registered and logged in immediately without admin approval requirement!")

        # 4. Test Real Service Provider Social Login (Pending Approval Rule)
        prov_email = f"real.prov.google.{int(asyncio.get_event_loop().time())}@gmail.com"
        print(f"\n--- 4. Testing Real Service Provider Registration via Google: {prov_email} ---")
        prov_login_res = await client.post(
            "/api/v1/auth/social-login",
            json={
                "provider": "google",
                "email": prov_email,
                "fullName": "Mahesh Perera",
                "socialId": "google_sub_883746192",
                "avatarUrl": "https://lh3.googleusercontent.com/a/provider-sample",
                "role": "service_provider",
                "category": "Electrician",
                "city": "Colombo",
            }
        )
        print(f"Status: {prov_login_res.status_code}")
        prov_data = prov_login_res.json()
        print(f"Requires Approval: {prov_data.get('requires_approval')}, Status: {prov_data.get('approval_status')}")
        assert prov_data.get("requires_approval") is True
        assert prov_data.get("approval_status") == "pending"
        print("✓ Service Provider placed in pending approval state for Admin review!")

        # 5. Verify Admin sees the pending provider in Admin API
        print("\n--- 5. Verifying Admin sees new pending provider ---")
        # Login as admin to get admin token
        admin_login = await client.post(
            "/api/v1/auth/login",
            json={"email": "admin@homeease.lk", "password": "password123"}
        )
        admin_token = admin_login.json().get("access_token")
        
        pending_provs = await client.get(
            "/api/v1/admin/providers/pending",
            headers={"Authorization": f"Bearer {admin_token}"}
        )
        print(f"Pending providers count: {len(pending_provs.json())}")
        found = any(p.get("email") == prov_email for p in pending_provs.json())
        assert found, f"Provider {prov_email} should be visible to Admin as pending!"
        print(f"✓ Found {prov_email} in Admin Pending Providers list!")

        # 6. Admin approves the provider
        prov_id = [p for p in pending_provs.json() if p.get("email") == prov_email][0]["user_id"]
        approve_res = await client.post(
            f"/api/v1/admin/providers/{prov_id}/approve",
            headers={"Authorization": f"Bearer {admin_token}"}
        )
        assert approve_res.status_code == 200
        print(f"✓ Admin approved provider {prov_id} successfully!")

        # 7. Now provider logs in again via Google
        print(f"\n--- 6. Provider logs in again via Google after Admin approval ---")
        relogin_res = await client.post(
            "/api/v1/auth/social-login",
            json={
                "provider": "google",
                "email": prov_email,
                "fullName": "Mahesh Perera",
                "role": "service_provider",
            }
        )
        relogin_data = relogin_res.json()
        assert relogin_data.get("access_token") is not None
        print(f"✓ Approved Provider received access token: {relogin_data.get('access_token')[:15]}...")

    print("\n==================================================")
    print("ALL REAL-WORLD SOCIAL AUTH SUITE TESTS PASSED 100%!")
    print("==================================================")

if __name__ == "__main__":
    asyncio.run(test_oauth_suite())

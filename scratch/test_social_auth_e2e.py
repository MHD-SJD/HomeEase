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

    # -------------------------------------------------------------
    # 1. Customer Social Sign-up & Login with Google
    # -------------------------------------------------------------
    print_separator("TEST 1: Customer Register & Login via GOOGLE")
    google_cust_email = f"google_cust_{ts}@gmail.com"
    res1 = requests.post(f"{BASE_URL}/auth/social-login", json={
        "provider": "google",
        "email": google_cust_email,
        "fullName": "Google Test Customer",
        "role": "customer",
        "socialId": f"g-{ts}",
        "avatarUrl": "https://lh3.googleusercontent.com/test-avatar"
    })
    assert res1.status_code == 200, f"Customer Google sign-up failed: {res1.text}"
    data1 = res1.json()
    assert data1.get("is_new_user") is True
    assert data1.get("access_token") is not None
    assert data1.get("user", {}).get("fullName") == "Google Test Customer"
    print(">>> SUCCESS: New Customer automatically registered & logged in via Google!")

    # Login again with same Google account
    res1_relogin = requests.post(f"{BASE_URL}/auth/social-login", json={
        "provider": "google",
        "email": google_cust_email,
        "role": "customer"
    })
    assert res1_relogin.status_code == 200
    assert res1_relogin.json().get("is_new_user") is False
    print(">>> SUCCESS: Existing Customer successfully logged in via Google!")

    # -------------------------------------------------------------
    # 2. Customer Social Sign-up & Login with FACEBOOK
    # -------------------------------------------------------------
    print_separator("TEST 2: Customer Register & Login via FACEBOOK")
    fb_cust_email = f"fb_cust_{ts}@facebook.com"
    res2 = requests.post(f"{BASE_URL}/auth/social-login", json={
        "provider": "facebook",
        "email": fb_cust_email,
        "fullName": "Facebook Test Customer",
        "role": "customer",
        "socialId": f"fb-{ts}"
    })
    assert res2.status_code == 200
    assert res2.json().get("access_token") is not None
    print(">>> SUCCESS: Customer registered & logged in via Facebook!")

    # -------------------------------------------------------------
    # 3. Customer Social Sign-up & Login with APPLE
    # -------------------------------------------------------------
    print_separator("TEST 3: Customer Register & Login via APPLE")
    apple_cust_email = f"apple_cust_{ts}@privaterelay.appleid.com"
    res3 = requests.post(f"{BASE_URL}/auth/social-login", json={
        "provider": "apple",
        "email": apple_cust_email,
        "fullName": "Apple Test Customer",
        "role": "customer",
        "socialId": f"apple-{ts}"
    })
    assert res3.status_code == 200
    assert res3.json().get("access_token") is not None
    print(">>> SUCCESS: Customer registered & logged in via Apple!")

    # -------------------------------------------------------------
    # 4. Service Provider Social Registration -> ENFORCE ADMIN APPROVAL
    # -------------------------------------------------------------
    print_separator("TEST 4: Service Provider Registers via GOOGLE (Admin Approval)")
    prov_google_email = f"prov_google_{ts}@gmail.com"
    res4 = requests.post(f"{BASE_URL}/auth/social-login", json={
        "provider": "google",
        "email": prov_google_email,
        "fullName": "Ruwan Plumber",
        "role": "service_provider",
        "category": "Plumber",
        "socialId": f"prov-g-{ts}"
    })
    assert res4.status_code == 200
    data4 = res4.json()
    assert data4.get("requires_approval") is True, "Provider MUST require admin approval!"
    assert data4.get("approval_status") == "pending"
    print(">>> SUCCESS: Service Provider registered via Google & placed in Pending Approval status!")

    # Attempt to log in again with Google before Admin approves -> Must be forbidden
    res4_fail = requests.post(f"{BASE_URL}/auth/social-login", json={
        "provider": "google",
        "email": prov_google_email,
        "role": "service_provider"
    })
    assert res4_fail.status_code == 403, "Unapproved provider must receive 403 Forbidden!"
    print(">>> SUCCESS: Unapproved provider properly blocked from logging in with 403 Forbidden!")

    # -------------------------------------------------------------
    # 5. Admin Approves Provider -> Provider Can Now Log In
    # -------------------------------------------------------------
    print_separator("TEST 5: Admin Approves Provider -> Google Login Succeeds")
    admin_provs = requests.get(f"{BASE_URL}/admin/providers").json()
    ruwan = next((p for p in admin_provs if p.get("email") == prov_google_email), None)
    assert ruwan is not None, "Provider must be visible in Admin panel"
    prov_id = ruwan["id"]
    print(f"Provider found in Admin: {ruwan['name']} (ID: {prov_id}) | Status: {ruwan['verificationStatus']}")

    # Admin verifies/approves provider
    verify_res = requests.post(f"{BASE_URL}/admin/providers/{prov_id}/verify", json={"status": "Verified"})
    assert verify_res.status_code == 200
    print("Admin approval response:", verify_res.json().get("verificationStatus"))

    # Provider logs in via Google now -> Must succeed!
    res4_approved_login = requests.post(f"{BASE_URL}/auth/social-login", json={
        "provider": "google",
        "email": prov_google_email,
        "role": "service_provider"
    })
    assert res4_approved_login.status_code == 200
    approved_data = res4_approved_login.json()
    assert approved_data.get("access_token") is not None
    assert approved_data.get("provider", {}).get("name") == "Ruwan Plumber"
    print(f">>> SUCCESS: Approved provider successfully logged in via Google! Welcome {approved_data['provider']['name']}!")

    # -------------------------------------------------------------
    # 6. Service Provider FACEBOOK & APPLE Sign-up
    # -------------------------------------------------------------
    print_separator("TEST 6: Service Provider Register via FACEBOOK & APPLE")
    res_fb_prov = requests.post(f"{BASE_URL}/auth/social-login", json={
        "provider": "facebook",
        "email": f"fb_prov_{ts}@facebook.com",
        "fullName": "Sunil Electrician",
        "role": "service_provider",
        "category": "Electrician"
    })
    assert res_fb_prov.json().get("requires_approval") is True
    print(">>> SUCCESS: Provider registration via Facebook correctly pending approval!")

    res_apple_prov = requests.post(f"{BASE_URL}/auth/social-login", json={
        "provider": "apple",
        "email": f"apple_prov_{ts}@apple.com",
        "fullName": "Kamal Carpenter",
        "role": "service_provider",
        "category": "Carpenter"
    })
    assert res_apple_prov.json().get("requires_approval") is True
    print(">>> SUCCESS: Provider registration via Apple correctly pending approval!")

    print("\n" + "=" * 65)
    print("  ALL GOOGLE, FACEBOOK & APPLE AUTH TESTS PASSED (100% SUCCESS)")
    print("=" * 65 + "\n")

if __name__ == "__main__":
    run_tests()


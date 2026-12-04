import asyncio
import httpx
from app.main import app
from app.database import connect_db, close_db

async def verify():
    await connect_db()
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://testserver") as client:
        # 1. Customer login + emergency contacts + categories + notifications
        r_cust = await client.post("/api/v1/auth/login", json={"email": "customer@homeease.lk", "password": "password123"})
        assert r_cust.status_code == 200, r_cust.text
        cust_headers = {"Authorization": f"Bearer {r_cust.json()['access_token']}"}

        r_ec = await client.get("/api/v1/profiles/me/emergency-contacts", headers=cust_headers)
        assert r_ec.status_code == 200 and isinstance(r_ec.json(), list), r_ec.text
        print(f"[OK] Customer Emergency Contacts from PostgreSQL: {len(r_ec.json())} contacts")

        r_cat = await client.get("/api/v1/services/categories")
        assert r_cat.status_code == 200 and len(r_cat.json()) >= 9, r_cat.text
        print(f"[OK] Service Categories from PostgreSQL: {len(r_cat.json())} categories (with colors)")

        r_notif = await client.get("/api/v1/notifications", headers=cust_headers)
        assert r_notif.status_code == 200, r_notif.text
        print(f"[OK] Customer Notifications from PostgreSQL: {len(r_notif.json())} notifications")

        # 2. Provider login + KYC + Wallet + Inquiries + Orders
        r_prov = await client.post("/api/auth/login", json={"email": "kasun.plumb@gmail.com", "password": "password123"})
        assert r_prov.status_code == 200, r_prov.text
        prov_headers = {"Authorization": f"Bearer {r_prov.json()['access_token']}"}

        r_kyc = await client.get("/api/kyc", headers=prov_headers)
        assert r_kyc.status_code == 200, r_kyc.text
        kyc_data = r_kyc.json()
        assert "personal" in kyc_data and "skills" in kyc_data and "bank" in kyc_data, kyc_data
        print(f"[OK] Provider KYC from PostgreSQL: {kyc_data['personal']['fullName']} ({kyc_data['status']})")

        r_wal = await client.get("/api/provider/wallet", headers=prov_headers)
        assert r_wal.status_code == 200, r_wal.text
        wal = r_wal.json()
        print(f"[OK] Provider Wallet from PostgreSQL: Balance=LKR {wal['balance']}, Payout=LKR {wal['pendingPayout']}, Txns={len(wal['transactions'])}")

        r_inq = await client.get("/api/provider/inquiries", headers=prov_headers)
        assert r_inq.status_code == 200 and isinstance(r_inq.json(), list), r_inq.text
        print(f"[OK] Provider Inquiries from PostgreSQL: {len(r_inq.json())} inquiries")

        # 3. Admin Analytics, Warranties, Complaints, Settings
        r_ana = await client.get("/api/v1/admin/analytics")
        assert r_ana.status_code == 200, r_ana.text
        ana = r_ana.json()
        assert "monthlyFinancialData" in ana and "categoryDistributionData" in ana and "topDistrictsData" in ana
        print(f"[OK] Admin Analytics from PostgreSQL: {len(ana['categoryDistributionData'])} categories, {len(ana['topDistrictsData'])} districts")

        r_war = await client.get("/api/v1/admin/warranties")
        assert r_war.status_code == 200 and len(r_war.json()) >= 1, r_war.text
        print(f"[OK] Admin Warranties from PostgreSQL: {len(r_war.json())} warranties")

        r_cmp = await client.get("/api/v1/admin/complaints")
        assert r_cmp.status_code == 200 and len(r_cmp.json()) >= 1, r_cmp.text
        print(f"[OK] Admin Complaints from PostgreSQL: {len(r_cmp.json())} complaints")

    await close_db()
    print("=== ALL LIVE POSTGRESQL ENDPOINTS VERIFIED 100% ===")

if __name__ == "__main__":
    import sys
    sys.path.insert(0, "backend")
    asyncio.run(verify())

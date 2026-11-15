import httpx

ADMIN_BASE = "http://127.0.0.1:8000/api/v1/admin"

def main():
    endpoints = [
        "/dashboard/stats",
        "/topups",
        "/providers",
        "/customers",
        "/posts",
        "/bookings",
        "/sos",
    ]
    with httpx.Client(base_url=ADMIN_BASE, timeout=10) as client:
        for ep in endpoints:
            r = client.get(ep)
            print(f"GET {ep} -> Status: {r.status_code}, Items/Keys: {len(r.json()) if isinstance(r.json(), (list, dict)) else 'N/A'}")

if __name__ == "__main__":
    main()

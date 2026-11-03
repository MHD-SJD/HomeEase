import asyncio
import asyncpg

async def main():
    conn = await asyncpg.connect("postgresql://postgres:root@localhost:5432/homeease_db")
    rows = await conn.fetch("SELECT id, first_name, last_name, category, city, verification_status, is_available FROM provider_profiles")
    print(f"Total providers: {len(rows)}")
    for r in rows:
        print(f"  {r['first_name']} {r['last_name']} | {r['category']} | {r['city']} | verif={r['verification_status']} | avail={r['is_available']}")
    
    users = await conn.fetch("SELECT id, email, role, approval_status FROM users")
    print(f"\nTotal users: {len(users)}")
    for u in users:
        print(f"  {u['email']} | {u['role']} | {u['approval_status']}")

    await conn.close()

if __name__ == "__main__":
    asyncio.run(main())

import asyncio
import asyncpg

async def main():
    conn = await asyncpg.connect("postgresql://postgres:root@localhost:5432/homeease_db")
    # All customers should be approved & active
    updated = await conn.execute(
        "UPDATE users SET approval_status = 'approved', is_active = TRUE WHERE role = 'customer' AND approval_status = 'pending'"
    )
    print(f"Updated pending customers: {updated}")

    rows = await conn.fetch("SELECT id, email, role, approval_status, is_active FROM users")
    print(f"\nTotal users: {len(rows)}")
    for r in rows:
        print(f"  {r['email']} | {r['role']} | {r['approval_status']} | active={r['is_active']}")

    await conn.close()

if __name__ == "__main__":
    asyncio.run(main())


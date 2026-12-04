import asyncio
import asyncpg
from app.auth import hash_password

async def main():
    conn = await asyncpg.connect('postgresql://postgres:root@localhost:5432/homeease_db')
    h = hash_password('Password123!')
    await conn.execute("UPDATE users SET password_hash = $1 WHERE email = 'sajjad@gmail.com'", h)
    await conn.close()
    print("Updated password for sajjad@gmail.com to Password123!")

if __name__ == "__main__":
    asyncio.run(main())

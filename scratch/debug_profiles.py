import asyncio
import traceback

async def main():
    try:
        from app.database import connect_db
        await connect_db()
        from app.routers.profiles import list_providers
        res = await list_providers(search=None, category="Plumber", city=None, date="2026-11-05")
        print("Success! Got providers:", len(res))
    except Exception as e:
        print("Error in list_providers:")
        traceback.print_exc()

if __name__ == "__main__":
    asyncio.run(main())

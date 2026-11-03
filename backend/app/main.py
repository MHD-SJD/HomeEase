from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
import logging

from app.config import get_settings
from app.database import connect_db, close_db
from app.routers import (
    auth_router,
    profiles_router,
    bookings_router,
    requests_router,
    services_router,
    notifications_router,
    provider_router,
    orders_router,
    sos_router,
    admin_router,
)

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("homeease")
settings = get_settings()


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan manager to handle DB connect and shutdown."""
    logger.info("Starting up HomeEase Unified Backend...")
    try:
        await connect_db()
        logger.info("Database schema and seed data initialized successfully.")
    except Exception as e:
        logger.error(f"Error during startup database initialization: {e}")
        raise e

    yield

    logger.info("Shutting down HomeEase Backend...")
    await close_db()
    logger.info("Database pool closed.")


app = FastAPI(
    title="HomeEase Unified Backend Platform",
    version="1.0.0",
    description="Unified FastAPI + PostgreSQL REST API backend powering all three systems: Customer Mobile Application, Service Provider Mobile Application, and Admin Web Dashboard.",
    lifespan=lifespan,
)

# CORS Middleware for React Admin Web (localhost:5173 / localhost:3000), Flutter Web/Desktop, Android (10.0.2.2)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Register routers under both /api/v1 (Customer & Admin) and /api (Service Provider)
for prefix in ["/api/v1", "/api"]:
    app.include_router(auth_router, prefix=prefix)
    app.include_router(profiles_router, prefix=prefix)
    app.include_router(bookings_router, prefix=prefix)
    app.include_router(requests_router, prefix=prefix)
    app.include_router(services_router, prefix=prefix)
    app.include_router(notifications_router, prefix=prefix)
    app.include_router(provider_router, prefix=prefix)
    app.include_router(orders_router, prefix=prefix)
    app.include_router(sos_router, prefix=prefix)
    app.include_router(admin_router, prefix=prefix)


@app.get("/", tags=["Health"])
async def root():
    return {
        "app": "HomeEase Unified Backend Platform",
        "systems": [
            "Customer Mobile Application",
            "Service Provider Mobile Application",
            "Admin Web Dashboard",
        ],
        "status": "online",
        "version": "1.0.0",
        "docs_url": "/docs",
    }


@app.get("/health", tags=["Health"])
async def health_check():
    """Health check endpoint used by Flutter apps, Admin Dashboard, and load balancers."""
    return {
        "status": "healthy",
        "database": "connected",
        "service": "HomeEase Unified Backend",
    }

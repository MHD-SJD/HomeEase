from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
import logging

from app.config import get_settings
from app.database import connect_db, close_db, init_schema, seed_data
from app.routers import (
    auth_router,
    profiles_router,
    bookings_router,
    requests_router,
    services_router,
    notifications_router,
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
    logger.info("Starting up HomeEase Backend...")
    try:
        await connect_db()
        await init_schema()
        await seed_data()
        logger.info("Database schema and seed data initialized successfully.")
    except Exception as e:
        logger.error(f"Error during startup database initialization: {e}")
        raise e

    yield

    logger.info("Shutting down HomeEase Backend...")
    await close_db()
    logger.info("Database pool closed.")


app = FastAPI(
    title=settings.PROJECT_NAME,
    version="1.0.0",
    description="Dedicated FastAPI + PostgreSQL Backend exclusively built for the HomeEase Customer Mobile Application. Provides customer authentication (without age), customer profile management, caregiver discovery & catalog, bookings, service request posts, quotation reviews, and customer notifications.",
    lifespan=lifespan,
)

# CORS Middleware for Flutter Web, iOS, Android (10.0.2.2), and Desktop
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Register routers under /api/v1
API_V1_PREFIX = "/api/v1"
app.include_router(auth_router, prefix=API_V1_PREFIX)
app.include_router(profiles_router, prefix=API_V1_PREFIX)
app.include_router(bookings_router, prefix=API_V1_PREFIX)
app.include_router(requests_router, prefix=API_V1_PREFIX)
app.include_router(services_router, prefix=API_V1_PREFIX)
app.include_router(notifications_router, prefix=API_V1_PREFIX)


@app.get("/", tags=["Health"])
async def root():
    return {
        "app": settings.PROJECT_NAME,
        "status": "online",
        "version": "1.0.0",
        "docs_url": "/docs",
    }


@app.get("/health", tags=["Health"])
async def health_check():
    """Health check endpoint used by Flutter app and load balancers."""
    return {
        "status": "healthy",
        "database": "connected",
    }

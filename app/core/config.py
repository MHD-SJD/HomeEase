from typing import List, Union
from pydantic import AnyHttpUrl, validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    PROJECT_NAME: str = "HomeEase Backend API"
    VERSION: str = "1.0.0"
    API_V1_STR: str = "/api/v1"
    
    SECRET_KEY: str = "homeease-super-secret-key-change-in-production-environments"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24  # 24 hours

    # Database
    DATABASE_URL: str = "sqlite+aiosqlite:///./homeease.db"

    # Supabase Integrations
    SUPABASE_URL: str = "https://your-project.supabase.co"
    SUPABASE_ANON_KEY: str = "your-anon-key"
    SUPABASE_SERVICE_ROLE_KEY: str = "your-service-role-key"

    # External APIs
    GOOGLE_MAPS_API_KEY: str = "mock-google-maps-api-key"
    FCM_SERVER_KEY: str = "mock-fcm-server-key"
    PAYHERE_MERCHANT_ID: str = "mock-payhere-merchant-id"
    PAYHERE_SECRET: str = "mock-payhere-secret"

    # Platform Fees
    PLATFORM_FEE_PERCENTAGE: float = 10.0  # 10% platform commission on escrow release

    # CORS
    BACKEND_CORS_ORIGINS: List[str] = [
        "http://localhost",
        "http://localhost:3000",
        "http://localhost:8000",
        "*",
    ]

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore"
    )


settings = Settings()

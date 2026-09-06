"""
Configuration management for HomeEase backend.
Loads environment variables with validation.
"""

import os
from typing import List, Optional
from functools import lru_cache

from pydantic_settings import BaseSettings
from pydantic import Field, validator, EmailStr, HttpUrl, field_validator


class Settings(BaseSettings):
    """Application settings loaded from environment variables."""

    # Application
    APP_NAME: str = Field(default="HomeEase", alias="APP_NAME")
    APP_VERSION: str = Field(default="1.0.0", alias="APP_VERSION")
    APP_ENV: str = Field(default="development", alias="APP_ENV")
    DEBUG: bool = Field(default=True, alias="DEBUG")
    SECRET_KEY: str = Field(..., alias="SECRET_KEY")

    # Database
    DATABASE_URL: str = Field(..., alias="DATABASE_URL")
    DATABASE_POOL_SIZE: int = Field(default=20, alias="DATABASE_POOL_SIZE")
    DATABASE_MAX_OVERFLOW: int = Field(default=40, alias="DATABASE_MAX_OVERFLOW")
    DATABASE_POOL_TIMEOUT: int = Field(default=30, alias="DATABASE_POOL_TIMEOUT")

    # JWT
    JWT_SECRET_KEY: str = Field(..., alias="JWT_SECRET_KEY")
    JWT_ALGORITHM: str = Field(default="HS256", alias="JWT_ALGORITHM")
    ACCESS_TOKEN_EXPIRE_MINUTES: int = Field(default=60, alias="ACCESS_TOKEN_EXPIRE_MINUTES")
    REFRESH_TOKEN_EXPIRE_DAYS: int = Field(default=7, alias="REFRESH_TOKEN_EXPIRE_DAYS")

    # Supabase
    SUPABASE_URL: str = Field(..., alias="SUPABASE_URL")
    SUPABASE_ANON_KEY: str = Field(..., alias="SUPABASE_ANON_KEY")
    SUPABASE_SERVICE_ROLE_KEY: str = Field(..., alias="SUPABASE_SERVICE_ROLE_KEY")

    # Firebase
    FIREBASE_PROJECT_ID: Optional[str] = Field(default=None, alias="FIREBASE_PROJECT_ID")
    FIREBASE_PRIVATE_KEY: Optional[str] = Field(default=None, alias="FIREBASE_PRIVATE_KEY")
    FIREBASE_CLIENT_EMAIL: Optional[str] = Field(default=None, alias="FIREBASE_CLIENT_EMAIL")

    # Google Maps
    GOOGLE_MAPS_API_KEY: Optional[str] = Field(default=None, alias="GOOGLE_MAPS_API_KEY")

    # Payment
    PAYMENT_PROVIDER_URL: Optional[str] = Field(default=None, alias="PAYMENT_PROVIDER_URL")
    PAYMENT_PROVIDER_SECRET: Optional[str] = Field(default=None, alias="PAYMENT_PROVIDER_SECRET")

    # CORS
    CORS_ORIGINS: List[str] = Field(
        default=["http://localhost:3000", "http://localhost:8000"],
        alias="CORS_ORIGINS"
    )

    # Rate Limiting
    RATE_LIMIT_PER_MINUTE: int = Field(default=60, alias="RATE_LIMIT_PER_MINUTE")

    # Logging
    LOG_LEVEL: str = Field(default="INFO", alias="LOG_LEVEL")
    LOG_FORMAT: str = Field(default="json", alias="LOG_FORMAT")

    @field_validator("CORS_ORIGINS", mode="before")
    @classmethod
    def parse_cors_origins(cls, value):
        if isinstance(value, str):
            return [origin.strip() for origin in value.split(",")]
        return value

    @field_validator("APP_ENV", "LOG_LEVEL")
    @classmethod
    def validate_enum(cls, value, field):
        valid_values = {
            "APP_ENV": ["development", "staging", "production"],
            "LOG_LEVEL": ["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"]
        }
        if value.upper() not in valid_values.get(field.name, []):
            raise ValueError(f"Invalid {field.name}: {value}")
        return value.upper()

    @property
    def is_development(self) -> bool:
        return self.APP_ENV == "DEVELOPMENT"

    @property
    def is_production(self) -> bool:
        return self.APP_ENV == "PRODUCTION"

    @property
    def database_url_async(self) -> str:
        """Get async database URL."""
        return self.DATABASE_URL.replace("postgresql://", "postgresql+asyncpg://")

    @property
    def database_url_sync(self) -> str:
        """Get sync database URL for Alembic."""
        return self.DATABASE_URL

    class Config:
        env_file = ".env"
        case_sensitive = True
        extra = "allow"


@lru_cache()
def get_settings() -> Settings:
    """Get cached settings instance."""
    return Settings()


# Singleton instance
settings = get_settings()
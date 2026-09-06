"""
Configuration tests.
"""

import os
import pytest
from app.core.config import Settings, get_settings


def test_settings_loads_environment():
    """Test settings loads from environment."""
    os.environ["DATABASE_URL"] = "postgresql://test:test@localhost/test"
    os.environ["JWT_SECRET_KEY"] = "test-secret"
    os.environ["SECRET_KEY"] = "test-secret"
    os.environ["SUPABASE_URL"] = "https://test.supabase.co"
    os.environ["SUPABASE_ANON_KEY"] = "test-anon"
    os.environ["SUPABASE_SERVICE_ROLE_KEY"] = "test-service"

    settings = Settings()
    assert settings.DATABASE_URL == "postgresql://test:test@localhost/test"
    assert settings.JWT_SECRET_KEY == "test-secret"


def test_settings_properties():
    """Test settings properties."""
    os.environ["APP_ENV"] = "development"
    settings = get_settings()
    assert settings.is_development is True
    assert settings.is_production is False

    os.environ["APP_ENV"] = "production"
    settings = get_settings.cache_clear()
    settings = get_settings()
    assert settings.is_development is False
    assert settings.is_production is True


def test_cors_origins_parsing():
    """Test CORS origins parsing."""
    os.environ["CORS_ORIGINS"] = "http://a.com,http://b.com,http://c.com"
    settings = get_settings.cache_clear()
    settings = get_settings()
    assert "http://a.com" in settings.CORS_ORIGINS
    assert "http://b.com" in settings.CORS_ORIGINS
    assert "http://c.com" in settings.CORS_ORIGINS
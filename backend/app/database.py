import asyncpg
from typing import Optional, List, Dict, Any
from app.config import settings

# Global asyncpg connection pool
pool: Optional[asyncpg.Pool] = None


async def connect_db():
    """Initializes the asyncpg connection pool and executes schema migrations."""
    global pool
    if pool is None:
        pool = await asyncpg.create_pool(
            dsn=settings.DATABASE_URL,
            min_size=2,
            max_size=15,
            command_timeout=60,
        )
        await init_schema()
        await seed_data()


async def close_db():
    """Closes all connections in the pool."""
    global pool
    if pool is not None:
        await pool.close()
        pool = None


def get_pool() -> asyncpg.Pool:
    if pool is None:
        raise RuntimeError("Database connection pool is not initialized.")
    return pool


async def get_db_pool() -> asyncpg.Pool:
    global pool
    if pool is None:
        await connect_db()
    return pool


async def fetch_all(query: str, *args) -> List[Dict[str, Any]]:
    """Executes a query and returns all matching records as dictionaries."""
    p = get_pool()
    async with p.acquire() as conn:
        records = await conn.fetch(query, *args)
        return [dict(r) for r in records]


async def fetch_one(query: str, *args) -> Optional[Dict[str, Any]]:
    """Executes a query and returns a single record as a dictionary or None."""
    p = get_pool()
    async with p.acquire() as conn:
        record = await conn.fetchrow(query, *args)
        return dict(record) if record else None


async def fetch_val(query: str, *args) -> Any:
    """Executes a query and returns a single scalar value."""
    p = get_pool()
    async with p.acquire() as conn:
        return await conn.fetchval(query, *args)


async def execute(query: str, *args) -> str:
    """Executes an INSERT, UPDATE, or DELETE query."""
    p = get_pool()
    async with p.acquire() as conn:
        return await conn.execute(query, *args)


async def init_schema():
    """Creates all database tables and indexes if they do not exist."""
    ddl = """
    -- Extension for UUID generation
    CREATE EXTENSION IF NOT EXISTS "pgcrypto";

    -- 1. Users Table
    CREATE TABLE IF NOT EXISTS users (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        email VARCHAR(255) UNIQUE NOT NULL,
        password_hash VARCHAR(255) NOT NULL,
        first_name VARCHAR(100) NOT NULL,
        last_name VARCHAR(100) NOT NULL,
        phone VARCHAR(50),
        role VARCHAR(50) DEFAULT 'customer',
        is_active BOOLEAN DEFAULT TRUE,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 2. Customer Profiles Table
    CREATE TABLE IF NOT EXISTS user_profiles (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id UUID UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        street_no VARCHAR(100),
        city VARCHAR(100) DEFAULT 'Colombo',
        hometown VARCHAR(100),
        full_address TEXT,
        bio TEXT,
        avatar_url TEXT,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 3. Service Categories Table
    CREATE TABLE IF NOT EXISTS service_categories (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        name VARCHAR(100) UNIQUE NOT NULL,
        description TEXT,
        icon_name VARCHAR(50),
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 4. Service Provider Profiles Table
    CREATE TABLE IF NOT EXISTS provider_profiles (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id UUID REFERENCES users(id) ON DELETE SET NULL,
        first_name VARCHAR(100) NOT NULL,
        last_name VARCHAR(100) NOT NULL,
        headline VARCHAR(150) NOT NULL,
        category VARCHAR(100) NOT NULL,
        city VARCHAR(100) DEFAULT 'Colombo',
        rating NUMERIC(3, 2) DEFAULT 5.0,
        review_count INTEGER DEFAULT 0,
        years_of_experience INTEGER DEFAULT 3,
        hourly_rate NUMERIC(10, 2) DEFAULT 3500.00,
        bio TEXT,
        is_available BOOLEAN DEFAULT TRUE,
        tags TEXT[] DEFAULT ARRAY['Verified', 'Top Rated'],
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 5. Service Requests (Customer Posts)
    CREATE TABLE IF NOT EXISTS service_requests (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        customer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        category_id UUID REFERENCES service_categories(id) ON DELETE SET NULL,
        title VARCHAR(200) NOT NULL,
        description TEXT,
        who_need VARCHAR(100),
        preferred_date DATE,
        preferred_start_time VARCHAR(50),
        address_line VARCHAR(255),
        city VARCHAR(100) DEFAULT 'Colombo',
        status VARCHAR(50) DEFAULT 'open',
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 6. Quotations (Provider Bids on Posts)
    CREATE TABLE IF NOT EXISTS quotations (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        request_id UUID NOT NULL REFERENCES service_requests(id) ON DELETE CASCADE,
        provider_id UUID REFERENCES provider_profiles(id) ON DELETE SET NULL,
        provider_name VARCHAR(150) NOT NULL,
        price NUMERIC(10, 2) NOT NULL,
        note TEXT,
        status VARCHAR(50) DEFAULT 'pending',
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 7. Bookings Table
    CREATE TABLE IF NOT EXISTS bookings (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        customer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        provider_profile_id UUID REFERENCES provider_profiles(id) ON DELETE SET NULL,
        caregiver_name VARCHAR(150) NOT NULL,
        service_title VARCHAR(150) NOT NULL,
        category_name VARCHAR(100) NOT NULL,
        scheduled_date DATE NOT NULL,
        scheduled_time VARCHAR(50) NOT NULL,
        address_line VARCHAR(255) DEFAULT 'Colombo, Sri Lanka',
        city VARCHAR(100) DEFAULT 'Colombo',
        notes TEXT,
        status VARCHAR(50) DEFAULT 'Requested',
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 8. Notifications Table
    CREATE TABLE IF NOT EXISTS notifications (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        title VARCHAR(200) NOT NULL,
        body TEXT NOT NULL,
        type VARCHAR(50) DEFAULT 'system',
        reference_id VARCHAR(100),
        is_read BOOLEAN DEFAULT FALSE,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 9. Customer Provider Reviews Table
    CREATE TABLE IF NOT EXISTS provider_reviews (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        provider_profile_id UUID NOT NULL REFERENCES provider_profiles(id) ON DELETE CASCADE,
        customer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        customer_name VARCHAR(150) NOT NULL,
        rating NUMERIC(2, 1) NOT NULL CHECK (rating >= 1.0 AND rating <= 5.0),
        comment TEXT,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- Performance Indexes
    CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
    CREATE INDEX IF NOT EXISTS idx_user_profiles_user_id ON user_profiles(user_id);
    CREATE INDEX IF NOT EXISTS idx_provider_profiles_category ON provider_profiles(category);
    CREATE INDEX IF NOT EXISTS idx_provider_profiles_city ON provider_profiles(city);
    CREATE INDEX IF NOT EXISTS idx_service_requests_customer ON service_requests(customer_id);
    CREATE INDEX IF NOT EXISTS idx_bookings_customer ON bookings(customer_id);
    CREATE INDEX IF NOT EXISTS idx_bookings_date ON bookings(scheduled_date);
    CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id);
    CREATE INDEX IF NOT EXISTS idx_provider_reviews_provider ON provider_reviews(provider_profile_id);
    CREATE INDEX IF NOT EXISTS idx_provider_reviews_customer ON provider_reviews(customer_id);

    -- Schema Migrations: Remove deprecated age column if present, add reference_id if missing
    ALTER TABLE user_profiles DROP COLUMN IF EXISTS age;
    ALTER TABLE notifications ADD COLUMN IF NOT EXISTS reference_id VARCHAR(100);
    """
    p = get_pool()
    async with p.acquire() as conn:
        await conn.execute(ddl)


async def seed_data():
    """Seeds default service categories and sample verified caregivers if empty."""
    p = get_pool()
    async with p.acquire() as conn:
        # Check and seed categories
        cat_count = await conn.fetchval("SELECT COUNT(*) FROM service_categories")
        if cat_count == 0:
            categories = [
                ("Home Cleaning", "Standard home and apartment tidying and sanitization", "cleaning_services"),
                ("Deep Cleaning", "Comprehensive deep cleaning, disinfection, and restoration", "sanitizer"),
                ("Elderly Care", "Compassionate daily living and companionship assistance for seniors", "elderly"),
                ("Home Nurse", "Professional medical nursing and health monitoring at home", "medical_services"),
                ("Baby Sitting", "Experienced and caring child supervision and active care", "child_care"),
                ("Plumbing", "Certified emergency leak repairs, pipe fitting, and installations", "plumbing"),
                ("Cooking & Meal Prep", "Nutritious customized daily home meal planning and preparation", "restaurant"),
                ("Disability Support", "Specialized physical mobility and accessibility daily support", "accessible"),
            ]
            for name, desc, icon in categories:
                await conn.execute(
                    """
                    INSERT INTO service_categories (name, description, icon_name)
                    VALUES ($1, $2, $3)
                    ON CONFLICT (name) DO NOTHING
                    """,
                    name, desc, icon
                )

        # Check and seed verified sample service providers matching the app
        provider_count = await conn.fetchval("SELECT COUNT(*) FROM provider_profiles")
        if provider_count == 0:
            sample_providers = [
                (
                    "Sarah", "Jenkins",
                    "Certified Elderly Care Specialist",
                    "Elderly Care", "Colombo",
                    4.9, 128, 7, 3500.0,
                    "Dedicated elderly caregiver with 7+ years of experience across Colombo. Specializes in medication management, companionship, and mobility support.",
                    ["Verified", "Top Rated", "CPR Certified"]
                ),
                (
                    "Kamal", "Perera",
                    "Professional Home Deep Cleaner",
                    "Deep Cleaning", "Kandy",
                    4.8, 94, 5, 4200.0,
                    "Expert cleaner with industrial-grade equipment. Specializes in intensive home sanitization, kitchens, and post-renovation cleaning.",
                    ["Verified", "Top Rated", "Equipped"]
                ),
                (
                    "Priyani", "Silva",
                    "Registered Caregiver & Companion",
                    "Elderly Care", "Gampaha",
                    5.0, 156, 9, 3800.0,
                    "Warm, attentive caregiver recognized for 100% client satisfaction in patient assistance, daily living support, and meal coordination.",
                    ["Verified", "Top Rated", "Senior Aide"]
                ),
                (
                    "Michael", "Chang",
                    "Pediatric & Special Needs Caregiver",
                    "Baby Sitting", "Negombo",
                    4.9, 82, 6, 4500.0,
                    "Certified in pediatric first aid with extensive experience handling young children and special needs support.",
                    ["Verified", "Top Rated", "First Aid"]
                ),
                (
                    "Nimali", "Fernando",
                    "Licensed Nurse & Health Aide",
                    "Home Nurse", "Colombo",
                    4.95, 210, 11, 5000.0,
                    "Experienced healthcare aide providing professional post-op care, vitals monitoring, and rehabilitation assistance at home.",
                    ["Verified", "Top Rated", "RN Licensed"]
                ),
                (
                    "Dinesh", "Wickrama",
                    "Emergency Home Repair & Plumbing",
                    "Plumbing", "Colombo",
                    4.7, 65, 4, 3000.0,
                    "Fast response master technician resolving pipeline bursts, water pressure issues, and bathroom installations.",
                    ["Verified", "Fast Response"]
                ),
            ]
            for first, last, headline, cat, city, rating, reviews, yrs, rate, bio, tags in sample_providers:
                await conn.execute(
                    """
                    INSERT INTO provider_profiles (
                        first_name, last_name, headline, category, city,
                        rating, review_count, years_of_experience, hourly_rate, bio, tags
                    )
                    VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
                    """,
                    first, last, headline, cat, city, rating, reviews, yrs, rate, bio, tags
                )

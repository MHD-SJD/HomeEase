import asyncpg
import logging
from typing import Optional, List, Dict, Any
from app.config import settings

logger = logging.getLogger("homeease.database")

# Global asyncpg connection pool
pool: Optional[asyncpg.Pool] = None


async def connect_db():
    """Initializes the asyncpg connection pool and executes schema migrations."""
    global pool
    if pool is None:
        logger.info(f"Connecting to database at {settings.DB_HOST}:{settings.DB_PORT}/{settings.DB_NAME}...")
        pool = await asyncpg.create_pool(
            dsn=settings.DATABASE_URL,
            min_size=2,
            max_size=20,
            command_timeout=60,
        )
        await init_schema()
        await seed_data()
        logger.info("Database schema initialized and seed data verified.")


async def close_db():
    """Closes all connections in the pool."""
    global pool
    if pool is not None:
        await pool.close()
        pool = None
        logger.info("Database connection pool closed.")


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
    """Creates all database tables, columns, constraints and indexes for all 3 systems (Customer, Provider, Admin)."""
    ddl = """
    CREATE EXTENSION IF NOT EXISTS "pgcrypto";

    -- 1. Users Table (Customer, Service Provider, Admin)
    CREATE TABLE IF NOT EXISTS users (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        email VARCHAR(255) UNIQUE NOT NULL,
        password_hash VARCHAR(255) NOT NULL,
        first_name VARCHAR(100) NOT NULL,
        last_name VARCHAR(100) NOT NULL,
        phone VARCHAR(50),
        role VARCHAR(50) DEFAULT 'customer', -- 'customer', 'service_provider', 'admin'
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
        emergency_contacts JSONB DEFAULT '[]'::jsonb,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 3. Service Categories Table
    CREATE TABLE IF NOT EXISTS service_categories (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        name VARCHAR(100) UNIQUE NOT NULL,
        description TEXT,
        icon_name VARCHAR(50),
        color VARCHAR(50) DEFAULT '#2BAAAA',
        bg VARCHAR(50) DEFAULT '#E8F8F8',
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 4. Service Provider Profiles Table (Full KYC, Wallet & Details)
    CREATE TABLE IF NOT EXISTS provider_profiles (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id UUID REFERENCES users(id) ON DELETE SET NULL,
        first_name VARCHAR(100) NOT NULL,
        last_name VARCHAR(100) NOT NULL,
        phone VARCHAR(50),
        email VARCHAR(255),
        nic VARCHAR(50),
        headline VARCHAR(150) NOT NULL,
        category VARCHAR(100) NOT NULL,
        city VARCHAR(100) DEFAULT 'Colombo',
        district VARCHAR(100) DEFAULT 'Colombo',
        rating NUMERIC(3, 2) DEFAULT 0.0,
        review_count INTEGER DEFAULT 0,
        years_of_experience INTEGER DEFAULT 3,
        hourly_rate NUMERIC(10, 2) DEFAULT 3500.00,
        bio TEXT,
        is_available BOOLEAN DEFAULT TRUE,
        is_online BOOLEAN DEFAULT TRUE,
        verification_status VARCHAR(50) DEFAULT 'Pending Verification', -- 'Pending Verification', 'Verified', 'Rejected', 'Suspended'
        wallet_balance NUMERIC(12, 2) DEFAULT 0.00,
        pending_payout NUMERIC(12, 2) DEFAULT 0.00,
        lifetime_earnings NUMERIC(12, 2) DEFAULT 0.00,
        bank_name VARCHAR(100) DEFAULT 'Commercial Bank of Ceylon',
        bank_account_number VARCHAR(100) DEFAULT '',
        bank_account_name VARCHAR(150) DEFAULT '',
        bank_branch VARCHAR(100) DEFAULT 'Colombo Main',
        tags TEXT[] DEFAULT ARRAY[]::TEXT[],
        specializations TEXT DEFAULT '',
        qualifications TEXT DEFAULT '',
        avatar_url TEXT,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 5. Customer Service Requests / Reverse Bidding Posts
    CREATE TABLE IF NOT EXISTS service_requests (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        customer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        category_id UUID REFERENCES service_categories(id) ON DELETE SET NULL,
        category_name VARCHAR(100),
        title VARCHAR(200) NOT NULL,
        description TEXT,
        who_need VARCHAR(100),
        preferred_date DATE,
        preferred_start_time VARCHAR(50),
        address_line VARCHAR(255),
        city VARCHAR(100) DEFAULT 'Colombo',
        status VARCHAR(50) DEFAULT 'open', -- 'open', 'quoted', 'booked', 'completed', 'cancelled'
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 6. Provider Quotations (Reverse Bids on Service Requests)
    CREATE TABLE IF NOT EXISTS quotations (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        request_id UUID NOT NULL REFERENCES service_requests(id) ON DELETE CASCADE,
        provider_id UUID REFERENCES provider_profiles(id) ON DELETE SET NULL,
        provider_name VARCHAR(150) NOT NULL,
        provider_phone VARCHAR(50),
        provider_category VARCHAR(100),
        provider_avatar TEXT,
        price NUMERIC(10, 2) NOT NULL,
        note TEXT,
        estimated_hours NUMERIC(4, 1) DEFAULT 2.0,
        status VARCHAR(50) DEFAULT 'pending', -- 'pending', 'accepted', 'declined'
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 7. Bookings & Escrow Table
    CREATE TABLE IF NOT EXISTS bookings (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        customer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        provider_profile_id UUID REFERENCES provider_profiles(id) ON DELETE SET NULL,
        request_id UUID REFERENCES service_requests(id) ON DELETE SET NULL,
        quotation_id UUID REFERENCES quotations(id) ON DELETE SET NULL,
        customer_name VARCHAR(150) NOT NULL,
        customer_phone VARCHAR(50),
        caregiver_name VARCHAR(150) NOT NULL,
        service_title VARCHAR(150) NOT NULL,
        category_name VARCHAR(100) NOT NULL,
        scheduled_date DATE NOT NULL,
        scheduled_time VARCHAR(50) NOT NULL,
        address_line VARCHAR(255) DEFAULT 'Colombo, Sri Lanka',
        city VARCHAR(100) DEFAULT 'Colombo',
        notes TEXT,
        amount NUMERIC(10, 2) DEFAULT 3500.00,
        escrow_status VARCHAR(50) DEFAULT 'held', -- 'held', 'released', 'refunded'
        status VARCHAR(50) DEFAULT 'Requested', -- 'Requested', 'Confirmed', 'In Progress', 'Completed', 'Cancelled'
        warranty_code VARCHAR(100),
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 8. Wallet Top-Up Requests (Provider -> Admin Approval Workflow)
    CREATE TABLE IF NOT EXISTS wallet_topups (
        id VARCHAR(50) PRIMARY KEY,
        provider_id VARCHAR(50) NOT NULL,
        provider_name VARCHAR(150) NOT NULL,
        provider_phone VARCHAR(50),
        category VARCHAR(100),
        avatar TEXT,
        amount NUMERIC(12, 2) NOT NULL,
        payment_method VARCHAR(100) NOT NULL,
        bank_name VARCHAR(100),
        account_number VARCHAR(100),
        reference_number VARCHAR(100),
        slip_url TEXT,
        slip_file_name VARCHAR(255),
        current_wallet_balance NUMERIC(12, 2) DEFAULT 0.00,
        status VARCHAR(50) DEFAULT 'Pending', -- 'Pending', 'Approved', 'Rejected'
        notes TEXT,
        requested_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        approved_at TIMESTAMP WITH TIME ZONE,
        approved_by VARCHAR(100),
        rejection_reason TEXT
    );

    -- 9. Wallet Transactions History (Topups, Platform Deductions, Earnings, Payouts)
    CREATE TABLE IF NOT EXISTS wallet_transactions (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        provider_id VARCHAR(50) NOT NULL,
        type VARCHAR(50) NOT NULL, -- 'TOPUP', 'JOB_PAYMENT', 'PLATFORM_FEE', 'PAYOUT'
        amount NUMERIC(12, 2) NOT NULL,
        description TEXT NOT NULL,
        reference_id VARCHAR(100),
        status VARCHAR(50) DEFAULT 'Completed',
        balance_after NUMERIC(12, 2) DEFAULT 0.00,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 10. Provider Payout Requests
    CREATE TABLE IF NOT EXISTS payout_requests (
        id VARCHAR(50) PRIMARY KEY,
        provider_id VARCHAR(50) NOT NULL,
        provider_name VARCHAR(150) NOT NULL,
        amount NUMERIC(12, 2) NOT NULL,
        bank_name VARCHAR(100) NOT NULL,
        account_number VARCHAR(100) NOT NULL,
        account_name VARCHAR(150) NOT NULL,
        branch VARCHAR(100),
        status VARCHAR(50) DEFAULT 'Pending', -- 'Pending', 'Processed', 'Rejected'
        requested_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        processed_at TIMESTAMP WITH TIME ZONE,
        notes TEXT
    );

    -- 11. SOS Emergency Incidents (Customer -> Provider Linked Alert)
    CREATE TABLE IF NOT EXISTS sos_incidents (
        id VARCHAR(50) PRIMARY KEY,
        customer_id VARCHAR(50),
        customer_name VARCHAR(150) NOT NULL,
        customer_phone VARCHAR(50),
        booking_id VARCHAR(100) NOT NULL,
        service_title VARCHAR(150) NOT NULL,
        provider_id VARCHAR(50),
        provider_name VARCHAR(150) NOT NULL,
        provider_phone VARCHAR(50),
        provider_category VARCHAR(100),
        location_address TEXT,
        gps_coordinates VARCHAR(100),
        emergency_contacts_notified TEXT,
        status VARCHAR(50) DEFAULT 'Active Emergency', -- 'Active Emergency', 'Resolved'
        triggered_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        resolved_at TIMESTAMP WITH TIME ZONE,
        notes TEXT
    );

    -- 12. Digital Warranties Table
    CREATE TABLE IF NOT EXISTS warranties (
        id VARCHAR(50) PRIMARY KEY,
        booking_id VARCHAR(100),
        customer_name VARCHAR(150) NOT NULL,
        provider_name VARCHAR(150) NOT NULL,
        service_category VARCHAR(100),
        device_or_service VARCHAR(200),
        warranty_period_months INTEGER DEFAULT 6,
        valid_until DATE,
        terms TEXT,
        claim_code VARCHAR(50) UNIQUE,
        status VARCHAR(50) DEFAULT 'Active', -- 'Active', 'Claimed', 'Expired'
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 13. Complaints & Dispute Tickets
    CREATE TABLE IF NOT EXISTS complaints (
        id VARCHAR(50) PRIMARY KEY,
        customer_name VARCHAR(150) NOT NULL,
        provider_name VARCHAR(150) NOT NULL,
        booking_id VARCHAR(100),
        issue VARCHAR(255) NOT NULL,
        status VARCHAR(50) DEFAULT 'Pending', -- 'Pending', 'Under Investigation', 'Resolved', 'Refunded'
        priority VARCHAR(50) DEFAULT 'Medium', -- 'Low', 'Medium', 'High'
        resolution_notes TEXT,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 14. Admin Settings & Platform Configuration
    CREATE TABLE IF NOT EXISTS admin_settings (
        id VARCHAR(50) PRIMARY KEY DEFAULT 'global',
        commission_rate NUMERIC(5, 2) DEFAULT 12.0,
        platform_fee_fixed NUMERIC(10, 2) DEFAULT 500.00,
        escrow_holding_days INTEGER DEFAULT 3,
        min_topup_amount NUMERIC(10, 2) DEFAULT 1000.00,
        max_topup_amount NUMERIC(10, 2) DEFAULT 100000.00,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- 15. Notifications Table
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

    -- 16. Provider Reviews Table
    CREATE TABLE IF NOT EXISTS provider_reviews (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        provider_profile_id UUID NOT NULL REFERENCES provider_profiles(id) ON DELETE CASCADE,
        customer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        customer_name VARCHAR(150) NOT NULL,
        rating NUMERIC(2, 1) NOT NULL CHECK (rating >= 1.0 AND rating <= 5.0),
        comment TEXT,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    -- Schema Enhancements (Run ALTER TABLE first before indexes to ensure all columns exist)
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS phone VARCHAR(50);
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS email VARCHAR(255);
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS nic VARCHAR(50);
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS district VARCHAR(100) DEFAULT 'Colombo';
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS is_online BOOLEAN DEFAULT TRUE;
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS verification_status VARCHAR(50) DEFAULT 'Pending Verification';
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS wallet_balance NUMERIC(12, 2) DEFAULT 0.00;
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS pending_payout NUMERIC(12, 2) DEFAULT 0.00;
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS lifetime_earnings NUMERIC(12, 2) DEFAULT 0.00;
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS bank_name VARCHAR(100) DEFAULT 'Commercial Bank of Ceylon';
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS bank_account_number VARCHAR(100) DEFAULT '';
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS bank_account_name VARCHAR(150) DEFAULT '';
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS bank_branch VARCHAR(100) DEFAULT 'Colombo Main';
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS specializations TEXT DEFAULT '';
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS qualifications TEXT DEFAULT '';
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS avatar_url TEXT;
    ALTER TABLE users ADD COLUMN IF NOT EXISTS avatar_url TEXT;
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS kyc_data JSONB;
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP;
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS customer_rating NUMERIC(2, 1);
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS customer_feedback TEXT;
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS review_skipped BOOLEAN DEFAULT FALSE;
    ALTER TABLE provider_reviews ADD COLUMN IF NOT EXISTS booking_id UUID REFERENCES bookings(id) ON DELETE SET NULL;

    CREATE TABLE IF NOT EXISTS profile_avatars (
        user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        mime_type VARCHAR(50) NOT NULL DEFAULT 'image/jpeg',
        image_data BYTEA NOT NULL,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    CREATE TABLE IF NOT EXISTS kyc_documents (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        document_type VARCHAR(100) NOT NULL,
        file_name VARCHAR(255) NOT NULL,
        mime_type VARCHAR(100) NOT NULL DEFAULT 'image/jpeg',
        file_size_bytes INTEGER NOT NULL DEFAULT 0,
        file_data BYTEA NOT NULL,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    ALTER TABLE service_categories ADD COLUMN IF NOT EXISTS color VARCHAR(50) DEFAULT '#2BAAAA';
    ALTER TABLE service_categories ADD COLUMN IF NOT EXISTS bg VARCHAR(50) DEFAULT '#E8F8F8';

    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS amount NUMERIC(10, 2) DEFAULT 3500.00;
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS escrow_status VARCHAR(50) DEFAULT 'held';
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS customer_name VARCHAR(150) DEFAULT 'Customer';
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS customer_phone VARCHAR(50) DEFAULT '+94 77 000 0000';
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS request_id UUID;
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS quotation_id UUID;
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS warranty_code VARCHAR(100);

    ALTER TABLE service_requests ADD COLUMN IF NOT EXISTS category_name VARCHAR(100);
    ALTER TABLE service_requests ADD COLUMN IF NOT EXISTS is_custom_category BOOLEAN DEFAULT FALSE;
    ALTER TABLE service_requests ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP;
    ALTER TABLE service_requests ADD COLUMN IF NOT EXISTS selected_at TIMESTAMP WITH TIME ZONE;
    ALTER TABLE service_requests ADD COLUMN IF NOT EXISTS selected_provider_name VARCHAR(150);
    ALTER TABLE service_requests ADD COLUMN IF NOT EXISTS contact_number VARCHAR(50);
    ALTER TABLE service_requests ADD COLUMN IF NOT EXISTS additional_contact_number VARCHAR(50);
    ALTER TABLE service_requests ADD COLUMN IF NOT EXISTS contact_email VARCHAR(255);
    ALTER TABLE quotations ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP;
    ALTER TABLE quotations ADD COLUMN IF NOT EXISTS provider_phone VARCHAR(50);
    ALTER TABLE quotations ADD COLUMN IF NOT EXISTS provider_category VARCHAR(100);
    ALTER TABLE quotations ADD COLUMN IF NOT EXISTS provider_avatar TEXT;
    ALTER TABLE quotations ADD COLUMN IF NOT EXISTS estimated_hours NUMERIC(4, 1) DEFAULT 2.0;

    ALTER TABLE user_profiles DROP COLUMN IF EXISTS age;
    ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS emergency_contacts JSONB DEFAULT '[]'::jsonb;
    ALTER TABLE users ADD COLUMN IF NOT EXISTS approval_status VARCHAR(50) DEFAULT 'approved';
    UPDATE users SET is_active = TRUE, approval_status = 'approved'
    WHERE role = 'service_provider' AND approval_status = 'pending' AND is_active = FALSE;
    ALTER TABLE users ADD COLUMN IF NOT EXISTS auth_provider VARCHAR(50) DEFAULT 'email';
    ALTER TABLE users ADD COLUMN IF NOT EXISTS social_id VARCHAR(255);
    ALTER TABLE users ADD COLUMN IF NOT EXISTS avatar_url TEXT;
    ALTER TABLE bookings ADD COLUMN IF NOT EXISTS review_skipped BOOLEAN DEFAULT FALSE;
    ALTER TABLE provider_profiles ADD COLUMN IF NOT EXISTS kyc_details JSONB DEFAULT '{}'::jsonb;
    UPDATE provider_profiles
    SET headline = TRIM(category) || ' Specialist'
    WHERE LOWER(COALESCE(headline, '')) = 'certified plumber specialist'
      AND LOWER(TRIM(COALESCE(category, ''))) NOT IN ('plumber', 'plumbing', '');

    ALTER TABLE provider_profiles ALTER COLUMN rating SET DEFAULT 0.0;
    ALTER TABLE provider_profiles ALTER COLUMN tags SET DEFAULT ARRAY[]::TEXT[];
    UPDATE provider_profiles pp
    SET rating = COALESCE((SELECT ROUND(AVG(pr.rating)::numeric, 2) FROM provider_reviews pr WHERE pr.provider_profile_id = pp.id), 0.0),
        review_count = (SELECT COUNT(*) FROM provider_reviews pr WHERE pr.provider_profile_id = pp.id);
    UPDATE provider_profiles
    SET tags = array_remove(COALESCE(tags, ARRAY[]::TEXT[]), 'Verified')
    WHERE LOWER(COALESCE(verification_status, '')) != 'verified';

    CREATE TABLE IF NOT EXISTS category_requests (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        category_name VARCHAR(100) NOT NULL,
        customer_id UUID REFERENCES users(id) ON DELETE SET NULL,
        customer_name VARCHAR(150),
        post_id UUID REFERENCES service_requests(id) ON DELETE SET NULL,
        status VARCHAR(50) DEFAULT 'pending',
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );

    CREATE TABLE IF NOT EXISTS email_otps (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        email VARCHAR(255) NOT NULL,
        purpose VARCHAR(50) NOT NULL DEFAULT 'register',
        otp_code VARCHAR(10) NOT NULL,
        is_verified BOOLEAN DEFAULT FALSE,
        attempts INTEGER DEFAULT 0,
        expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
    );
    CREATE INDEX IF NOT EXISTS idx_email_otps_email ON email_otps(email);

    -- Performance Indexes
    CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
    CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);
    CREATE INDEX IF NOT EXISTS idx_user_profiles_user_id ON user_profiles(user_id);
    CREATE INDEX IF NOT EXISTS idx_provider_profiles_category ON provider_profiles(category);
    CREATE INDEX IF NOT EXISTS idx_provider_profiles_verification ON provider_profiles(verification_status);
    CREATE INDEX IF NOT EXISTS idx_service_requests_customer ON service_requests(customer_id);
    CREATE INDEX IF NOT EXISTS idx_service_requests_status ON service_requests(status);
    CREATE INDEX IF NOT EXISTS idx_quotations_request ON quotations(request_id);
    CREATE INDEX IF NOT EXISTS idx_bookings_customer ON bookings(customer_id);
    CREATE INDEX IF NOT EXISTS idx_wallet_topups_status ON wallet_topups(status);
    CREATE INDEX IF NOT EXISTS idx_sos_incidents_status ON sos_incidents(status);
    CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id);
    """
    p = get_pool()
    async with p.acquire() as conn:
        await conn.execute(ddl)


async def seed_data():
    """Seeds initial dataset for Customers, Providers, and Admin to match all 3 applications."""
    from app.auth import hash_password

    p = get_pool()
    async with p.acquire() as conn:
        # 1. Seed Service Categories
        cat_count = await conn.fetchval("SELECT COUNT(*) FROM service_categories")
        if cat_count == 0:
            categories = [
                ("Home Cleaning", "Standard home and apartment tidying and sanitization", "cleaning_services", "#2BAAAA", "#E8F8F8"),
                ("Plumber", "Certified emergency leak repairs, pipe fitting, and installations", "plumbing", "#00838F", "#E0F7FA"),
                ("Electrician", "Wiring, switchboard repairs, and electrical safety fixes", "electrical_services", "#E53935", "#FFECEF"),
                ("Carpenter", "Furniture woodwork, doors, and timber repairs", "carpenter", "#E09000", "#FFF4E4"),
                ("Home Nurse", "Professional medical nursing and health monitoring at home", "medical_services", "#2E7D45", "#E9F5EC"),
                ("Elderly Care", "Compassionate daily living and companionship assistance for seniors", "elderly", "#6C63FF", "#EEECFF"),
                ("Baby Care", "Experienced and caring child supervision and active care", "child_care", "#FF2B66", "#FFECEF"),
                ("Painter", "Interior and exterior wall painting and color touchups", "format_paint", "#8E24AA", "#F3E5F5"),
                ("AC Servicing", "Air conditioner filter cleaning, gas refill, and servicing", "ac_unit", "#0288D1", "#E1F5FE"),
                ("Landscaping", "Garden maintenance, lawn mowing, and outdoor landscaping", "park", "#2E7D32", "#E8F5E9"),
            ]
            for name, desc, icon, col, bg in categories:
                await conn.execute(
                    """
                    INSERT INTO service_categories (name, description, icon_name, color, bg)
                    VALUES ($1, $2, $3, $4, $5)
                    ON CONFLICT (name) DO UPDATE SET color = EXCLUDED.color, bg = EXCLUDED.bg
                    """,
                    name, desc, icon, col, bg
                )

        # 2. Seed Default Admin User
        admin_user = await conn.fetchrow("SELECT id FROM users WHERE email = $1", "admin@homeease.lk")
        if not admin_user:
            admin_pwd_hash = hash_password("admin123")
            await conn.execute(
                """
                INSERT INTO users (email, password_hash, first_name, last_name, phone, role)
                VALUES ($1, $2, $3, $4, $5, 'admin')
                """,
                "admin@homeease.lk", admin_pwd_hash, "Admin", "Pasan", "+94 77 000 1111"
            )

        # 3. Seed Default Customer User
        cust_user = await conn.fetchrow("SELECT id FROM users WHERE email = $1", "customer@homeease.lk")
        if not cust_user:
            cust_pwd_hash = hash_password("password123")
            cust_rec = await conn.fetchrow(
                """
                INSERT INTO users (email, password_hash, first_name, last_name, phone, role)
                VALUES ($1, $2, $3, $4, $5, 'customer')
                RETURNING id
                """,
                "customer@homeease.lk", cust_pwd_hash, "Praveen", "Rathnayake", "+94 77 555 4321"
            )
            await conn.execute(
                """
                INSERT INTO user_profiles (user_id, street_no, city, hometown, full_address, bio)
                VALUES ($1, 'No. 42/B', 'Colombo 07', 'Kandy', 'No. 42/B, Flower Road, Colombo 07', 'Customer looking for trusted home caregivers.')
                ON CONFLICT (user_id) DO NOTHING
                """,
                cust_rec["id"]
            )

        # 4. Seed Verified Providers & Wallets (matching Admin Dashboard & Mobile App)
        kasun_user = await conn.fetchrow("SELECT id FROM users WHERE email = $1", "kasun.plumb@gmail.com")
        if not kasun_user:
            prov_pwd_hash = hash_password("password123")
            kasun_user = await conn.fetchrow(
                """
                INSERT INTO users (email, password_hash, first_name, last_name, phone, role)
                VALUES ($1, $2, $3, $4, $5, 'service_provider')
                RETURNING id
                """,
                "kasun.plumb@gmail.com", prov_pwd_hash, "Kasun", "Bandara", "+94 77 123 4567"
            )
        kasun_user_id = kasun_user["id"] if kasun_user else None

        prov_count = await conn.fetchval("SELECT COUNT(*) FROM provider_profiles")
        if prov_count == 0:
            sample_providers = [
                (
                    "Kasun", "Bandara", "+94 77 123 4567", "kasun.plumb@gmail.com", "882194819V",
                    "Licensed Master Plumber & Pipeline Specialist", "Plumber", "Colombo", "Colombo",
                    4.9, 142, 8, 3500.0,
                    "Experienced master plumber handling high-pressure leak detection, bathroom fittings, and residential pipeline overhauls.",
                    True, True, "Verified", 3200.0, 45000.0, 385000.0,
                    "Commercial Bank of Ceylon", "8004921901", "Kasun Bandara", "Kollupitiya",
                    ["Verified", "Top Rated", "Fast Response"], "Pipe Fitting, Leak Detection, Solar Water Heaters", "NVQ Level 4 Plumbing",
                    "https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150"
                ),
                (
                    "Nimali", "Jayasinghe", "+94 71 889 2211", "nimali.nurse@gmail.com", "916723812V",
                    "Registered Home Nurse & Elderly Healthcare Aide", "Home Nurse", "Colombo", "Colombo",
                    4.95, 210, 10, 4800.0,
                    "Dedicated healthcare aide providing post-operative care, vitals monitoring, diabetes care, and hospice support.",
                    True, True, "Verified", 1450.0, 68000.0, 520000.0,
                    "Sampath Bank", "1092883019", "Nimali Jayasinghe", "Bambalapitiya",
                    ["Verified", "Top Rated", "RN Licensed"], "Post-Op Recovery, Vitals Monitoring, Medication Schedule", "B.Sc Nursing, SLMC Registered",
                    "https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150"
                ),
                (
                    "Ruwan", "Kumara", "+94 76 554 1122", "ruwan.electric@gmail.com", "851940129V",
                    "Certified Industrial & Domestic Electrician", "Electrician", "Kurunegala", "Kurunegala",
                    4.8, 98, 6, 3200.0,
                    "Expert electrical technician resolving breaker trips, rewiring, main switchboard fixes, and inverter setups.",
                    True, True, "Verified", 850.0, 32000.0, 290000.0,
                    "Bank of Ceylon", "002938104", "Ruwan Kumara", "Kurunegala Main",
                    ["Verified", "Safety Inspected"], "Short Circuit Fixes, Rewiring, Solar Inverters", "NVQ Level 4 Electrical",
                    "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150"
                ),
                (
                    "Sunil", "Weerakkody", "+94 70 334 5599", "sunil.ac@gmail.com", "791823901V",
                    "Certified HVAC & Air Conditioning Specialist", "AC Servicing", "Colombo", "Gampaha",
                    4.85, 115, 9, 4000.0,
                    "Complete AC installations, chemical wash, coil repair, and inverter compressor troubleshooting.",
                    True, True, "Verified", 2500.0, 52000.0, 410000.0,
                    "Hatton National Bank", "2938472910", "Sunil Weerakkody", "Negombo",
                    ["Verified", "Equipped"], "Inverter AC, Chemical Wash, Gas Top-Up", "Certified HVAC Technician",
                    "https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150"
                ),
                (
                    "Dinesh", "Perera", "+94 75 992 3344", "dinesh.carp@gmail.com", "941029384V",
                    "Master Woodworker & Furniture Restoration", "Carpenter", "Kandy", "Kandy",
                    4.7, 54, 4, 3000.0,
                    "Custom woodwork, wooden pantry cupboards, door alignment, and antique furniture repairs.",
                    True, True, "Pending Verification", 500.0, 18000.0, 140000.0,
                    "People's Bank", "1829301928", "Dinesh Perera", "Kandy City",
                    ["New Provider"], "Pantry Cupboards, Roof Trusses, Doors & Locks", "City & Guilds Carpentry",
                    "https://images.unsplash.com/photo-1492562080023-ab3db95bfbce?w=150"
                ),
            ]
            for prov in sample_providers:
                await conn.execute(
                    """
                    INSERT INTO provider_profiles (
                        first_name, last_name, phone, email, nic,
                        headline, category, city, district,
                        rating, review_count, years_of_experience, hourly_rate,
                        bio, is_available, is_online, verification_status,
                        wallet_balance, pending_payout, lifetime_earnings,
                        bank_name, bank_account_number, bank_account_name, bank_branch,
                        tags, specializations, qualifications, avatar_url
                    )
                    VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21, $22, $23, $24, $25, $26, $27, $28)
                    """,
                    *prov
                )

        # 5. Seed Wallet Top-Up Requests (Pending Admin Approval - user's core feature)
        topup_count = await conn.fetchval("SELECT COUNT(*) FROM wallet_topups")
        if topup_count == 0:
            sample_topups = [
                (
                    "TOP-8921", "PRV-101", "Kasun Bandara", "+94 77 123 4567", "Plumber",
                    "https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150",
                    15000.0, "Bank Transfer (Slip Upload)", "Commercial Bank of Ceylon",
                    "8004921901", "TXN-COMB-994182",
                    "https://images.unsplash.com/photo-1554224155-8d04cb21cd6c?w=600",
                    "commercial_bank_deposit_slip_15000.jpg", 3200.0, "Pending",
                    "Urgent topup needed to accept 3 upcoming reverse bid proposals in Colombo 07"
                ),
                (
                    "TOP-8922", "PRV-104", "Nimali Jayasinghe", "+94 71 889 2211", "Home Nurse",
                    "https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150",
                    20000.0, "Sampath Vishwa Transfer", "Sampath Bank",
                    "1092883019", "SMP-VSH-441209",
                    "https://images.unsplash.com/photo-1554224155-8d04cb21cd6c?w=600",
                    "sampath_vishwa_receipt_20000.pdf", 1450.0, "Pending",
                    "Caregiving shifts deposit for weekend hospice care"
                ),
                (
                    "TOP-8923", "PRV-108", "Ruwan Kumara", "+94 76 554 1122", "Electrician",
                    "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150",
                    10000.0, "Bank of Ceylon SmartPay", "Bank of Ceylon",
                    "002938104", "BOC-SP-882194",
                    "https://images.unsplash.com/photo-1554224155-8d04cb21cd6c?w=600",
                    "boc_deposit_counter_slip.jpg", 850.0, "Pending",
                    "Deposit made at Kurunegala main branch counter"
                ),
                (
                    "TOP-8924", "PRV-112", "Sunil Weerakkody", "+94 70 334 5599", "AC Servicing",
                    "https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150",
                    25000.0, "HNB Digital Deposit", "Hatton National Bank",
                    "2938472910", "HNB-MBL-102938",
                    "https://images.unsplash.com/photo-1554224155-8d04cb21cd6c?w=600",
                    "hnb_deposit_receipt_25000.jpg", 2500.0, "Pending",
                    "Deposit for accepting large corporate AC service bids"
                ),
                (
                    "TOP-8920", "PRV-101", "Kasun Bandara", "+94 77 123 4567", "Plumber",
                    "https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150",
                    10000.0, "Dialog eZ Cash", "Dialog Finance",
                    "0771234567", "EZC-88291039",
                    "", "", 13200.0, "Approved",
                    "Instant eZ Cash deposit credited"
                ),
            ]
            for t in sample_topups:
                await conn.execute(
                    """
                    INSERT INTO wallet_topups (
                        id, provider_id, provider_name, provider_phone, category, avatar,
                        amount, payment_method, bank_name, account_number, reference_number,
                        slip_url, slip_file_name, current_wallet_balance, status, notes
                    )
                    VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16)
                    ON CONFLICT (id) DO NOTHING
                    """,
                    *t
                )

        # 6. Seed SOS Emergency Incident (Linked to Booked Provider)
        sos_count = await conn.fetchval("SELECT COUNT(*) FROM sos_incidents")
        if sos_count == 0:
            await conn.execute(
                """
                INSERT INTO sos_incidents (
                    id, customer_name, customer_phone, booking_id, service_title,
                    provider_name, provider_phone, provider_category, location_address,
                    gps_coordinates, emergency_contacts_notified, status, notes
                )
                VALUES (
                    'SOS-4491', 'Anoma Wickramasinghe', '+94 77 982 1100', 'BK-9921',
                    'Elderly Night Caregiving', 'Nimali Jayasinghe', '+94 71 889 2211',
                    'Home Nurse', 'No. 18/4, Havelock Road, Colombo 05',
                    '6.8839° N, 79.8653° E',
                    'Daughter: +94 77 112 3344 (SMS & Call Sent)',
                    'Active Emergency',
                    'Customer triggered urgent medical assistance alert during late night shift'
                )
                ON CONFLICT (id) DO NOTHING
                """
            )

        # 7. Seed Sample Bookings
        booking_count = await conn.fetchval("SELECT COUNT(*) FROM bookings")
        if booking_count == 0:
            await conn.execute(
                """
                INSERT INTO bookings (
                    customer_id, caregiver_name, service_title, category_name,
                    scheduled_date, scheduled_time, address_line, city, notes,
                    amount, escrow_status, status, customer_name, customer_phone
                )
                SELECT 
                    id, 'Kasun Bandara', 'Emergency Water Pipeline Leak', 'Plumber',
                    CURRENT_DATE + INTERVAL '1 day', '10:00 AM', 'No 45, Galle Road', 'Colombo', 'Main water inlet leaking heavily',
                    4500.00, 'held', 'Confirmed', 'Praveen Rathnayake', '+94 77 555 4321'
                FROM users WHERE email = 'customer@homeease.lk' LIMIT 1
                """
            )

        # 8. Seed Admin Settings
        await conn.execute(
            """
            INSERT INTO admin_settings (id, commission_rate, platform_fee_fixed, escrow_holding_days)
            VALUES ('global', 12.0, 500.00, 3)
            ON CONFLICT (id) DO NOTHING
            """
        )

        # 9. Seed Warranties if empty
        warranty_count = await conn.fetchval("SELECT COUNT(*) FROM warranties")
        if warranty_count == 0:
            sample_warranties = [
                (
                    "WAR-3011", "BK-9901", "Praveen Rathnayake", "Kasun Bandara",
                    "Plumber", "High-Pressure Water Pump & Inlet Valve Overhaul",
                    6, "Covers parts and labour for pipeline joint and valve replacement",
                    "HE-WAR-882190", "Active"
                ),
                (
                    "WAR-3012", "BK-9904", "Anoma Wickramasinghe", "Sunil Weerakkody",
                    "AC Servicing", "Inverter AC Compressor & Gas Seal Servicing",
                    12, "Covers refrigerant seal integrity and indoor coil servicing",
                    "HE-WAR-882191", "Active"
                ),
                (
                    "WAR-3013", "BK-9908", "Dr. Rohan Perera", "Ruwan Kumara",
                    "Electrician", "Three-Phase Distribution Board & RCCB Upgrade",
                    12, "Full workmanship warranty on main breaker panel wiring",
                    "HE-WAR-882192", "Active"
                ),
            ]
            for w in sample_warranties:
                await conn.execute(
                    """
                    INSERT INTO warranties (
                        id, booking_id, customer_name, provider_name, service_category,
                        device_or_service, warranty_period_months, valid_until, terms, claim_code, status
                    )
                    VALUES ($1, $2, $3, $4, $5, $6, $7::int, CURRENT_DATE + make_interval(months => $7::int), $8, $9, $10)
                    ON CONFLICT (id) DO NOTHING
                    """,
                    *w
                )

        # 10. Seed Complaints if empty
        complaint_count = await conn.fetchval("SELECT COUNT(*) FROM complaints")
        if complaint_count == 0:
            sample_complaints = [
                (
                    "CMP-201", "Praveen Rathnayake", "Dinesh Perera", "BK-9812",
                    "Slight misalignment noticed on pantry cupboard hinge after 2 days",
                    "Pending", "Medium", ""
                ),
                (
                    "CMP-202", "Anoma Wickramasinghe", "Ruwan Kumara", "BK-9755",
                    "Provider arrived 25 minutes past scheduled morning slot due to rain",
                    "Resolved", "Low", "Verified delay with customer and applied courtesy discount."
                ),
            ]
            for c in sample_complaints:
                await conn.execute(
                    """
                    INSERT INTO complaints (
                        id, customer_name, provider_name, booking_id, issue, status, priority, resolution_notes
                    )
                    VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
                    ON CONFLICT (id) DO NOTHING
                    """,
                    *c
                )

        # 11. Seed Default Customer Emergency Contacts & Welcome Notification in DB if empty
        cust_row = await conn.fetchrow("SELECT id FROM users WHERE email = 'customer@homeease.lk' LIMIT 1")
        if cust_row:
            await conn.execute(
                """
                UPDATE user_profiles
                SET emergency_contacts = $1::jsonb
                WHERE user_id = $2 AND (emergency_contacts IS NULL OR emergency_contacts = '[]'::jsonb)
                """,
                '[{"id":"EC-01","name":"Priyanthi Rathnayake","phone":"+94 77 449 1123","relationship":"Spouse"},{"id":"EC-02","name":"Nalaka Bandara","phone":"+94 71 889 4455","relationship":"Brother"}]',
                cust_row["id"],
            )
            notif_count = await conn.fetchval("SELECT COUNT(*) FROM notifications WHERE user_id = $1", cust_row["id"])
            if notif_count == 0:
                await conn.execute(
                    """
                    INSERT INTO notifications (user_id, title, body, type)
                    VALUES ($1, 'Welcome to HomeEase', 'Your account is connected to the live HomeEase database. Book verified providers or post a care need anytime.', 'system')
                    """,
                    cust_row["id"],
                )

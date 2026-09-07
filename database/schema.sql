-- =============================================================================
-- HomeEase Platform - Complete Supabase / PostgreSQL DDL Database Schema
-- =============================================================================

-- Enable PostGIS extension for geolocation and proximity calculations
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- -----------------------------------------------------------------------------
-- ENUM TYPES
-- -----------------------------------------------------------------------------
CREATE TYPE user_role AS ENUM ('CUSTOMER', 'SERVICE_PROVIDER', 'CAREGIVER', 'ADMIN');
CREATE TYPE verification_status AS ENUM ('PENDING_VERIFICATION', 'VERIFIED', 'REJECTED');
CREATE TYPE booking_status AS ENUM ('REQUESTED', 'CONFIRMED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED');
CREATE TYPE quote_status AS ENUM ('PENDING', 'ACCEPTED', 'REJECTED', 'CANCELLED');
CREATE TYPE escrow_status AS ENUM ('HELD', 'RELEASED', 'DISPUTED', 'REFUNDED');
CREATE TYPE warranty_status AS ENUM ('ACTIVE', 'EXPIRED', 'CLAIMED');
CREATE TYPE sos_status AS ENUM ('ACTIVE', 'RESOLVED', 'FALSE_ALARM');

-- -----------------------------------------------------------------------------
-- TABLE: users
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) UNIQUE NOT NULL,
    hashed_password VARCHAR(255) NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    phone VARCHAR(50),
    role user_role NOT NULL DEFAULT 'CUSTOMER',
    is_active BOOLEAN DEFAULT TRUE,
    is_verified BOOLEAN DEFAULT FALSE,
    street_no VARCHAR(100),
    city VARCHAR(100),
    hometown VARCHAR(100),
    full_address TEXT,
    app_pin VARCHAR(10),
    latitude DOUBLE PRECISION DEFAULT 6.9271, -- Default Colombo coordinates
    longitude DOUBLE PRECISION DEFAULT 79.8612,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- TABLE: provider_profiles
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS provider_profiles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role_title VARCHAR(255) NOT NULL,
    category VARCHAR(100) NOT NULL,
    bio TEXT,
    experience_years INT DEFAULT 0,
    hourly_rate VARCHAR(100),
    rating DOUBLE PRECISION DEFAULT 5.0,
    reviews_count INT DEFAULT 0,
    is_available BOOLEAN DEFAULT TRUE,
    verification_status verification_status DEFAULT 'PENDING_VERIFICATION',
    nic_document_url TEXT,
    police_report_url TEXT,
    tags TEXT[], -- e.g. ARRAY['Verified', 'Dusting', 'Mopping']
    avatar_icon VARCHAR(100) DEFAULT 'handyman_rounded',
    avatar_gradient TEXT[] DEFAULT ARRAY['#2BAAAA', '#1A3C5E'],
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- TABLE: bookings
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS bookings (
    id VARCHAR(50) PRIMARY KEY, -- BK-1001
    customer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider_id UUID REFERENCES users(id) ON DELETE SET NULL,
    caregiver_name VARCHAR(255) NOT NULL,
    service_title VARCHAR(255) NOT NULL,
    category VARCHAR(100) NOT NULL,
    booking_date TIMESTAMP WITH TIME ZONE NOT NULL,
    selected_time VARCHAR(50),
    display_date_time VARCHAR(255),
    location VARCHAR(255) NOT NULL,
    latitude DOUBLE PRECISION DEFAULT 6.9271,
    longitude DOUBLE PRECISION DEFAULT 79.8612,
    status booking_status DEFAULT 'REQUESTED',
    price DOUBLE PRECISION DEFAULT 0.0,
    icon VARCHAR(100) DEFAULT 'cleaning_services_rounded',
    avatar_gradient TEXT[] DEFAULT ARRAY['#2BAAAA', '#1A3C5E'],
    check_in_time TIMESTAMP WITH TIME ZONE,
    check_out_time TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- TABLE: marketplace_requests
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS marketplace_requests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    customer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    who_need VARCHAR(100) NOT NULL, -- e.g. Plumber, Carpenter, Cleaner
    location VARCHAR(255) NOT NULL,
    latitude DOUBLE PRECISION DEFAULT 6.9271,
    longitude DOUBLE PRECISION DEFAULT 79.8612,
    target_date TIMESTAMP WITH TIME ZONE NOT NULL,
    target_time VARCHAR(50) NOT NULL,
    status VARCHAR(50) DEFAULT 'OPEN',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- TABLE: marketplace_quotes
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS marketplace_quotes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    request_id UUID NOT NULL REFERENCES marketplace_requests(id) ON DELETE CASCADE,
    provider_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider_name VARCHAR(255) NOT NULL,
    proposed_price DOUBLE PRECISION NOT NULL,
    estimated_hours INT DEFAULT 2,
    proposal_terms TEXT,
    response_time_minutes INT DEFAULT 15,
    rating DOUBLE PRECISION DEFAULT 5.0,
    experience_years INT DEFAULT 3,
    distance_km DOUBLE PRECISION DEFAULT 2.5,
    status quote_status DEFAULT 'PENDING',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- TABLE: escrow_transactions
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS escrow_transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    booking_id VARCHAR(50) NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
    customer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    amount DOUBLE PRECISION NOT NULL,
    platform_fee DOUBLE PRECISION NOT NULL, -- 10%
    provider_payout DOUBLE PRECISION NOT NULL, -- 90%
    status escrow_status DEFAULT 'HELD',
    dispute_reason TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- TABLE: digital_warranties
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS digital_warranties (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    booking_id VARCHAR(50) NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
    household_address VARCHAR(255) NOT NULL,
    component_name VARCHAR(255) NOT NULL,
    provider_name VARCHAR(255) NOT NULL,
    cost DOUBLE PRECISION NOT NULL,
    warranty_start TIMESTAMP WITH TIME ZONE NOT NULL,
    warranty_end TIMESTAMP WITH TIME ZONE NOT NULL,
    qr_code_token VARCHAR(255) UNIQUE NOT NULL,
    status warranty_status DEFAULT 'ACTIVE',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- TABLE: sos_logs
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sos_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    booking_id VARCHAR(50) REFERENCES bookings(id) ON DELETE SET NULL,
    triggered_by_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    user_name VARCHAR(255) NOT NULL,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    status sos_status DEFAULT 'ACTIVE',
    admin_notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- TABLE: inbox_messages
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS inbox_messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    sender_name VARCHAR(255) NOT NULL,
    sender_role VARCHAR(255) NOT NULL,
    category VARCHAR(100) NOT NULL,
    message TEXT NOT NULL,
    display_time VARCHAR(50) DEFAULT 'Just now',
    is_read BOOLEAN DEFAULT FALSE,
    icon VARCHAR(100) DEFAULT 'chat_bubble_outline_rounded',
    icon_bg VARCHAR(20) DEFAULT '#E8F8F8',
    icon_fg VARCHAR(20) DEFAULT '#2BAAAA',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- -----------------------------------------------------------------------------
-- INDEXES FOR FAST PERFORMANCE
-- -----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);
CREATE INDEX IF NOT EXISTS idx_bookings_customer ON bookings(customer_id);
CREATE INDEX IF NOT EXISTS idx_bookings_status ON bookings(status);
CREATE INDEX IF NOT EXISTS idx_quotes_request ON marketplace_quotes(request_id);
CREATE INDEX IF NOT EXISTS idx_warranties_address ON digital_warranties(household_address);
CREATE INDEX IF NOT EXISTS idx_sos_status ON sos_logs(status);

-- -----------------------------------------------------------------------------
-- INITIAL SEED DATA (Demo Caregivers & Admin)
-- -----------------------------------------------------------------------------
INSERT INTO users (id, email, hashed_password, full_name, phone, role, is_verified, city, full_address, latitude, longitude)
VALUES 
('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11', 'admin@homeease.lk', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQOEg61z2Z2yNf.f/3JtC', 'HomeEase Admin', '+94771234567', 'ADMIN', TRUE, 'Colombo', 'Main Street, Colombo 01', 6.9271, 79.8612),
('b0eebc99-9c0b-4ef8-bb6d-6bb9bd380a22', 'sanduni@homeease.lk', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQOEg61z2Z2yNf.f/3JtC', 'Sanduni Fernando', '+94772345678', 'SERVICE_PROVIDER', TRUE, 'Colombo 03', 'R. A. De Mel Mawatha, Colombo 03', 6.9110, 79.8547),
('c0eebc99-9c0b-4ef8-bb6d-6bb9bd380a33', 'anoma@homeease.lk', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQOEg61z2Z2yNf.f/3JtC', 'Dr. Anoma Jayasinghe', '+94773456789', 'CAREGIVER', TRUE, 'Nugegoda', 'High Level Road, Nugegoda', 6.8742, 79.8970)
ON CONFLICT (email) DO NOTHING;

INSERT INTO provider_profiles (id, user_id, role_title, category, bio, experience_years, hourly_rate, rating, reviews_count, is_available, verification_status, tags, avatar_icon)
VALUES
('d0eebc99-9c0b-4ef8-bb6d-6bb9bd380a44', 'b0eebc99-9c0b-4ef8-bb6d-6bb9bd380a22', 'Senior Home Cleaning Specialist', 'Home Cleaning', 'Expert in residential eco-cleaning.', 7, 'LKR 3,500/session', 4.9, 142, TRUE, 'VERIFIED', ARRAY['Verified', 'Dusting & Mopping', 'Housekeeping'], 'cleaning_services_rounded'),
('e0eebc99-9c0b-4ef8-bb6d-6bb9bd380a55', 'c0eebc99-9c0b-4ef8-bb6d-6bb9bd380a33', 'Deep Cleaning & Sanitization Expert', 'Deep Cleaning', 'Certified healthcare & deep cleaning specialist.', 12, 'LKR 7,500/session', 5.0, 98, TRUE, 'VERIFIED', ARRAY['Stain Removal', 'Sanitization', 'Heavy Duty'], 'sanitizer_rounded')
ON CONFLICT DO NOTHING;

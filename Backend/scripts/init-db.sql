-- Initialize PostgreSQL database for HomeEase

-- Create extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- Create schemas
CREATE SCHEMA IF NOT EXISTS homeease;

-- Set default privileges
ALTER DEFAULT PRIVILEGES IN SCHEMA homeease
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO homeease;
ALTER DEFAULT PRIVILEGES IN SCHEMA homeease
    GRANT USAGE ON SEQUENCES TO homeease;
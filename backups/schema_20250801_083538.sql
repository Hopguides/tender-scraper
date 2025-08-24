-- BidHunter Database Schema
-- Generated: 2025-08-01T08:35:38.693961
-- From: Supabase production database

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "vector";

-- Table: tenders
CREATE TABLE IF NOT EXISTS tenders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    authority_id UUID REFERENCES authorities(id),
    external_id UUID,
    source_url VARCHAR(255),
    title VARCHAR(255),
    publication_date TIMESTAMPTZ,
    deadline VARCHAR(255),
    value_estimate DECIMAL(15,2),
    currency VARCHAR(255),
    raw_data JSONB,
    embedding VECTOR(1536),
    embedding_model_name TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    solicitation_number VARCHAR(255),
    description TEXT,
    type VARCHAR(255),
    base_type VARCHAR(255),
    archive_type VARCHAR(255),
    archive_date TIMESTAMPTZ,
    active BOOLEAN,
    set_aside_code VARCHAR(255),
    set_aside_description TEXT,
    organization_codes JSONB,
    pop_state TEXT,
    pop_zip TEXT,
    point_of_contact JSONB,
    office_address TEXT
);

-- Indexes for tenders
CREATE INDEX IF NOT EXISTS idx_tenders_authority_id ON tenders(authority_id);
CREATE INDEX IF NOT EXISTS idx_tenders_publication_date ON tenders(publication_date);
CREATE INDEX IF NOT EXISTS idx_tenders_deadline ON tenders(deadline);
CREATE INDEX IF NOT EXISTS idx_tenders_external_id ON tenders(external_id);
CREATE INDEX IF NOT EXISTS idx_tenders_solicitation_number ON tenders(solicitation_number);

-- Table: authorities
CREATE TABLE IF NOT EXISTS authorities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255),
    authority_type VARCHAR(255),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    organization_code VARCHAR(255),
    parent_path_code VARCHAR(255),
    parent_path_name TEXT
);


-- Row Level Security
ALTER TABLE tenders ENABLE ROW LEVEL SECURITY;
ALTER TABLE authorities ENABLE ROW LEVEL SECURITY;

-- RLS Policies
CREATE POLICY "Enable read access for all users" ON tenders
    FOR SELECT USING (true);

CREATE POLICY "Enable read access for all users" ON authorities
    FOR SELECT USING (true);

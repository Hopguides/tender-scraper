-- BidHunter Complete Database Schema
-- Generated: 2025-08-01T08:43:17.219793
-- Based on actual data analysis

-- Required Extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "vector";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- Table: tenders
DROP TABLE IF EXISTS tenders CASCADE;
CREATE TABLE tenders (
    id UUID NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
    authority_id UUID NOT NULL REFERENCES authorities(id),
    external_id UUID NOT NULL,
    source_url VARCHAR(255) NOT NULL,
    title TEXT NOT NULL,
    publication_date TIMESTAMPTZ NOT NULL,
    deadline VARCHAR(255) NULL,
    value_estimate TEXT NULL,
    currency VARCHAR(255) NOT NULL,
    raw_data JSONB NOT NULL,
    embedding VECTOR(1536) NULL,
    embedding_model_name TEXT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    solicitation_number VARCHAR(255) NOT NULL,
    description TEXT NULL,
    type VARCHAR(255) NOT NULL,
    base_type VARCHAR(255) NOT NULL,
    archive_type TEXT NULL,
    archive_date TIMESTAMPTZ NULL,
    active BOOLEAN NOT NULL,
    set_aside_code TEXT NULL,
    set_aside_description TEXT NULL,
    organization_codes TEXT NULL,
    pop_state TEXT NULL,
    pop_zip TEXT NULL,
    point_of_contact TEXT NULL,
    office_address TEXT NULL
);

-- Indexes for tenders
CREATE INDEX idx_tenders_authority_id ON tenders(authority_id);
CREATE INDEX idx_tenders_external_id ON tenders(external_id);
CREATE INDEX idx_tenders_publication_date ON tenders(publication_date);
CREATE INDEX idx_tenders_deadline ON tenders(deadline);
CREATE INDEX idx_tenders_solicitation_number ON tenders(solicitation_number);
CREATE INDEX idx_tenders_active ON tenders(active);

-- Table: authorities
DROP TABLE IF EXISTS authorities CASCADE;
CREATE TABLE authorities (
    id UUID NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    authority_type VARCHAR(255) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    organization_code TEXT NULL,
    parent_path_code TEXT NULL,
    parent_path_name TEXT NULL
);

-- Indexes for authorities
CREATE INDEX idx_authorities_name ON authorities(name);
CREATE INDEX idx_authorities_organization_code ON authorities(organization_code);

-- Row Level Security
ALTER TABLE tenders ENABLE ROW LEVEL SECURITY;
ALTER TABLE authorities ENABLE ROW LEVEL SECURITY;
ALTER TABLE sources ENABLE ROW LEVEL SECURITY;

-- RLS Policies (Read-only for public)
CREATE POLICY "read_tenders" ON tenders
    FOR SELECT USING (true);

CREATE POLICY "read_authorities" ON authorities
    FOR SELECT USING (true);

CREATE POLICY "read_sources" ON sources
    FOR SELECT USING (true);


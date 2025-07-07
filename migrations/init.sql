-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Tabela virov razpisov
CREATE TABLE IF NOT EXISTS sources (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    base_url TEXT NOT NULL,
    api_endpoint TEXT,
    source_type TEXT CHECK (source_type IN ('sam_gov', 'ted', 'custom')),
    is_active BOOLEAN DEFAULT true,
    config JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Glavna tabela razpisov
CREATE TABLE IF NOT EXISTS tenders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_id UUID REFERENCES sources(id),
    external_id TEXT NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    publication_date TIMESTAMPTZ,
    deadline TIMESTAMPTZ,
    estimated_value DECIMAL(15,2),
    currency TEXT,
    contracting_authority TEXT,
    contact_email TEXT,
    tender_url TEXT NOT NULL,
    cpv_codes TEXT[],
    status TEXT DEFAULT 'active',
    raw_data JSONB,
    last_updated TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(source_id, external_id)
);

-- Tabela za tracking scraping-a
CREATE TABLE IF NOT EXISTS scraping_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_id UUID REFERENCES sources(id),
    started_at TIMESTAMPTZ DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    records_found INTEGER,
    records_new INTEGER,
    records_updated INTEGER,
    status TEXT CHECK (status IN ('running', 'completed', 'failed')),
    error_message TEXT
);

-- Dodaj osnovne vire
INSERT INTO sources (name, base_url, api_endpoint, source_type, config) 
VALUES 
    ('SAM.gov', 'https://sam.gov', 'https://api.sam.gov/opportunities/v2/search', 'sam_gov', '{"api_key": ""}'),
    ('TED - Tenders Electronic Daily', 'https://ted.europa.eu', 'https://publications.europa.eu/webapi/rdf/sparql', 'ted', '{}')
ON CONFLICT DO NOTHING;

-- Indexi za boljšo performanco
CREATE INDEX IF NOT EXISTS idx_tenders_source_id ON tenders(source_id);
CREATE INDEX IF NOT EXISTS idx_tenders_external_id ON tenders(external_id);
CREATE INDEX IF NOT EXISTS idx_tenders_deadline ON tenders(deadline);
CREATE INDEX IF NOT EXISTS idx_tenders_publication_date ON tenders(publication_date);
CREATE INDEX IF NOT EXISTS idx_scraping_logs_source_id ON scraping_logs(source_id);
CREATE INDEX IF NOT EXISTS idx_scraping_logs_started_at ON scraping_logs(started_at);
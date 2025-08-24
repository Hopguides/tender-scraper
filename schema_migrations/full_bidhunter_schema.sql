-- BidHunter Complete Database Schema
-- Supporting both scraper backend and main SaaS platform
-- Generated: 2025-08-01

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "vector";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- =============================================================================
-- CORE TABLES (from main platform)
-- =============================================================================

-- User companies with profiles
CREATE TABLE IF NOT EXISTS companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    industry VARCHAR(100),
    website VARCHAR(255),
    phone VARCHAR(50),
    email VARCHAR(255),
    address JSONB, -- {street, city, state, zip, country}
    size VARCHAR(50), -- 'small', 'medium', 'large', 'enterprise'
    founded_year INTEGER,
    duns_number VARCHAR(20),
    cage_code VARCHAR(10),
    certifications JSONB, -- Array of certification objects
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Granular company skills/certifications
CREATE TABLE IF NOT EXISTS company_capabilities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    capability_type VARCHAR(50) NOT NULL, -- 'service', 'product', 'certification', 'naics'
    name VARCHAR(255) NOT NULL,
    description TEXT,
    naics_code VARCHAR(10),
    proficiency_level VARCHAR(20), -- 'beginner', 'intermediate', 'expert', 'certified'
    years_experience INTEGER,
    embedding VECTOR(768), -- For AI matching
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Government contracts from SAM.gov (enhanced from scraper)
CREATE TABLE IF NOT EXISTS tenders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Basic tender info
    external_id VARCHAR(255) NOT NULL UNIQUE, -- SAM.gov notice ID
    source_url VARCHAR(500) NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    
    -- Dates and deadlines
    publication_date TIMESTAMPTZ NOT NULL,
    deadline TIMESTAMPTZ,
    archive_date TIMESTAMPTZ,
    
    -- Financial info
    value_estimate DECIMAL(15,2),
    currency VARCHAR(10) DEFAULT 'USD',
    
    -- Classification
    solicitation_number VARCHAR(100),
    type VARCHAR(100), -- 'Combined Synopsis/Solicitation', etc.
    base_type VARCHAR(100),
    archive_type VARCHAR(50),
    
    -- Government agency info (replaces authority_id)
    agency_name TEXT,
    department VARCHAR(255),
    office_address JSONB, -- {street, city, state, zip, country}
    point_of_contact JSONB, -- Array of contact objects
    
    -- Contract details
    naics_codes JSONB, -- Array of NAICS codes
    set_aside_code VARCHAR(50),
    set_aside_description TEXT,
    place_of_performance JSONB, -- Location info
    pop_state VARCHAR(10),
    pop_zip VARCHAR(20),
    
    -- Status and flags
    active BOOLEAN DEFAULT true,
    status VARCHAR(50) DEFAULT 'active', -- 'active', 'closed', 'awarded', 'cancelled'
    
    -- AI and search
    embedding VECTOR(768), -- For semantic search
    keywords TEXT[], -- Extracted keywords
    requirements_extracted JSONB, -- AI-extracted requirements
    
    -- Metadata
    raw_data JSONB, -- Original SAM.gov response
    source_system VARCHAR(50) DEFAULT 'sam.gov',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Pre-calculated AI matches between companies and tenders
CREATE TABLE IF NOT EXISTS tender_matches (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    tender_id UUID NOT NULL REFERENCES tenders(id) ON DELETE CASCADE,
    
    -- Matching scores
    similarity_score DECIMAL(4,3) NOT NULL, -- 0.000 to 1.000
    naics_match_bonus DECIMAL(3,2) DEFAULT 0.00,
    location_match_bonus DECIMAL(3,2) DEFAULT 0.00,
    set_aside_penalty DECIMAL(3,2) DEFAULT 0.00,
    final_score DECIMAL(4,3) NOT NULL,
    
    -- Match details
    matching_capabilities JSONB, -- Array of matching capability IDs
    match_reasoning TEXT, -- AI-generated explanation
    confidence_level VARCHAR(20), -- 'low', 'medium', 'high'
    
    -- Status
    status VARCHAR(20) DEFAULT 'pending', -- 'pending', 'reviewed', 'interested', 'ignored'
    user_feedback INTEGER, -- 1-5 rating from user
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    
    UNIQUE(company_id, tender_id)
);

-- User's saved search criteria
CREATE TABLE IF NOT EXISTS saved_searches (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Search parameters
    name VARCHAR(255) NOT NULL,
    description TEXT,
    keywords TEXT[],
    naics_codes VARCHAR(10)[],
    agencies TEXT[],
    states VARCHAR(10)[],
    min_value DECIMAL(15,2),
    max_value DECIMAL(15,2),
    set_aside_types VARCHAR(50)[],
    
    -- AI search
    semantic_query TEXT, -- Natural language query
    embedding VECTOR(768), -- Embedded search query
    
    -- Notification settings
    email_notifications BOOLEAN DEFAULT true,
    frequency VARCHAR(20) DEFAULT 'daily', -- 'realtime', 'daily', 'weekly'
    last_run_at TIMESTAMPTZ,
    
    -- Status
    active BOOLEAN DEFAULT true,
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Chat history with AI assistant
CREATE TABLE IF NOT EXISTS ai_conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    tender_id UUID REFERENCES tenders(id) ON DELETE SET NULL,
    
    -- Conversation details
    title VARCHAR(255),
    context_type VARCHAR(50), -- 'tender_analysis', 'capability_extraction', 'search_help'
    
    -- Messages (JSON array of message objects)
    messages JSONB NOT NULL, -- [{role: 'user'|'assistant', content: string, timestamp: ISO}]
    
    -- Metadata
    total_tokens INTEGER DEFAULT 0,
    cost_usd DECIMAL(8,4) DEFAULT 0,
    model_used VARCHAR(50),
    
    -- Status
    status VARCHAR(20) DEFAULT 'active', -- 'active', 'completed', 'archived'
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Email/in-app notifications
CREATE TABLE IF NOT EXISTS notification_queue (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Notification details
    type VARCHAR(50) NOT NULL, -- 'new_match', 'search_results', 'deadline_reminder'
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    data JSONB, -- Additional data (tender_id, match_id, etc.)
    
    -- Delivery
    channels VARCHAR(20)[] DEFAULT ARRAY['email'], -- 'email', 'push', 'in_app'
    email VARCHAR(255),
    
    -- Status
    status VARCHAR(20) DEFAULT 'pending', -- 'pending', 'sent', 'failed', 'read'
    sent_at TIMESTAMPTZ,
    read_at TIMESTAMPTZ,
    attempts INTEGER DEFAULT 0,
    last_error TEXT,
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- LEGACY TABLES (from scraper - keep for compatibility)
-- =============================================================================

-- Keep authorities table for backward compatibility with scraper
CREATE TABLE IF NOT EXISTS authorities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    authority_type VARCHAR(100) DEFAULT 'Federal',
    organization_code VARCHAR(50),
    parent_path_code VARCHAR(255),
    parent_path_name VARCHAR(500),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- INDEXES FOR PERFORMANCE
-- =============================================================================

-- Companies
CREATE INDEX IF NOT EXISTS idx_companies_name ON companies(name);
CREATE INDEX IF NOT EXISTS idx_companies_industry ON companies(industry);
CREATE INDEX IF NOT EXISTS idx_companies_size ON companies(size);

-- Company capabilities
CREATE INDEX IF NOT EXISTS idx_capabilities_company_id ON company_capabilities(company_id);
CREATE INDEX IF NOT EXISTS idx_capabilities_type ON company_capabilities(capability_type);
CREATE INDEX IF NOT EXISTS idx_capabilities_naics ON company_capabilities(naics_code);
CREATE INDEX IF NOT EXISTS idx_capabilities_embedding ON company_capabilities USING ivfflat (embedding vector_cosine_ops);

-- Tenders (enhanced)
CREATE INDEX IF NOT EXISTS idx_tenders_external_id ON tenders(external_id);
CREATE INDEX IF NOT EXISTS idx_tenders_publication_date ON tenders(publication_date);
CREATE INDEX IF NOT EXISTS idx_tenders_deadline ON tenders(deadline);
CREATE INDEX IF NOT EXISTS idx_tenders_active ON tenders(active);
CREATE INDEX IF NOT EXISTS idx_tenders_status ON tenders(status);
CREATE INDEX IF NOT EXISTS idx_tenders_agency ON tenders(agency_name);
CREATE INDEX IF NOT EXISTS idx_tenders_solicitation ON tenders(solicitation_number);
CREATE INDEX IF NOT EXISTS idx_tenders_embedding ON tenders USING ivfflat (embedding vector_cosine_ops);
CREATE INDEX IF NOT EXISTS idx_tenders_naics ON tenders USING GIN (naics_codes);
CREATE INDEX IF NOT EXISTS idx_tenders_keywords ON tenders USING GIN (keywords);

-- Tender matches
CREATE INDEX IF NOT EXISTS idx_matches_company_id ON tender_matches(company_id);
CREATE INDEX IF NOT EXISTS idx_matches_tender_id ON tender_matches(tender_id);
CREATE INDEX IF NOT EXISTS idx_matches_score ON tender_matches(final_score DESC);
CREATE INDEX IF NOT EXISTS idx_matches_status ON tender_matches(status);
CREATE INDEX IF NOT EXISTS idx_matches_created ON tender_matches(created_at DESC);

-- Saved searches
CREATE INDEX IF NOT EXISTS idx_searches_company_id ON saved_searches(company_id);
CREATE INDEX IF NOT EXISTS idx_searches_active ON saved_searches(active);
CREATE INDEX IF NOT EXISTS idx_searches_embedding ON saved_searches USING ivfflat (embedding vector_cosine_ops);

-- AI conversations
CREATE INDEX IF NOT EXISTS idx_conversations_company_id ON ai_conversations(company_id);
CREATE INDEX IF NOT EXISTS idx_conversations_tender_id ON ai_conversations(tender_id);
CREATE INDEX IF NOT EXISTS idx_conversations_status ON ai_conversations(status);

-- Notifications
CREATE INDEX IF NOT EXISTS idx_notifications_company_id ON notification_queue(company_id);
CREATE INDEX IF NOT EXISTS idx_notifications_status ON notification_queue(status);
CREATE INDEX IF NOT EXISTS idx_notifications_created ON notification_queue(created_at DESC);

-- Legacy authorities
CREATE INDEX IF NOT EXISTS idx_authorities_name ON authorities(name);
CREATE INDEX IF NOT EXISTS idx_authorities_org_code ON authorities(organization_code);

-- =============================================================================
-- ROW LEVEL SECURITY (RLS)
-- =============================================================================

-- Enable RLS on all tables
ALTER TABLE companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE company_capabilities ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenders ENABLE ROW LEVEL SECURITY;
ALTER TABLE tender_matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE saved_searches ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE notification_queue ENABLE ROW LEVEL SECURITY;
ALTER TABLE authorities ENABLE ROW LEVEL SECURITY;

-- Companies: Users can only see their own company
CREATE POLICY "Users can view own company" ON companies
    FOR SELECT USING (auth.uid()::text = id::text OR auth.role() = 'service_role');

CREATE POLICY "Users can update own company" ON companies
    FOR UPDATE USING (auth.uid()::text = id::text);

-- Company capabilities: Tied to company access
CREATE POLICY "Users can view own capabilities" ON company_capabilities
    FOR SELECT USING (
        company_id IN (SELECT id FROM companies WHERE auth.uid()::text = id::text)
        OR auth.role() = 'service_role'
    );

-- Tenders: Public read access (all users can see all tenders)
CREATE POLICY "Public read access to tenders" ON tenders
    FOR SELECT USING (true);

-- Service role can manage tenders (for scraper)
CREATE POLICY "Service role can manage tenders" ON tenders
    FOR ALL USING (auth.role() = 'service_role');

-- Tender matches: Users can only see matches for their company
CREATE POLICY "Users can view own matches" ON tender_matches
    FOR SELECT USING (
        company_id IN (SELECT id FROM companies WHERE auth.uid()::text = id::text)
        OR auth.role() = 'service_role'
    );

-- Saved searches: Users can only see their own searches
CREATE POLICY "Users can view own searches" ON saved_searches
    FOR SELECT USING (
        company_id IN (SELECT id FROM companies WHERE auth.uid()::text = id::text)
        OR auth.role() = 'service_role'
    );

-- AI conversations: Users can only see their own conversations
CREATE POLICY "Users can view own conversations" ON ai_conversations
    FOR SELECT USING (
        company_id IN (SELECT id FROM companies WHERE auth.uid()::text = id::text)
        OR auth.role() = 'service_role'
    );

-- Notifications: Users can only see their own notifications
CREATE POLICY "Users can view own notifications" ON notification_queue
    FOR SELECT USING (
        company_id IN (SELECT id FROM companies WHERE auth.uid()::text = id::text)
        OR auth.role() = 'service_role'
    );

-- Authorities: Public read access (legacy compatibility)
CREATE POLICY "Public read access to authorities" ON authorities
    FOR SELECT USING (true);

CREATE POLICY "Service role can manage authorities" ON authorities
    FOR ALL USING (auth.role() = 'service_role');

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

-- Function to update tender matches when capabilities change
CREATE OR REPLACE FUNCTION refresh_tender_matches_for_company(company_uuid UUID)
RETURNS void AS $$
BEGIN
    -- This would typically be implemented in the application layer
    -- But can be used for bulk recalculations
    RAISE NOTICE 'Refreshing matches for company %', company_uuid;
END;
$$ LANGUAGE plpgsql;

-- Function to calculate similarity score
CREATE OR REPLACE FUNCTION calculate_match_score(
    base_similarity DECIMAL,
    naics_match BOOLEAN DEFAULT FALSE,
    location_match BOOLEAN DEFAULT FALSE,
    set_aside_compatible BOOLEAN DEFAULT TRUE
)
RETURNS DECIMAL AS $$
DECLARE
    final_score DECIMAL := base_similarity;
BEGIN
    -- Apply bonuses and penalties as per business rules
    IF naics_match THEN
        final_score := final_score + 0.1;
    END IF;
    
    IF location_match THEN
        final_score := final_score + 0.1;
    END IF;
    
    IF NOT set_aside_compatible THEN
        final_score := final_score - 0.3;
    END IF;
    
    -- Ensure score is between 0 and 1
    final_score := GREATEST(0.0, LEAST(1.0, final_score));
    
    RETURN final_score;
END;
$$ LANGUAGE plpgsql;
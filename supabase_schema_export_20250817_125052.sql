-- Supabase Database Schema Export
-- Generated: 2025-08-17T12:50:52.400155
-- Project: https://iiuvcxvwzyottissoxks.supabase.co
------------------------------------------------------------

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "vector";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- Table Definitions
----------------------------------------

-- Table: tenders

CREATE TABLE IF NOT EXISTS public.tenders (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    authority_id UUID REFERENCES public.authorities(id),
    published_date TIMESTAMP WITH TIME ZONE,
    deadline TIMESTAMP WITH TIME ZONE,
    value DECIMAL,
    currency VARCHAR(3),
    country VARCHAR(2),
    location TEXT,
    tender_type VARCHAR(50),
    industry_codes TEXT[],
    naics_codes TEXT[],
    cpv_codes TEXT[],
    source VARCHAR(50),
    source_url TEXT,
    raw_data JSONB,
    embedding VECTOR(768),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    active BOOLEAN DEFAULT true,
    solicitation_number TEXT,
    type TEXT,
    base_type TEXT,
    set_aside_code TEXT,
    set_aside_description TEXT,
    archive_date TIMESTAMP WITH TIME ZONE,
    archive_type TEXT,
    organization_codes TEXT[],
    pop_state TEXT,
    pop_zip TEXT,
    point_of_contact JSONB,
    office_address JSONB
);

-- Table: authorities

CREATE TABLE IF NOT EXISTS public.authorities (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT NOT NULL,
    country VARCHAR(2),
    website TEXT,
    contact_info JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table: companies

CREATE TABLE IF NOT EXISTS public.companies (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    capabilities TEXT[],
    certifications TEXT[],
    past_performance JSONB,
    naics_codes TEXT[],
    cage_code TEXT,
    duns_number TEXT,
    sam_uei TEXT,
    website TEXT,
    contact_info JSONB,
    description_embedding VECTOR(768),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table: company_capabilities

CREATE TABLE IF NOT EXISTS public.company_capabilities (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE,
    capability_text TEXT NOT NULL,
    capability_type TEXT,
    evidence_url TEXT,
    verified BOOLEAN DEFAULT false,
    confidence_score FLOAT,
    extraction_method TEXT,
    needs_review BOOLEAN DEFAULT false,
    needs_embedding BOOLEAN DEFAULT true,
    embedding VECTOR(768),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table: tender_matches

CREATE TABLE IF NOT EXISTS public.tender_matches (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE,
    tender_id UUID REFERENCES public.tenders(id) ON DELETE CASCADE,
    match_score FLOAT,
    similarity_score FLOAT,
    match_details JSONB,
    missing_requirements TEXT[],
    status VARCHAR(50) DEFAULT 'new',
    reviewed BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(company_id, tender_id)
);

-- Table: saved_searches

CREATE TABLE IF NOT EXISTS public.saved_searches (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE,
    search_name TEXT NOT NULL,
    search_criteria JSONB,
    alert_frequency VARCHAR(50),
    last_run TIMESTAMP WITH TIME ZONE,
    active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table: ai_conversations

CREATE TABLE IF NOT EXISTS public.ai_conversations (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE,
    tender_id UUID REFERENCES public.tenders(id) ON DELETE CASCADE,
    conversation_type VARCHAR(50),
    messages JSONB,
    metadata JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table: notification_queue

CREATE TABLE IF NOT EXISTS public.notification_queue (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE,
    notification_type VARCHAR(50),
    subject TEXT,
    content TEXT,
    metadata JSONB,
    status VARCHAR(20) DEFAULT 'pending',
    scheduled_for TIMESTAMP WITH TIME ZONE,
    sent_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table: naics_codes

CREATE TABLE IF NOT EXISTS public.naics_codes (
    code VARCHAR(6) PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    parent_code VARCHAR(6),
    level INTEGER,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table: tender_requirements

CREATE TABLE IF NOT EXISTS public.tender_requirements (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    tender_id UUID REFERENCES public.tenders(id) ON DELETE CASCADE,
    requirement_type VARCHAR(50),
    requirement_text TEXT,
    is_mandatory BOOLEAN DEFAULT true,
    extracted_from TEXT,
    confidence_score FLOAT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);


-- Indexes
----------------------------------------

-- Indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_tenders_deadline ON public.tenders(deadline);
CREATE INDEX IF NOT EXISTS idx_tenders_active ON public.tenders(active);
CREATE INDEX IF NOT EXISTS idx_tenders_country ON public.tenders(country);
CREATE INDEX IF NOT EXISTS idx_tenders_naics ON public.tenders USING GIN(naics_codes);
CREATE INDEX IF NOT EXISTS idx_tenders_embedding ON public.tenders USING ivfflat(embedding vector_cosine_ops);

CREATE INDEX IF NOT EXISTS idx_companies_naics ON public.companies USING GIN(naics_codes);
CREATE INDEX IF NOT EXISTS idx_companies_embedding ON public.companies USING ivfflat(description_embedding vector_cosine_ops);

CREATE INDEX IF NOT EXISTS idx_capabilities_company ON public.company_capabilities(company_id);
CREATE INDEX IF NOT EXISTS idx_capabilities_embedding ON public.company_capabilities USING ivfflat(embedding vector_cosine_ops);
CREATE INDEX IF NOT EXISTS idx_capabilities_needs_embedding ON public.company_capabilities(needs_embedding);

CREATE INDEX IF NOT EXISTS idx_matches_company ON public.tender_matches(company_id);
CREATE INDEX IF NOT EXISTS idx_matches_tender ON public.tender_matches(tender_id);
CREATE INDEX IF NOT EXISTS idx_matches_score ON public.tender_matches(match_score DESC);

CREATE INDEX IF NOT EXISTS idx_notifications_status ON public.notification_queue(status);
CREATE INDEX IF NOT EXISTS idx_notifications_scheduled ON public.notification_queue(scheduled_for);


-- Row Level Security Policies
----------------------------------------

-- Row Level Security Policies

-- Enable RLS on all tables
ALTER TABLE public.tenders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.authorities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.company_capabilities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tender_matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_searches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_queue ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.naics_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tender_requirements ENABLE ROW LEVEL SECURITY;

-- Service role bypass (already implemented)
CREATE POLICY "Service role bypass" ON public.tenders
    FOR ALL TO service_role USING (true) WITH CHECK (true);
    
CREATE POLICY "Service role bypass" ON public.companies
    FOR ALL TO service_role USING (true) WITH CHECK (true);
    
CREATE POLICY "Service role bypass" ON public.company_capabilities
    FOR ALL TO service_role USING (true) WITH CHECK (true);

-- Public read access for certain tables
CREATE POLICY "Public read access" ON public.tenders
    FOR SELECT TO anon, authenticated USING (active = true);
    
CREATE POLICY "Public read access" ON public.authorities
    FOR SELECT TO anon, authenticated USING (true);
    
CREATE POLICY "Public read access" ON public.naics_codes
    FOR SELECT TO anon, authenticated USING (true);


-- Functions
----------------------------------------

-- Custom Functions

-- Function to calculate cosine similarity
CREATE OR REPLACE FUNCTION cosine_similarity(a vector, b vector)
RETURNS float
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN 1 - (a <=> b);
END;
$$;

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function to find similar tenders
CREATE OR REPLACE FUNCTION find_similar_tenders(
    query_embedding vector,
    limit_count integer DEFAULT 10,
    threshold float DEFAULT 0.5
)
RETURNS TABLE(
    tender_id uuid,
    title text,
    similarity_score float
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        t.id as tender_id,
        t.title,
        1 - (t.embedding <=> query_embedding) as similarity_score
    FROM public.tenders t
    WHERE t.embedding IS NOT NULL
    AND t.active = true
    AND 1 - (t.embedding <=> query_embedding) > threshold
    ORDER BY t.embedding <=> query_embedding
    LIMIT limit_count;
END;
$$ LANGUAGE plpgsql;


-- Triggers
----------------------------------------

-- Triggers

-- Update timestamp triggers
CREATE TRIGGER update_tenders_updated_at 
    BEFORE UPDATE ON public.tenders 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_companies_updated_at 
    BEFORE UPDATE ON public.companies 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_capabilities_updated_at 
    BEFORE UPDATE ON public.company_capabilities 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_matches_updated_at 
    BEFORE UPDATE ON public.tender_matches 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_authorities_updated_at 
    BEFORE UPDATE ON public.authorities 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_saved_searches_updated_at 
    BEFORE UPDATE ON public.saved_searches 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_conversations_updated_at 
    BEFORE UPDATE ON public.ai_conversations 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_requirements_updated_at 
    BEFORE UPDATE ON public.tender_requirements 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();


-- Sample Data (Optional)
----------------------------------------
-- Uncomment below to insert sample data

/*
-- Insert sample NAICS codes
INSERT INTO public.naics_codes (code, title, description, level) VALUES
('236220', 'Commercial and Institutional Building Construction', 'Construction of commercial buildings', 5),
('541330', 'Engineering Services', 'Professional engineering services', 5),
('562910', 'Remediation Services', 'Environmental remediation services', 5);
*/

# BidHunter Database Schema & SQL Logic

## 🗄️ DATABASE OVERVIEW

**8 Core Tables** with vector embeddings for AI matching:
- `tenders` - Government contracts (SAM.gov, TED, Florida portals)
- `companies` - User business profiles  
- `company_capabilities` - Granular skills/certifications with embeddings
- `tender_matches` - AI-calculated compatibility scores
- `saved_searches` - User search criteria with semantic queries
- `ai_conversations` - Chat history with AI assistant
- `notification_queue` - Email/push notifications
- `authorities` - Government agencies (legacy compatibility)

## 📊 TABLE SCHEMAS

### `tenders` - Government Contracts
```sql
CREATE TABLE tenders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Core tender info
    external_id VARCHAR(255) UNIQUE NOT NULL, -- SAM.gov notice ID
    source_url VARCHAR(500) NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    
    -- Dates
    publication_date TIMESTAMPTZ NOT NULL,
    deadline TIMESTAMPTZ,
    archive_date TIMESTAMPTZ,
    
    -- Financial
    value_estimate DECIMAL(15,2),
    currency VARCHAR(10) DEFAULT 'USD',
    
    -- Classification
    solicitation_number VARCHAR(100),
    type VARCHAR(100), -- 'Combined Synopsis/Solicitation'
    base_type VARCHAR(100),
    
    -- Agency info
    agency_name TEXT,
    department VARCHAR(255),
    office_address JSONB, -- {street, city, state, zip}
    point_of_contact JSONB, -- Array of contact objects
    
    -- Contract details
    naics_codes JSONB, -- Array of NAICS codes
    set_aside_code VARCHAR(50),
    place_of_performance JSONB,
    pop_state VARCHAR(10),
    pop_zip VARCHAR(20),
    
    -- Status
    active BOOLEAN DEFAULT true,
    status VARCHAR(50) DEFAULT 'active',
    
    -- AI matching
    embedding VECTOR(768), -- Gemini embeddings
    keywords TEXT[],
    requirements_extracted JSONB,
    
    -- Metadata  
    raw_data JSONB, -- Original API response
    source_system VARCHAR(50) DEFAULT 'sam.gov',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
```

### `companies` - Business Profiles
```sql
CREATE TABLE companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    industry VARCHAR(100),
    website VARCHAR(255),
    phone VARCHAR(50),
    email VARCHAR(255),
    address JSONB, -- {street, city, state, zip, country}
    size VARCHAR(50), -- 'small', 'medium', 'large'
    founded_year INTEGER,
    duns_number VARCHAR(20),
    cage_code VARCHAR(10),
    certifications JSONB, -- Array of certification objects
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
```

### `company_capabilities` - Skills & Certifications
```sql
CREATE TABLE company_capabilities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    capability_type VARCHAR(50) NOT NULL, -- 'service', 'product', 'certification'
    name VARCHAR(255) NOT NULL,
    description TEXT,
    naics_code VARCHAR(10),
    proficiency_level VARCHAR(20), -- 'beginner', 'intermediate', 'expert'
    years_experience INTEGER,
    embedding VECTOR(768), -- For AI matching
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
```

### `tender_matches` - AI Scoring Results
```sql
CREATE TABLE tender_matches (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    tender_id UUID NOT NULL REFERENCES tenders(id) ON DELETE CASCADE,
    
    -- Scoring components
    similarity_score DECIMAL(4,3) NOT NULL, -- 0.000 to 1.000
    naics_match_bonus DECIMAL(3,2) DEFAULT 0.00,
    location_match_bonus DECIMAL(3,2) DEFAULT 0.00,
    set_aside_penalty DECIMAL(3,2) DEFAULT 0.00,
    final_score DECIMAL(4,3) NOT NULL,
    
    -- Match analysis
    matching_capabilities JSONB, -- Array of capability IDs
    match_reasoning TEXT, -- AI explanation
    confidence_level VARCHAR(20), -- 'low', 'medium', 'high'
    
    -- User interaction
    status VARCHAR(20) DEFAULT 'pending', -- 'reviewed', 'interested', 'ignored'
    user_feedback INTEGER, -- 1-5 rating
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(company_id, tender_id)
);
```

## 🚀 PERFORMANCE OPTIMIZATIONS

### Vector Indexes (ivfflat)
```sql
-- Semantic search on tender descriptions
CREATE INDEX idx_tenders_embedding ON tenders USING ivfflat (embedding vector_cosine_ops);

-- Company capability matching
CREATE INDEX idx_capabilities_embedding ON company_capabilities USING ivfflat (embedding vector_cosine_ops);

-- Saved search queries
CREATE INDEX idx_searches_embedding ON saved_searches USING ivfflat (embedding vector_cosine_ops);
```

### GIN Indexes (JSON Arrays)
```sql
-- NAICS code lookups
CREATE INDEX idx_tenders_naics ON tenders USING GIN (naics_codes);

-- Keyword searches
CREATE INDEX idx_tenders_keywords ON tenders USING GIN (keywords);
```

### Composite Indexes
```sql
-- Active tender queries
CREATE INDEX idx_tenders_active_deadline ON tenders(active, deadline) WHERE active = true;

-- Company match scores
CREATE INDEX idx_matches_score ON tender_matches(company_id, final_score DESC);

-- Recent notifications
CREATE INDEX idx_notifications_recent ON notification_queue(company_id, created_at DESC);
```

## 🤖 AI MATCHING LOGIC

### Cosine Similarity Search
```sql
-- Find similar tenders using vector embeddings
SELECT t.id, t.title, t.deadline,
       1 - (t.embedding <=> $1::vector) as similarity_score
FROM tenders t 
WHERE t.active = true 
  AND t.deadline > NOW()
ORDER BY t.embedding <=> $1::vector
LIMIT 20;
```

### Match Score Calculation
```sql
-- Helper function for scoring business logic
CREATE OR REPLACE FUNCTION calculate_match_score(
    base_similarity DECIMAL,
    naics_match BOOLEAN DEFAULT FALSE,
    location_match BOOLEAN DEFAULT FALSE,
    set_aside_compatible BOOLEAN DEFAULT TRUE
) RETURNS DECIMAL AS $$
DECLARE
    final_score DECIMAL := base_similarity;
BEGIN
    -- Apply business rule bonuses/penalties
    IF naics_match THEN final_score := final_score + 0.1; END IF;
    IF location_match THEN final_score := final_score + 0.1; END IF;
    IF NOT set_aside_compatible THEN final_score := final_score - 0.3; END IF;
    
    RETURN GREATEST(0.0, LEAST(1.0, final_score));
END;
$$ LANGUAGE plpgsql;
```

### Bulk Match Generation
```sql
-- Generate matches for all company capabilities vs all active tenders
WITH capability_matches AS (
  SELECT 
    cc.company_id,
    t.id as tender_id,
    1 - (cc.embedding <=> t.embedding) as base_similarity,
    -- NAICS bonus check
    CASE WHEN cc.naics_code = ANY(
      SELECT jsonb_array_elements_text(t.naics_codes)
    ) THEN true ELSE false END as naics_match
  FROM company_capabilities cc
  CROSS JOIN tenders t
  WHERE t.active = true 
    AND t.deadline > NOW()
    AND cc.embedding IS NOT NULL 
    AND t.embedding IS NOT NULL
)
INSERT INTO tender_matches (company_id, tender_id, similarity_score, final_score, created_at)
SELECT 
  company_id,
  tender_id, 
  base_similarity,
  calculate_match_score(base_similarity, naics_match),
  NOW()
FROM capability_matches
WHERE base_similarity > 0.3  -- Only save meaningful matches
ON CONFLICT (company_id, tender_id) DO UPDATE SET
  similarity_score = EXCLUDED.similarity_score,
  final_score = EXCLUDED.final_score,
  updated_at = NOW();
```

## 🔐 ROW LEVEL SECURITY (RLS)

### Multi-tenant Access Control
```sql
-- Companies: Users only see their own company
CREATE POLICY "Users can view own company" ON companies
FOR SELECT USING (auth.uid()::text = id::text OR auth.role() = 'service_role');

-- Capabilities: Tied to company ownership
CREATE POLICY "Users can view own capabilities" ON company_capabilities
FOR SELECT USING (
    company_id IN (SELECT id FROM companies WHERE auth.uid()::text = id::text)
    OR auth.role() = 'service_role'
);

-- Tenders: Public read access (all users see all tenders)
CREATE POLICY "Public read access to tenders" ON tenders
FOR SELECT USING (true);

-- Matches: Company-specific access
CREATE POLICY "Users can view own matches" ON tender_matches
FOR SELECT USING (
    company_id IN (SELECT id FROM companies WHERE auth.uid()::text = id::text)
    OR auth.role() = 'service_role'
);
```

## 📊 COMMON QUERY PATTERNS

### Get Top Matches for Company
```sql
SELECT 
    t.title,
    t.agency_name,
    t.deadline,
    tm.final_score,
    tm.confidence_level,
    tm.match_reasoning
FROM tender_matches tm
JOIN tenders t ON tm.tender_id = t.id
WHERE tm.company_id = $1
  AND t.active = true
  AND t.deadline > NOW()
ORDER BY tm.final_score DESC
LIMIT 10;
```

### Search Tenders with Semantic Query
```sql
SELECT 
    t.id,
    t.title,
    t.agency_name,
    t.deadline,
    1 - (t.embedding <=> $1::vector) as relevance_score
FROM tenders t
WHERE t.active = true
  AND t.deadline > NOW()
  AND ($2::text IS NULL OR t.agency_name ILIKE '%' || $2 || '%')
  AND ($3::jsonb IS NULL OR t.naics_codes ?| ARRAY(SELECT jsonb_array_elements_text($3)))
ORDER BY t.embedding <=> $1::vector
LIMIT 20;
```

### Bulk Capability Extraction Results
```sql
-- Insert AI-extracted capabilities from company descriptions
INSERT INTO company_capabilities (
    company_id, 
    capability_type, 
    name, 
    description,
    naics_code,
    proficiency_level,
    created_at
) 
SELECT 
    $1::uuid,
    capability->>'type',
    capability->>'name',
    capability->>'description',
    capability->>'naics_code',
    'expert',
    NOW()
FROM jsonb_array_elements($2::jsonb) as capability;
```

## ⚡ EDGE FUNCTION INTEGRATION

### Database Client Setup
```typescript
// In Edge Functions - use service role for full access
const supabase = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, // Full permissions
  { auth: { persistSession: false } }
)
```

### Bulk Tender Insert Pattern
```typescript
// Efficient batch processing for scraped tenders
const tenderBatch = scrapedData.map(tender => ({
  external_id: tender.noticeId,
  title: tender.title,
  description: tender.description,
  source_url: tender.uiLink,
  publication_date: tender.postedDate,
  deadline: tender.responseDeadLine,
  agency_name: tender.fullParentPathName,
  naics_codes: tender.naicsCode ? [tender.naicsCode] : [],
  raw_data: tender,
  active: true,
  created_at: new Date().toISOString()
}))

const { data, error } = await supabase
  .from('tenders')
  .upsert(tenderBatch, { 
    onConflict: 'external_id',
    ignoreDuplicates: false 
  })
  .select('id, title')
```

### Vector Embedding Generation
```typescript
// Generate embeddings for new tenders
async function generateTenderEmbeddings() {
  const { data: tenders } = await supabase
    .from('tenders')
    .select('id, title, description')
    .is('embedding', null)
    .limit(10)

  for (const tender of tenders) {
    const embedding = await generateGeminiEmbedding(
      `${tender.title} ${tender.description}`.slice(0, 1000)
    )
    
    await supabase
      .from('tenders')
      .update({ embedding, updated_at: new Date().toISOString() })
      .eq('id', tender.id)
  }
}
```

## 📈 MONITORING & ANALYTICS

### Performance Metrics
```sql
-- Tender processing stats
SELECT 
  DATE(created_at) as date,
  source_system,
  COUNT(*) as tender_count,
  COUNT(*) FILTER (WHERE embedding IS NOT NULL) as with_embeddings
FROM tenders 
WHERE created_at > NOW() - INTERVAL '30 days'
GROUP BY DATE(created_at), source_system
ORDER BY date DESC;

-- Match quality analysis  
SELECT 
  ROUND(final_score, 1) as score_range,
  COUNT(*) as match_count,
  AVG(CASE WHEN user_feedback IS NOT NULL THEN user_feedback END) as avg_user_rating
FROM tender_matches
GROUP BY ROUND(final_score, 1)
ORDER BY score_range DESC;
```

### Database Health Check
```sql
-- Table sizes and index usage
SELECT 
  schemaname,
  tablename,
  pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as size,
  pg_stat_get_numscans(c.oid) as index_scans
FROM pg_tables pt
JOIN pg_class c ON c.relname = pt.tablename
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;
```

---

## 🛠️ EDGE FUNCTION PATTERNS

All data processing should happen in TypeScript Edge Functions with direct SQL integration:

- **Scraping Functions**: Firecrawl → SQL batch insert → embedding generation
- **AI Analysis**: Vector similarity search → match scoring → notification queue  
- **User Interactions**: Real-time match updates → conversation logging → search history

For detailed Firecrawl integration patterns, see `FIRECRAWL.md`.
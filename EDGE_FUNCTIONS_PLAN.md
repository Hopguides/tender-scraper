# Edge Functions Architecture Plan

## 🎯 OVERVIEW

Complete TypeScript Edge Functions architecture aligned with SQL schema and Firecrawl v2 integration.

## 📁 FUNCTIONS STRUCTURE

```
supabase/functions/
├── scrape-sam-gov/          # Federal contracts scraping
├── scrape-florida-portals/  # Florida state/local (UPGRADED ✅)
├── scrape-ted-eu/           # European tenders
├── generate-embeddings/     # Gemini vector generation
├── calculate-matches/       # AI similarity scoring
├── extract-capabilities/    # Company skill extraction
├── process-documents/       # PDF/RFP processing
└── send-notifications/      # Alert system

shared/
├── config.ts               # Shared configuration
├── database.ts            # Supabase client setup
├── firecrawl.ts          # Firecrawl v2 utilities
└── ai.ts                 # OpenRouter/Gemini helpers
```

## 🔧 CORE FUNCTIONS

### 1. scrape-sam-gov
```typescript
// Federal contract scraping with SAM.gov API + Firecrawl enrichment
interface RequestBody {
  limit?: number
  naics_codes?: string[]
  set_aside_types?: string[]
  states?: string[]
}

// Workflow:
1. Query SAM.gov API for opportunities
2. Use Firecrawl extract to get detailed descriptions
3. Batch upsert to tenders table with external_id conflict handling
4. Return scraped count and new tender IDs
```

### 2. generate-embeddings  
```typescript
// Vector generation for semantic search
interface RequestBody {
  target: 'tenders' | 'capabilities' | 'searches'
  limit?: number
  force_regenerate?: boolean
}

// Workflow:
1. Query records without embeddings
2. Generate Gemini text-embedding-004 vectors (768 dims)
3. Batch update with embeddings
4. Calculate initial match scores
```

### 3. calculate-matches
```typescript
// AI-powered tender matching
interface RequestBody {
  company_id: string
  threshold?: number // Min similarity (default 0.3)
  recalculate?: boolean
}

// Workflow:
1. Get company capabilities with embeddings
2. Vector similarity search against active tenders
3. Apply business rules (NAICS bonus, location bonus, set-aside penalty)
4. Bulk upsert to tender_matches table
5. Queue notifications for high matches (>0.7)
```

### 4. extract-capabilities
```typescript
// AI extraction from company descriptions
interface RequestBody {
  company_id: string
  description?: string
  documents?: string[] // URLs to analyze
}

// Workflow:
1. Use Firecrawl extract for document analysis
2. OpenRouter AI to identify capabilities
3. Categorize: service, product, certification, naics
4. Insert to company_capabilities table
5. Flag for embedding generation
```

### 5. process-documents
```typescript
// RFP/PDF analysis and knowledge extraction
interface RequestBody {
  tender_id: string
  document_urls: string[]
}

// Workflow:
1. Firecrawl extract with PDF support
2. Extract requirements, evaluation criteria, key dates
3. Update tender requirements_extracted field
4. Recalculate matches with enhanced data
```

## 🗄️ DATABASE INTEGRATION PATTERNS

### Batch Processing
```typescript
// Efficient bulk operations
const batchUpsert = async (tenders: TenderData[]) => {
  const batch = tenders.map(t => ({
    external_id: t.noticeId,
    title: t.title,
    description: t.description,
    agency_name: t.agency,
    naics_codes: t.naicsCodes,
    deadline: t.responseDeadline,
    raw_data: t,
    source_system: 'sam.gov',
    active: true,
    created_at: new Date().toISOString()
  }))

  return await supabase
    .from('tenders')
    .upsert(batch, { 
      onConflict: 'external_id',
      ignoreDuplicates: false 
    })
    .select('id, external_id')
}
```

### Vector Search
```typescript
// Semantic similarity queries
const findSimilarTenders = async (embedding: number[], limit = 20) => {
  const { data } = await supabase.rpc('search_tenders', {
    query_embedding: embedding,
    match_threshold: 0.3,
    match_count: limit
  })
  return data
}
```

### Performance Optimizations
```typescript
// Connection pooling and caching
const supabase = createClient(url, key, {
  auth: { persistSession: false },
  db: { schema: 'public' },
  global: { 
    headers: { 'x-connection-pool': 'edge-functions' }
  }
})

// Use database functions for complex operations
const { data } = await supabase.rpc('calculate_match_score', {
  base_similarity: 0.65,
  naics_match: true,
  location_match: false
})
```

## 🚀 DEPLOYMENT SEQUENCE

### Phase 1: Core Scraping (Week 1)
1. Deploy upgraded scrape-florida-portals ✅
2. Create scrape-sam-gov with batch processing
3. Implement scrape-ted-eu for European tenders
4. Test data flow and external_id deduplication

### Phase 2: AI Processing (Week 2)
1. Deploy generate-embeddings function
2. Implement calculate-matches with scoring logic
3. Create extract-capabilities for companies
4. Test vector search performance

### Phase 3: Enhancement (Week 3)
1. Add process-documents for RFP analysis
2. Implement send-notifications system
3. Create monitoring dashboard
4. Performance optimization

## 📊 MONITORING & METRICS

### Health Checks
```typescript
// Function health endpoint
if (req.url.includes('/health')) {
  const dbCheck = await supabase.from('tenders').select('count').single()
  return new Response(JSON.stringify({
    status: 'healthy',
    database: dbCheck.error ? 'error' : 'connected',
    timestamp: new Date().toISOString()
  }))
}
```

### Performance Tracking
```sql
-- Monitor function performance
INSERT INTO function_metrics (
  function_name,
  execution_time_ms,
  records_processed,
  errors,
  timestamp
) VALUES ($1, $2, $3, $4, NOW());
```

## 🔐 SECURITY CONSIDERATIONS

1. **Service Role Keys**: Only in Edge Functions, never exposed
2. **Rate Limiting**: Implement per-source throttling
3. **Input Validation**: Sanitize all user inputs
4. **Error Handling**: Never expose internal errors
5. **CORS**: Restrict to allowed origins

## 🛠️ SHARED UTILITIES

### shared/firecrawl.ts
```typescript
export const firecrawlExtract = async (urls: string[], schema: any) => {
  return fetch('https://api.firecrawl.dev/v2/extract', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${FIRECRAWL_API_KEY}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({
      urls,
      schema,
      waitFor: 5000,
      timeout: 30000
    })
  })
}
```

### shared/database.ts
```typescript
export const getSupabaseClient = () => {
  return createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    { auth: { persistSession: false } }
  )
}
```

## 📝 ENVIRONMENT VARIABLES

Required in Supabase Dashboard:
```
SUPABASE_URL
SUPABASE_SERVICE_ROLE_KEY
FIRECRAWL_API_KEY
OPENROUTER_API_KEY
GEMINI_API_KEY
SAM_GOV_API_KEY
```

## 🎯 SUCCESS CRITERIA

1. **Scraping**: 100+ tenders/day from multiple sources
2. **Matching**: <500ms per company match calculation
3. **Accuracy**: >80% relevant matches in top 10
4. **Uptime**: 99.9% availability
5. **Cost**: <$100/month for all API calls

---

**Next Steps:**
1. Implement scrape-sam-gov function
2. Create shared utilities module
3. Deploy generate-embeddings function
4. Set up monitoring dashboard
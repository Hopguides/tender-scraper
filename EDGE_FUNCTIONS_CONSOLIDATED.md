# 🔥 KONSOLIDIRANI EDGE FUNCTIONS NAČRT

## KRITIKA ORIGINALNEGA NAČRTA

**Glavne napake:**
1. **Preveč funkcij** - 8+ funkcij za preproste naloge
2. **Podvajanje kode** - scraping logika ponovljena 3x
3. **Slaba kohezija** - vsaka funkcija naredi premalo
4. **Drag maintenance** - vsaka funkcija potrebuje svoj deploy, env vars, testing
5. **Neoptimalno za Supabase** - vsak klic je nov cold start

## ✅ NOV PRISTOP: 3 POWER WORKERS

```
supabase/functions/
├── data-pipeline/       # VSE scraping & enrichment
├── ai-processor/        # VSE AI operacije  
└── api-gateway/         # Edina vstopna točka za frontend
```

## 1️⃣ data-pipeline - GLAVNI SCRAPER

**Združuje:**
- scrape-sam-gov
- scrape-florida-portals ✅
- scrape-ted-eu
- enhance-tenders-with-firecrawl
- process-raw-tenders

```typescript
interface Request {
  operation: 'scrape' | 'enrich' | 'process'
  source?: 'sam-gov' | 'florida' | 'ted' | 'all'
  limit?: number
  options?: {
    force_refresh?: boolean
    include_documents?: boolean
  }
}

serve(async (req) => {
  const { operation, source, limit = 10 } = await req.json()
  
  switch(operation) {
    case 'scrape':
      return await scrapeSource(source) // Firecrawl v2 extract
    case 'enrich':
      return await enrichExisting() // Add missing data
    case 'process':
      return await processRawData() // Parse stored JSONs
  }
})

// SINGLE scraping logic za vse sources
async function scrapeSource(source: string) {
  const config = SCRAPING_CONFIGS[source] // URL, schema, prompts
  
  // Firecrawl v2 structured extraction
  const { data } = await firecrawl.extract({
    urls: config.urls,
    schema: TENDER_SCHEMA, // Isti schema za vse!
    prompt: config.prompt
  })
  
  // Batch insert z dedup
  return await supabase
    .from('tenders')
    .upsert(data.map(formatTender), {
      onConflict: 'external_id'
    })
}
```

## 2️⃣ ai-processor - AI BRAIN

**Združuje:**
- generate-embeddings
- extract-capabilities  
- calculate-matches
- process-documents

```typescript
interface Request {
  task: 'embed' | 'extract' | 'match' | 'analyze'
  target: 'tenders' | 'companies' | 'capabilities'
  ids?: string[]
  options?: {
    model?: string
    force?: boolean
  }
}

serve(async (req) => {
  const { task, target, ids } = await req.json()
  
  // Bulk fetch data
  const records = await fetchRecords(target, ids)
  
  switch(task) {
    case 'embed':
      // Gemini batch embeddings
      const embeddings = await generateBatchEmbeddings(records)
      return await updateEmbeddings(target, embeddings)
      
    case 'extract':
      // OpenRouter extraction
      const capabilities = await extractWithAI(records)
      return await saveCapabilities(capabilities)
      
    case 'match':
      // Vector similarity + business rules
      return await calculateMatches(records)
      
    case 'analyze':
      // Document analysis
      return await analyzeDocuments(records)
  }
})

// OPTIMIZACIJA: Batch processing
async function generateBatchEmbeddings(records: any[]) {
  // Process v chunks od 10
  const chunks = chunkArray(records, 10)
  const results = []
  
  for (const chunk of chunks) {
    const promises = chunk.map(r => 
      gemini.embed(r.text)
    )
    results.push(...await Promise.all(promises))
  }
  
  return results
}
```

## 3️⃣ api-gateway - FRONTEND INTERFACE

**Nova funkcija - edina točka za frontend**

```typescript
interface Request {
  action: string
  payload: any
  auth: {
    company_id?: string
    user_id?: string
  }
}

serve(async (req) => {
  // Auth check
  const user = await verifyAuth(req)
  if (!user) return unauthorized()
  
  const { action, payload } = await req.json()
  
  // Smart routing
  switch(action) {
    // Direct DB queries
    case 'get-tenders':
    case 'get-matches':
    case 'get-company':
      return await handleQuery(action, payload, user)
      
    // Trigger workers
    case 'refresh-matches':
      await invokeFunction('ai-processor', {
        task: 'match',
        target: 'companies',
        ids: [user.company_id]
      })
      return success('Processing started')
      
    // Complex operations
    case 'analyze-tender':
      const tender = await getTender(payload.tender_id)
      const analysis = await invokeFunction('ai-processor', {
        task: 'analyze',
        target: 'tenders',
        ids: [tender.id]
      })
      return json(analysis)
  }
})
```

## 🚀 ZAKAJ JE TO BOLJŠE

### 1. **Manj Cold Starts**
- 3 funkcije namesto 8+
- Boljši cache hit rate
- Hitrejši response times

### 2. **Enostavnejše Vzdrževanje**
```bash
# Prej: 8 deployments
supabase functions deploy scrape-sam-gov
supabase functions deploy scrape-florida
supabase functions deploy generate-embeddings
# ... še 5x

# Sedaj: 3 deployments  
supabase functions deploy data-pipeline
supabase functions deploy ai-processor
supabase functions deploy api-gateway
```

### 3. **Shared Logic**
```typescript
// shared/config.ts
export const SCRAPING_CONFIGS = {
  'sam-gov': {
    urls: ['https://api.sam.gov/...'],
    schema: TENDER_SCHEMA,
    rateLimit: 100
  },
  'florida': {
    urls: FLORIDA_SOURCES.map(s => s.url),
    schema: TENDER_SCHEMA,
    rateLimit: 10
  }
}

// shared/schemas.ts
export const TENDER_SCHEMA = {
  type: 'object',
  properties: {
    title: { type: 'string' },
    description: { type: 'string' },
    deadline: { type: 'string' },
    agency: { type: 'string' },
    // ... isti schema za vse!
  }
}
```

### 4. **Better Error Handling**
```typescript
// Centralized error handling
async function withErrorHandling(fn: Function) {
  try {
    return await fn()
  } catch (error) {
    await logError(error)
    await notifyAdmin(error)
    return errorResponse(error)
  }
}
```

### 5. **Monitoring & Metrics**
```typescript
// Single point za metrics
async function trackMetric(metric: string, value: number) {
  await supabase
    .from('function_metrics')
    .insert({
      function: currentFunction,
      metric,
      value,
      timestamp: new Date()
    })
}
```

## 📊 MIGRATION PLAN

### Week 1: Core Consolidation
```bash
# 1. Merge scraping functions
cp scrape-florida-portals/* data-pipeline/
# Add sam-gov logic
# Add ted-eu logic

# 2. Test unified scraper
supabase functions serve data-pipeline
```

### Week 2: AI Consolidation  
```bash
# 1. Create ai-processor
mkdir ai-processor
# Merge embedding + extraction logic

# 2. Optimize batch processing
# Add connection pooling
```

### Week 3: Gateway & Cleanup
```bash
# 1. Create api-gateway
# 2. Update frontend calls
# 3. Delete old functions
rm -rf generate-embeddings extract-capabilities
```

## ⚡ PERFORMANCE GAINS

**Prej (8 funkcij):**
- 8 cold starts
- 8x env var management  
- 8x deploy time
- Complex frontend logic

**Sedaj (3 funkcije):**
- 3 cold starts
- Centralized config
- 3x faster deploy
- Simple frontend: samo `api-gateway`

## 🎯 KONČNI REZULTAT

```typescript
// Frontend - SUPER simple
const result = await supabase.functions.invoke('api-gateway', {
  body: {
    action: 'get-matches',
    payload: { limit: 10 }
  }
})

// Cron jobs - Clear responsibility
0 */6 * * * -> data-pipeline { operation: 'scrape', source: 'all' }
0 */2 * * * -> ai-processor { task: 'embed', target: 'tenders' }

// Backend - Modular workers
data-pipeline: Scraping & data ingestion
ai-processor: AI operations & matching
api-gateway: Frontend interface & auth
```

## ❌ KAJ ZAVRŽEMO

1. **process-tender-docs** - Firecrawl to že dela
2. **firecrawl** - Preveč generično, integriramo v data-pipeline
3. **enrich-tender-descriptions** - Del data-pipeline
4. **tender-matches** - Del ai-processor

## ✅ AKCIJSKI NAČRT

1. **TAKOJ**: Združi scraping funkcije v `data-pipeline`
2. **JUTRI**: Ustvari `ai-processor` z batch logic
3. **TA TEDEN**: Deploy `api-gateway` in posodobi frontend
4. **CLEANUP**: Izbriši stare funkcije

---

**Bottom line**: Namesto 8+ majhnih funkcij → 3 močni workerji. To je pravi Supabase way.
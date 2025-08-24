# 🚀 CLAUDE.EDGE.MD - Popoln Vodič za Supabase Edge Functions

**Verzija:** 1.0  
**Datum:** 20. august 2025  
**Namen:** Master guide za kreiranje, uvajanje in vzdrževanje Edge Functions  
**Status:** ✅ Production Ready  

---

## 📖 **KAZALO VSEBINE**

1. [🏗️ Osnove Edge Functions](#osnove)
2. [⚡ Quick Start Setup](#quick-start)
3. [🔐 Varnost in API Ključi](#varnost)
4. [🧠 AI-Powered Functions](#ai-functions)
5. [📊 Best Practices](#best-practices)
6. [🔄 CI/CD Pipeline](#cicd)
7. [🐛 Debugging in Troubleshooting](#troubleshooting)
8. [📈 Performance Optimization](#performance)

---

## 🏗️ **OSNOVE EDGE FUNCTIONS** {#osnove}

### Kaj so Edge Functions?

Edge Functions so **strežniške funkcije**, napisane v **TypeScriptu**, ki se izvajajo v **Deno runtime** na globalnih lokacijah. To pomeni:

- ⚡ **Nizka latenca** - izvajanje blizu uporabnikov  
- 🔒 **Varna izolacija** - vsaka funkcija v svojem sandboxu
- 🌐 **Globalna distribucija** - avtomatsko na več kontinentih
- 🚀 **Auto-scaling** - dinamično prilagajanje obremenitvi

### Arhitektura Runtime

```mermaid
graph TB
    A[HTTP Request] --> B[Main Runtime]
    B --> C[User Runtime Sandbox]
    C --> D[Your TypeScript Code]
    D --> E[Supabase Database]
    D --> F[External APIs]
    D --> G[Storage]
```

### Omejitve (Pomembno!)

```typescript
const LIMITS = {
  maxMemory: '256 MB',           // Največji RAM
  maxDuration: '150-400s',       // Najdaljše trajanje
  maxCpuTime: '2s',              // CPU čas
  maxFunctionSize: '20 MB',      // Velikost kode
  concurrentExecutions: 1000     // Simultanih izvajanjih
}
```

---

## ⚡ **QUICK START SETUP** {#quick-start}

### 1. **Osnovni Template**

```typescript
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// ============= SAFE CONFIG HEADER =============
const CONFIG = {
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || ''
};

// ⚠️ NIKOLI hardcodiraj API ključe!
if (!CONFIG.SUPABASE_URL || !CONFIG.SUPABASE_SERVICE_ROLE_KEY) {
  throw new Error('Missing required Supabase credentials')
}

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type'
};
// ============= END SAFE CONFIG =============

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const supabase = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_SERVICE_ROLE_KEY)
    
    // Your logic here
    const { data } = await supabase.from('table').select('*')
    
    return new Response(
      JSON.stringify({ success: true, data }),
      { 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 200 
      }
    )
    
  } catch (error) {
    console.error('Function error:', error)
    return new Response(
      JSON.stringify({ success: false, error: error.message }),
      { 
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        status: 500 
      }
    )
  }
})
```

### 2. **Kreiranje Funkcije**

```bash
# Kreira novo funkcijo
supabase functions new my-function

# Lokalni development
supabase functions serve my-function --env-file .env

# Deploy na produkcijo
supabase functions deploy my-function --project-ref YOUR_PROJECT_ID
```

### 3. **Testiranje**

```bash
# Test v local dev
curl -X POST http://localhost:54321/functions/v1/my-function \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{"test": "data"}'

# Test na produkciji  
curl -X POST https://YOUR_PROJECT.supabase.co/functions/v1/my-function \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{"test": "data"}'
```

---

## 🔐 **VARNOST IN API KLJUČI** {#varnost}

### ❌ **NIKOLI TO:**

```typescript
// 🚨 VARNOSTNA LUKNJA!
const API_KEY = "sk-12345hardcoded"
const OPENROUTER_KEY = CONFIG.OPENROUTER_API_KEY || "or-hardcoded-key"
```

### ✅ **VEDNO TO:**

```typescript
// ✅ VARNO
const API_KEY = CONFIG.OPENROUTER_API_KEY
if (!API_KEY) {
  throw new Error('Missing OPENROUTER_API_KEY environment variable')
}

// ✅ Z GRACEFUL FALLBACK
const API_KEY = CONFIG.OPENROUTER_API_KEY
if (!API_KEY) {
  console.warn('No OpenRouter API key, AI features disabled')
  return basicFunctionality()
}
```

### Environment Variables Setup

```bash
# V Supabase Dashboard → Settings → Edge Functions → Environment Variables
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_SERVICE_ROLE_KEY=eyJhbGc...your-service-key
OPENROUTER_API_KEY=sk-or-your-openrouter-key
GEMINI_API_KEY=AIzaSy...your-gemini-key
FIRECRAWL_API_KEY=fc-...your-firecrawl-key
```

---

## 🧠 **AI-POWERED FUNCTIONS** {#ai-functions}

### OpenRouter Integration (Priporočeno)

```typescript
async function callOpenRouterAI(prompt: string, systemPrompt: string = '') {
  const OPENROUTER_API_KEY = CONFIG.OPENROUTER_API_KEY
  if (!OPENROUTER_API_KEY) {
    throw new Error('Missing OPENROUTER_API_KEY')
  }

  const response = await fetch('https://openrouter.ai/api/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${OPENROUTER_API_KEY}`,
      'Content-Type': 'application/json',
      'HTTP-Referer': 'https://your-domain.com',  // Required
      'X-Title': 'Your App Name'                   // Required
    },
    body: JSON.stringify({
      // No model specified - OpenRouter auto-selects best available model
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: prompt }
      ],
      max_tokens: 2000,
      temperature: 0.7
    })
  })

  if (!response.ok) {
    throw new Error(`OpenRouter API error: ${response.status}`)
  }

  const result = await response.json()
  return result.choices[0].message.content
}
```

### Structured JSON Output

```typescript
async function extractStructuredData(content: string) {
  return await callOpenRouterAI(
    `Extract data from: ${content}`,
    `Extract information and return ONLY a JSON object:
{
  "title": "extracted title",
  "description": "brief description", 
  "deadline": "YYYY-MM-DD or null",
  "value": "monetary value or null",
  "location": "location or null"
}
Return only valid JSON, no other text.`
  )
}
```

### Gemini za Embeddings (Samo za to!)

```typescript
async function generateEmbedding(text: string): Promise<number[]> {
  const GEMINI_API_KEY = CONFIG.GEMINI_API_KEY
  if (!GEMINI_API_KEY) {
    throw new Error('Missing GEMINI_API_KEY for embeddings')
  }

  const response = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/embedding-001:embedContent?key=${GEMINI_API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: "models/embedding-001",
        content: { parts: [{ text }] }
      })
    }
  )

  if (!response.ok) {
    throw new Error(`Gemini API error: ${response.status}`)
  }

  const result = await response.json()
  return result.embedding.values // 768-dimensional array
}
```

---

## 📊 **BEST PRACTICES** {#best-practices}

### 1. **Error Handling**

```typescript
async function robustFunction() {
  try {
    // Main logic
    const result = await complexOperation()
    
    return new Response(
      JSON.stringify({ success: true, data: result }),
      { headers: corsHeaders, status: 200 }
    )
    
  } catch (error) {
    // Log za debugging
    console.error('Function failed:', {
      error: error.message,
      stack: error.stack,
      timestamp: new Date().toISOString()
    })
    
    // User-friendly response
    return new Response(
      JSON.stringify({ 
        success: false, 
        error: error.message,
        timestamp: new Date().toISOString()
      }),
      { headers: corsHeaders, status: 500 }
    )
  }
}
```

### 2. **Rate Limiting**

```typescript
// Med API klici
await new Promise(resolve => setTimeout(resolve, 1000)) // 1s pavza

// Batch processing z rate limiting
async function processBatch(items: any[], delayMs: number = 2000) {
  const results = []
  
  for (let i = 0; i < items.length; i++) {
    const item = items[i]
    console.log(`Processing ${i + 1}/${items.length}: ${item.name}`)
    
    try {
      const result = await processItem(item)
      results.push({ success: true, data: result })
    } catch (error) {
      results.push({ success: false, error: error.message })
    }
    
    // Rate limit - pause between items
    if (i < items.length - 1) {
      await new Promise(resolve => setTimeout(resolve, delayMs))
    }
  }
  
  return results
}
```

### 3. **Database Performance**

```typescript
// ❌ N+1 Problem
for (const item of items) {
  const existing = await supabase.from('table').select('id').eq('name', item.name)
}

// ✅ Batch Query
const existingNames = new Set(
  (await supabase.from('table').select('name')).data?.map(r => r.name) || []
)
const newItems = items.filter(item => !existingNames.has(item.name))
```

### 4. **Memory Management**

```typescript
// Za velike datoteke - process po chunkih
async function processLargeContent(content: string) {
  const chunkSize = 4000 // Characters
  const chunks = []
  
  for (let i = 0; i < content.length; i += chunkSize) {
    chunks.push(content.slice(i, i + chunkSize))
  }
  
  const results = []
  for (const chunk of chunks) {
    const result = await processChunk(chunk)
    results.push(result)
    
    // Allow garbage collection
    await new Promise(resolve => setTimeout(resolve, 100))
  }
  
  return results
}
```

---

## 🔄 **CI/CD PIPELINE** {#cicd}

### GitHub Actions Workflow

```yaml
# .github/workflows/deploy-edge-functions.yml
name: Deploy Edge Functions

on:
  push:
    branches: [ main ]
    paths: [ 'supabase/functions/**' ]
  pull_request:
    paths: [ 'supabase/functions/**' ]

jobs:
  deploy:
    runs-on: ubuntu-latest
    
    env:
      SUPABASE_ACCESS_TOKEN: ${{ secrets.SUPABASE_ACCESS_TOKEN }}
      PROJECT_ID: ${{ secrets.SUPABASE_PROJECT_ID }}
      
    steps:
    - name: Checkout
      uses: actions/checkout@v4
      
    - name: Setup Supabase CLI  
      uses: supabase/setup-cli@v1
      with:
        version: latest
        
    - name: Verify functions syntax
      run: |
        cd supabase/functions
        for func in */index.ts; do
          echo "Checking $func"
          deno check "$func"
        done
        
    - name: Deploy functions
      run: |
        supabase functions deploy --project-ref $PROJECT_ID
        
    - name: Test deployed functions
      run: |
        # Basic health checks
        curl -f "https://$PROJECT_ID.supabase.co/functions/v1/health" || exit 1
```

### Environment Secrets Setup

```bash
# V GitHub repo → Settings → Secrets and variables → Actions

SUPABASE_ACCESS_TOKEN=sbp_your_personal_access_token
SUPABASE_PROJECT_ID=your_project_reference_id

# Edge Function env vars se nastavljajo v Supabase Dashboard
# Ne shranjuj jih v GitHub secrets!
```

---

## 🐛 **DEBUGGING & TROUBLESHOOTING** {#troubleshooting}

### 1. **Lokalno Testiranje**

```bash
# Start local Supabase
supabase start

# Serve function z debug info
supabase functions serve my-function --debug --env-file .env.local

# Watch logs v drugi terminal
supabase logs --level debug --filter "functions"
```

### 2. **Production Debugging**

```typescript
// Enhanced logging funkcija
function debugLog(context: string, data: any) {
  console.log(JSON.stringify({
    timestamp: new Date().toISOString(),
    context,
    data: typeof data === 'string' ? data : JSON.stringify(data, null, 2),
    memoryUsage: Deno.memoryUsage?.()
  }))
}

// Usage
debugLog('function_start', { input: req.body })
debugLog('api_call', { url, status: response.status })
debugLog('function_end', { success: true, duration: Date.now() - startTime })
```

### 3. **Pogosti Problemi**

```typescript
// Problem: BOOT_ERROR
// Vzrok: Missing environment variables
// Rešitev: Preveri Supabase Dashboard → Settings → Edge Functions

// Problem: Timeout errors  
// Vzrok: Prekračen 150s limit
// Rešitev: Optimiziraj kodo ali razdeli na manjše funkcije

// Problem: Memory exceeded
// Vzrok: Procesiranje velikih datotek
// Rešitev: Stream processing ali batch chunking

// Problem: CORS errors
// Vzrok: Missing CORS headers
// Rešitev: Vedno vključi corsHeaders v response
```

---

## 📈 **PERFORMANCE OPTIMIZATION** {#performance}

### 1. **Cold Start Optimization**

```typescript
// ✅ Initialize outside serve function
const supabase = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_SERVICE_ROLE_KEY)
const aiModel = 'anthropic/claude-3.5-sonnet'

serve(async (req) => {
  // Function body - že initialized clients
})
```

### 2. **Caching Strategies**

```typescript
// Simple in-memory cache (reset ob redeploy)
const cache = new Map()

async function getCachedData(key: string, fetcher: () => Promise<any>) {
  if (cache.has(key)) {
    console.log(`Cache hit: ${key}`)
    return cache.get(key)
  }
  
  const data = await fetcher()
  cache.set(key, data)
  
  // Auto-expire after 5 minutes
  setTimeout(() => cache.delete(key), 5 * 60 * 1000)
  
  return data
}
```

### 3. **Parallel Processing**

```typescript
// ❌ Sequential processing
for (const item of items) {
  await processItem(item)
}

// ✅ Parallel processing (pazljivo z rate limits!)
const results = await Promise.allSettled(
  items.map(item => processItem(item))
)

// ✅ Controlled concurrency
async function processWithConcurrency(items: any[], concurrency: number = 3) {
  const results = []
  
  for (let i = 0; i < items.length; i += concurrency) {
    const batch = items.slice(i, i + concurrency)
    const batchResults = await Promise.allSettled(
      batch.map(item => processItem(item))
    )
    results.push(...batchResults)
    
    // Pause between batches
    if (i + concurrency < items.length) {
      await new Promise(resolve => setTimeout(resolve, 1000))
    }
  }
  
  return results
}
```

---

## 🎯 **REAL-WORLD TEMPLATES**

### AI Content Extractor

```typescript
// supabase/functions/ai-extract/index.ts
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const CONFIG = {
  SUPABASE_URL: Deno.env.get('SUPABASE_URL')!,
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY')!
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: { 'Access-Control-Allow-Origin': '*' } })
  }

  try {
    const { content, extractionType = 'general' } = await req.json()
    
    const systemPrompts = {
      general: 'Extract key information and return as JSON',
      tender: 'Extract tender details: title, deadline, value, requirements',
      contact: 'Extract contact information: name, email, phone, address'
    }
    
    const result = await fetch('https://openrouter.ai/api/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${CONFIG.OPENROUTER_API_KEY}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        model: 'anthropic/claude-3.5-sonnet',
        messages: [
          { role: 'system', content: systemPrompts[extractionType] },
          { role: 'user', content }
        ]
      })
    })
    
    const aiResponse = await result.json()
    
    return new Response(
      JSON.stringify({ 
        success: true, 
        extracted: aiResponse.choices[0].message.content 
      }),
      { headers: { 'Content-Type': 'application/json' } }
    )
    
  } catch (error) {
    return new Response(
      JSON.stringify({ success: false, error: error.message }),
      { status: 500, headers: { 'Content-Type': 'application/json' } }
    )
  }
})
```

### Batch Data Processor

```typescript
// supabase/functions/batch-processor/index.ts
serve(async (req) => {
  const { table, operations, batchSize = 10 } = await req.json()
  const supabase = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_SERVICE_ROLE_KEY)
  
  const results = []
  
  for (let i = 0; i < operations.length; i += batchSize) {
    const batch = operations.slice(i, i + batchSize)
    console.log(`Processing batch ${Math.floor(i/batchSize) + 1}/${Math.ceil(operations.length/batchSize)}`)
    
    const batchPromises = batch.map(async (op) => {
      try {
        const { data, error } = await supabase
          .from(table)
          [op.method](op.data)
          
        return { success: !error, data, error: error?.message }
      } catch (err) {
        return { success: false, error: err.message }
      }
    })
    
    const batchResults = await Promise.allSettled(batchPromises)
    results.push(...batchResults)
    
    // Rate limiting
    await new Promise(resolve => setTimeout(resolve, 1000))
  }
  
  return new Response(JSON.stringify({
    success: true,
    processed: results.length,
    successful: results.filter(r => r.value?.success).length,
    failed: results.filter(r => !r.value?.success).length,
    results
  }))
})
```

---

## 🚨 **SECURITY CHECKLIST**

### Pre-deployment Kontrola

- [ ] ✅ Ni hardcoded API ključev v kodi
- [ ] ✅ Vse ENV variables nastavljene v Supabase Dashboard  
- [ ] ✅ CORS headers pravilno konfigurirani
- [ ] ✅ Input validation implementiran
- [ ] ✅ Error messages ne razkrivajo občutljivih podatkov
- [ ] ✅ Rate limiting za zunanje API klice
- [ ] ✅ SQL injection prevention (parametrized queries)
- [ ] ✅ Authentication checks kjer potrebno

### Production Monitoring

```typescript
// Logging wrapper za production
function safeLog(level: 'info' | 'warn' | 'error', message: string, data?: any) {
  const logEntry = {
    timestamp: new Date().toISOString(),
    level,
    message,
    data: data ? sanitizeLogData(data) : undefined
  }
  
  console.log(JSON.stringify(logEntry))
}

function sanitizeLogData(data: any) {
  const sensitive = ['password', 'token', 'key', 'secret', 'auth']
  
  if (typeof data === 'object') {
    const sanitized = { ...data }
    for (const key of Object.keys(sanitized)) {
      if (sensitive.some(s => key.toLowerCase().includes(s))) {
        sanitized[key] = '[REDACTED]'
      }
    }
    return sanitized
  }
  
  return data
}
```

---

## 🎉 **ZAKLJUČEK**

Edge Functions so **izmerno močno orodje** za skalabilne, globalno distribuirane aplikacije. Ključ do uspeha:

1. **🔒 Varnost first** - nikoli hardcodiraj ključe
2. **🧠 AI integration** - uporabi OpenRouter za complex tasks, Gemini samo za embeddings  
3. **📊 Performance monitoring** - optimiziraj za hitrost in zanesljivost
4. **🔄 CI/CD automation** - avtomatiziraj deployment in testiranje

**Happy coding! 🚀**

---

*Last updated: 20. avgust 2025*  
*Version: 1.0 Production Ready*  
*Next update: Performance improvements & advanced patterns*
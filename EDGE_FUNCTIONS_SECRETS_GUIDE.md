# 🔐 SUPABASE EDGE FUNCTIONS SECRETS - POPOLN VODIČ

## 🎯 PROBLEM IN REŠITEV

**Problem**: Edge Functions ne morejo dostopati do API ključev
**Vzrok**: Nepravilno nastavljanje Supabase Secrets
**Rešitev**: Pravilno mapiranje med kodo in Dashboard secrets

---

## 📋 KORAK ZA KORAK SETUP

### **1. IDENTIFICIRAJ POTREBNE SECRETS V KODI**

V `index.ts` poišči `Deno.env.get()` klice:

```typescript
// Primer iz data-pipeline/index.ts:
const CONFIG = {
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || Deno.env.get('SUPABASE_DB_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  SAM_GOV_API_KEY: Deno.env.get('SAM_GOV_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || ''
}
```

**SEZNAM POTREBNIH SECRETS:**
- `SUPABASE_URL` (ali `SUPABASE_DB_URL`)
- `SUPABASE_SERVICE_ROLE_KEY`
- `FIRECRAWL_API_KEY`
- `SAM_GOV_API_KEY`
- `OPENROUTER_API_KEY`
- `GEMINI_API_KEY`

### **2. DODAJ SECRETS V SUPABASE DASHBOARD**

#### **Navigacija:**
1. Pojdi na: `https://supabase.com/dashboard/projects/[PROJECT_ID]/functions`
2. Klikni **"Secrets"** v levi navigaciji
3. Klikni **"Add Secret"**

#### **Dodaj vsak secret posebej:**

```
Name: SUPABASE_URL
Value: https://iiuvcxvwzyottissoxks.supabase.co
```

```
Name: SUPABASE_SERVICE_ROLE_KEY
Value: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlpdXZjeHZ3enlvdHRpc3NveGtzIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1MDg2MTk1OSwiZXhwIjoyMDY2NDM3OTU5fQ.F5XIAReidT4rxEtuPfqsX3PDgsQ7DHPZf3KW4U3Caps
```

```
Name: FIRECRAWL_API_KEY
Value: fc-21eb4efa40646d51dbaf440ae2d71e8689cfa4
```

```
Name: SAM_GOV_API_KEY
Value: cfIiI2ojQzFDW4mhFfQY1WY5aMiI6FOfvqQkejDs
```

```
Name: OPENROUTER_API_KEY
Value: sk-or-v1-[your-openrouter-key]
```

```
Name: GEMINI_API_KEY
Value: AIzaSyDNjWqfeQYfzpABEGTHTduqhlBxwpP4SA4
```

### **3. VERIFICATION CHECKLIST**

Po dodanih secrets:

- [ ] **6 secrets** v Dashboard → Functions → Secrets
- [ ] **Imena se ujemajo** s kodo (case-sensitive!)
- [ ] **Vrednosti so pravilne** (no quotes, no spaces)
- [ ] **Function re-deployed** po dodanih secrets

---

## 🔧 BEST PRACTICES ZA KODO

### **✅ PRAVILNO - Fallback Pattern**
```typescript
const CONFIG = {
  // Poskusi primarno ime, potem backup
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || Deno.env.get('SUPABASE_DB_URL') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  SAM_GOV_API_KEY: Deno.env.get('SAM_GOV_API_KEY') || ''
}

// Validacija ob zagonu
if (!CONFIG.FIRECRAWL_API_KEY) {
  console.warn('FIRECRAWL_API_KEY not configured - scraping will fail')
}
```

### **✅ PRAVILNO - Error Handling**
```typescript
async function scrapeWithFirecrawl(url: string) {
  if (!CONFIG.FIRECRAWL_API_KEY) {
    throw new Error('FIRECRAWL_API_KEY not configured')
  }
  
  const response = await fetch('https://api.firecrawl.dev/v2/scrape', {
    headers: {
      'Authorization': `Bearer ${CONFIG.FIRECRAWL_API_KEY}`
    }
  })
  
  if (!response.ok) {
    throw new Error(`Firecrawl API error: ${response.status} - Check API key`)
  }
}
```

### **❌ NAPAČNO - Hard-coded Values**
```typescript
// NIKOLI tega ne delaj:
const API_KEY = "fc-21eb4efa40646d51dbaf440ae2d71e8689cfa4" // ❌
```

### **❌ NAPAČNO - No Fallback**
```typescript
// Slabo - če SUPABASE_URL ni nastavljen, pade:
const url = Deno.env.get('SUPABASE_URL') // ❌
```

---

## 🧪 TESTING SECRETS CONNECTIVITY

### **1. Deploy Function**
Po dodanih secrets, ponovno deploy funkcijo v Dashboard

### **2. Test API Connectivity**
```bash
# Test da vsi API ključi delajo:
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{"operation": "scrape", "source": "sam-gov", "limit": 1}'

# Pričakovano: {"success": true, ...}
# Napaka: {"success": false, "error": "SAM_GOV_API_KEY not configured"}
```

### **3. Debug Missing Secrets**
V Edge Function dodaj debug logging:
```typescript
console.log('🔍 Environment check:', {
  hasFirecrawl: !!CONFIG.FIRECRAWL_API_KEY,
  hasSamGov: !!CONFIG.SAM_GOV_API_KEY,
  hasSupabaseUrl: !!CONFIG.SUPABASE_URL
})
```

---

## 🚨 TROUBLESHOOTING

### **Problem: "API key not configured"**
**Vzrok**: Secret ni dodan ali ima napačno ime
**Rešitev**: 
1. Preveri Dashboard → Functions → Secrets
2. Preveri case-sensitive ime (FIRECRAWL_API_KEY ≠ firecrawl_api_key)
3. Re-deploy funkcijo po dodanih secrets

### **Problem: "Invalid API key"** 
**Vzrok**: Secret ima napačno vrednost
**Rešitev**:
1. Preveri da ni extra spaces ali quotes
2. Copy-paste direktno iz source (ne tipkaj)
3. Test API key direktno v cURL

### **Problem: Functions dela lokalno, ne v production**
**Vzrok**: Lokalni `.env` file vs production secrets
**Rešitev**: Supabase Edge Functions ne berejo `.env` files, samo Dashboard secrets

### **Problem: "Cannot read properties of null"**
**Vzrok**: `Deno.env.get()` vrne `null` namesto `''`
**Rešitev**: Vedno uporabi fallback:
```typescript
const key = Deno.env.get('API_KEY') || ''
```

---

## 📝 SECRETS CHECKLIST TEMPLATE

**Za vsako novo Edge Function:**

```
□ Identificiraj vse Deno.env.get() klice v kodi
□ Dodaj secrets v Supabase Dashboard
□ Imena secrets se ujemajo s kodo (case-sensitive)
□ Vrednosti so pravilne (no quotes/spaces)
□ Deploy funkcijo po dodanih secrets
□ Test connectivity z cURL
□ Preveri logs za error messages
□ Dodaj error handling za manjkajoče secrets
```

---

## 🎯 QUICK REFERENCE

### **Supabase Project URLs:**
- **Dashboard**: `https://supabase.com/dashboard/projects/iiuvcxvwzyottissoxks`
- **Functions**: `https://supabase.com/dashboard/projects/iiuvcxvwzyottissoxks/functions`
- **Secrets**: `https://supabase.com/dashboard/projects/iiuvcxvwzyottissoxks/functions` → Secrets tab

### **Required Secrets (BidHunter project):**
```
SUPABASE_URL=https://iiuvcxvwzyottissoxks.supabase.co
SUPABASE_SERVICE_ROLE_KEY=eyJh...Caps
FIRECRAWL_API_KEY=fc-21eb...fa4
SAM_GOV_API_KEY=cfIiI2oj...ejDs
OPENROUTER_API_KEY=sk-or-v1-xxx
GEMINI_API_KEY=AIzaSy...SA4
```

### **Test Commands:**
```bash
# Health check
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{"operation": "scrape", "source": "florida", "limit": 1}'

# AI test  
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{"task": "embed", "target": "tenders", "options": {"limit": 1}}'
```

---

**TL;DR: Dodaj 6 secrets v Dashboard, re-deploy funkcije, test z cURL!** 🔑
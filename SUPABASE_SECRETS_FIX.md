# 🔐 SUPABASE SECRETS - VEČNA REŠITEV

## ❌ PROBLEM IDENTIFICIRAN

**Supabase Dashboard ima te ključe:**
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY` 
- `SUPABASE_DB_URL`
- `FIRECRAWL_API_KEY`

**Naše funkcije pa iščejo:**
- `SUPABASE_URL` (ne `SUPABASE_DB_URL`)
- `SAM_GOV_API_KEY` (manjka v secrets)
- `OPENROUTER_API_KEY` (manjka v secrets)
- `GEMINI_API_KEY` (manjka v secrets)

## ✅ KONČNA REŠITEV

### 1. **DODAJ MANJKAJOČE SECRETS**

V Supabase Dashboard → Edge Functions → Secrets → Add Secret:

```
SAM_GOV_API_KEY=cfIiI2ojQzFDW4mhFfQY1WY5aMiI6FOfvqQkejDs
OPENROUTER_API_KEY=sk-or-v1-xxx
GEMINI_API_KEY=AIzaSyDNjWqfeQYfzpABEGTHTduqhlBxwpP4SA4
SUPABASE_URL=https://iiuvcxvwzyottissoxks.supabase.co
```

### 2. **POPRAVI FUNKCIJE**

**Problem:** `data-pipeline` funkcija išče `SUPABASE_URL`, Supabase pa ima `SUPABASE_DB_URL`

**Rešitev:** Spremeni funkciji da uporabljata pravilna imena:

#### **data-pipeline popravek:**
```typescript
// STARO (ne dela):
const CONFIG = {
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  SAM_GOV_API_KEY: Deno.env.get('SAM_GOV_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || ''
}

// NOVO (dela):
const CONFIG = {
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || Deno.env.get('SUPABASE_DB_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  SAM_GOV_API_KEY: Deno.env.get('SAM_GOV_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || ''
}
```

#### **ai-processor popravek:**
```typescript
// STARO (ne dela):
const getConfig = () => ({
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || ''
})

// NOVO (dela):
const getConfig = () => ({
  SUPABASE_URL: Deno.env.get('SUPABASE_URL') || Deno.env.get('SUPABASE_DB_URL') || '',
  SUPABASE_SERVICE_ROLE_KEY: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '',
  FIRECRAWL_API_KEY: Deno.env.get('FIRECRAWL_API_KEY') || '',
  OPENROUTER_API_KEY: Deno.env.get('OPENROUTER_API_KEY') || '',
  GEMINI_API_KEY: Deno.env.get('GEMINI_API_KEY') || ''
})
```

## 🔧 IMPLEMENTACIJA KORAK ZA KORAK

### **Korak 1: Dodaj manjkajoče secrets**

1. Pojdi na: https://supabase.com/dashboard/projects/iiuvcxvwzyottissoxks/functions
2. Klikni **Secrets** (levo)
3. **Add Secret** in dodaj:

```
Name: SAM_GOV_API_KEY
Value: cfIiI2ojQzFDW4mhFfQY1WY5aMiI6FOfvqQkejDs
```

```
Name: OPENROUTER_API_KEY  
Value: sk-or-v1-[tvoj-ključ]
```

```
Name: GEMINI_API_KEY
Value: AIzaSyDNjWqfeQYfzpABEGTHTduqhlBxwpP4SA4
```

```
Name: SUPABASE_URL
Value: https://iiuvcxvwzyottissoxks.supabase.co
```

### **Korak 2: Ponovno deploy funkcij**

Po dodanih secrets, ponovno deploy:

1. **data-pipeline** funkcijo - s popravkom CONFIG objekta
2. **ai-processor** funkcijo - s popravkom getConfig funkcije

### **Korak 3: Test connectivity**

```bash
# Test da vsi ključi delajo:
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{"operation": "scrape", "source": "sam-gov", "limit": 2}'

# Pričakovani rezultat: Success namesto "API key not configured"
```

## 🎯 ALTERNATIVNA REŠITEV (BREZ SPREMINJANJA KODE)

**Če nočeš spreminjati kode, dodaj te secrets z istimi imeni kot v kodi:**

V Supabase Secrets dodaj:
- `SUPABASE_URL` = `https://iiuvcxvwzyottissoxks.supabase.co`
- `SAM_GOV_API_KEY` = `cfIiI2ojQzFDW4mhFfQY1WY5aMiI6FOfvqQkejDs`  
- `OPENROUTER_API_KEY` = `sk-or-v1-xxx`
- `GEMINI_API_KEY` = `AIzaSyDNjWqfeQYfzpABEGTHTduqhlBxwpP4SA4`

**PLUS pusti obstoječe** (`FIRECRAWL_API_KEY`, `SUPABASE_SERVICE_ROLE_KEY`)

## ✅ VERIFICATION CHECKLIST

Po implementaciji:

- [ ] SAM.gov scraping vrne tenders (ne "API key not configured")
- [ ] Florida scraping poskuša Firecrawl (ne "API key not configured") 
- [ ] AI processor lahko generira embeddings z Gemini
- [ ] AI processor lahko ekstraktira capabilities z OpenRouter
- [ ] Vsi environment errors odstranjeni iz logov

## 🚨 ZA VEČNO REŠITEV

**V prihodnje VEDNO:**

1. **Preveri Supabase Secrets** preden deployas funkcije
2. **Uskladi imena** environment variables med kodo in secrets
3. **Testiraj connectivity** takoj po deployu
4. **Logiraj manjkajoče ključe** v funkcijah za debug

---

**TL;DR: Dodaj 4 manjkajoče secrets v Supabase Dashboard, funkcije bodo takoj delale!** 🔑
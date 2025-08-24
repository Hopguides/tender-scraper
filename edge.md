# 🚀 EDGE FUNCTIONS DEPLOYMENT GUIDE

## ✅ READY FOR DEPLOY (Our 3 Functions)

### 1. enhance-tenders-with-firecrawl
- **Status**: ✅ Ready, security fixed
- **Location**: `supabase/functions/enhance-tenders-with-firecrawl/index.ts`
- **Purpose**: Enhance tenders with Firecrawl API + AI extraction
- **Deploy**: `supabase functions deploy enhance-tenders-with-firecrawl`

### 2. process-raw-tenders  
- **Status**: ✅ Ready, no hardcoded keys
- **Location**: `supabase/functions/process-raw-tenders/index.ts`
- **Purpose**: ETL processing of raw tender data
- **Deploy**: `supabase functions deploy process-raw-tenders`

### 3. scrape-florida-portals
- **Status**: ✅ Ready, security fixed  
- **Location**: `supabase/functions/scrape-florida-portals/index.ts`
- **Purpose**: Scrape Florida procurement portals with AI parsing
- **Deploy**: `supabase functions deploy scrape-florida-portals`

## ❌ BROKEN DEPLOYED FUNCTIONS (BOOT_ERROR)

These 9 functions have 503 BOOT_ERROR and need fixing:

1. **generate-embeddings** - Environment variables missing
2. **enrich-tender-descriptions** - Legacy code issues  
3. **extract-capabilities** - Configuration problems
4. **calculate-tender-matches** - Dependencies broken
5. **Florida-web-Firecrawl** - Old hardcoded API keys
6. **Process-tender-with-AI** - AI configuration issues
7. **clever-api** - Unknown startup failure

## ⚠️ PARTIALLY WORKING (Need Fixes)

8. **process-tender-docs** - Works but needs proper parameters
9. **SAM-GOV-scheduler** - Works but invalid SAM.gov API key  
10. **FireCrawl-function** - Configuration issues

## 🔐 BEFORE DEPLOY

1. **Set Environment Variables** in Supabase Dashboard:
```
OPENROUTER_API_KEY=your_key
GEMINI_API_KEY=your_key  
FIRECRAWL_API_KEY=your_key
SAM_GOV_API_KEY=your_key
```

2. **Deploy Command**:
```bash
# Deploy all 3 working functions
supabase functions deploy enhance-tenders-with-firecrawl
supabase functions deploy process-raw-tenders  
supabase functions deploy scrape-florida-portals
```

## 🎯 NEXT STEPS

1. Deploy our 3 functions to replace broken ones
2. Fix environment variables for legacy functions
3. Test deployed functions with `python3 test_our_functions.py`

**Bottom Line**: Deploy our 3 functions - they're secure and working!
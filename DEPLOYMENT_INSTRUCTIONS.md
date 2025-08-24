# 🚀 DEPLOYMENT INSTRUCTIONS

## SUPABASE EDGE FUNCTIONS DEPLOYMENT

### **PROBLEM: CLI Timeout Issues**
```bash
# CLI deployment fails with timeout:
supabase functions deploy data-pipeline --project-ref iiuvcxvwzyottissoxks
# ❌ Command timed out after 2m 0.0s
```

### **REŠITEV: Dashboard Deployment**

#### **1. Pojdi na Supabase Dashboard:**
```
https://supabase.com/dashboard/projects/iiuvcxvwzyottissoxks/functions
```

#### **2. Deploy data-pipeline funkcijo:**
1. Klikni **"Create a new function"** ali **"data-pipeline"** če že obstaja
2. **Function name:** `data-pipeline` 
3. Copy-paste celotno vsebino iz `data-pipeline/index.ts`
4. Klikni **"Deploy function"**

#### **3. Deploy ai-processor funkcijo:**
1. Klikni **"Create a new function"** ali **"ai-processor"** če že obstaja  
2. **Function name:** `ai-processor`
3. Copy-paste celotno vsebino iz `ai-processor/index.ts`
4. Klikni **"Deploy function"**

### **TESTING COMMANDS**

#### **Test data-pipeline:**
```bash
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/data-pipeline" \
  -H "Content-Type: application/json" \
  -d '{"operation": "scrape", "source": "florida", "limit": 1}'
```

#### **Test ai-processor:**
```bash
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{"task": "embed", "target": "tenders", "options": {"limit": 2}}'
```

#### **Check logs for debug output:**
Dashboard → Edge Functions → [function-name] → Logs

**Expected debug output:**
```json
{
  "SUPABASE_URL": true,
  "SUPABASE_DB_URL": true, 
  "SUPABASE_SERVICE_ROLE_KEY": true,
  "FIRECRAWL_API_KEY": true,
  "SAM_GOV_API_KEY": false,
  "OPENROUTER_API_KEY": false,
  "GEMINI_API_KEY": false,
  "availableKeys": ["SUPABASE_DB_URL", "FIRECRAWL_API_KEY", ...]
}
```

### **NEXT STEPS BASED ON DEBUG OUTPUT:**
1. **If secrets missing:** Add them in Dashboard → Secrets
2. **If all secrets available:** Remove debug logging
3. **If still failing:** Check function logs for specific errors

---

**TL;DR: Use Dashboard deployment due to CLI timeout issues. Test with cURL after deployment.**
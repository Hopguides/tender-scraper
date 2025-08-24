# 🧪 EDGE FUNCTIONS TEST SUITE

## 📊 DATA PIPELINE TESTS

### 1. **FLORIDA SCRAPING** - Get Recent Tenders
```bash
# Test Florida portals for tenders from last week
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{
    "operation": "scrape",
    "source": "florida",
    "limit": 10,
    "options": {
      "recent_only": true,
      "days_back": 7
    }
  }' | jq .

# Expected Response:
{
  "success": true,
  "totalFound": 5,
  "totalSaved": 3,
  "sources": [
    {
      "source": "florida",
      "found": 5,
      "saved": 3,
      "tenders": [...]
    }
  ]
}
```

### 2. **SAM.GOV SCRAPING** - Federal Contracts
```bash
# Get recent federal contracts
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{
    "operation": "scrape",
    "source": "sam-gov",
    "limit": 5,
    "options": {
      "posted_from": "2025-08-15",
      "naics_filter": ["562000", "332000"]
    }
  }' | jq .

# Expected: Federal contracts from last week
```

### 3. **ALL SOURCES** - Complete Sweep
```bash
# Scrape všech virov za zadnji teden
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{
    "operation": "scrape",
    "source": "all",
    "limit": 20,
    "options": {
      "batch_mode": true,
      "save_all": true
    }
  }' | jq .

# Goal: Get 15-20 new tenders from multiple sources
```

### 4. **ENRICH EXISTING** - Add Missing Data  
```bash
# Enrich tenders that miss descriptions or NAICS
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{
    "operation": "enrich",
    "limit": 10,
    "options": {
      "fill_descriptions": true,
      "extract_naics": true
    }
  }' | jq .
```

---

## 🤖 AI PROCESSOR TESTS

### 1. **GENERATE EMBEDDINGS** - For New Tenders
```bash
# Generate embeddings for tenders without vectors
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{
    "task": "embed",
    "target": "tenders",
    "options": {
      "limit": 10,
      "force": false
    }
  }' | jq .

# Expected: Generate embeddings for newly scraped tenders
```

### 2. **EXTRACT CAPABILITIES** - From Company Data
```bash
# Extract capabilities from company descriptions
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{
    "task": "extract",
    "target": "companies",
    "options": {
      "limit": 2,
      "include_naics": true,
      "detailed": true
    }
  }' | jq .
```

### 3. **CALCULATE MATCHES** - AI-Powered Matching
```bash
# Calculate tender matches for companies
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{
    "task": "match",
    "target": "companies",
    "options": {
      "threshold": 0.4,
      "limit": 5,
      "include_reasoning": true
    }
  }' | jq .

# Goal: Find good matches between companies and new tenders
```

### 4. **ANALYZE DOCUMENTS** - RFP Processing
```bash
# Analyze tender documents with AI
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{
    "task": "analyze",
    "target": "tenders",
    "options": {
      "limit": 3,
      "extract_requirements": true,
      "summarize": true
    }
  }' | jq .
```

---

## 🎯 REAL-WORLD TEST SCENARIOS

### **SCENARIO 1: Weekly Tender Harvest**
```bash
# 1. Scrape all sources for last week
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{"operation": "scrape", "source": "all", "limit": 25}'

# 2. Generate embeddings for new tenders  
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{"task": "embed", "target": "tenders", "options": {"limit": 25}}'

# 3. Calculate matches
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{"task": "match", "target": "companies", "options": {"threshold": 0.3}}'
```

### **SCENARIO 2: Florida-Specific Hunt**
```bash
# Target Florida construction/hydroblasting tenders
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{
    "operation": "scrape",
    "source": "florida", 
    "limit": 15,
    "options": {
      "keywords": ["hydroblasting", "cleaning", "construction", "concrete"],
      "naics_focus": ["562000", "238000"]
    }
  }'
```

### **SCENARIO 3: Federal Opportunities**
```bash  
# Get federal contracts matching company profile
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{
    "operation": "scrape",
    "source": "sam-gov",
    "limit": 10,
    "options": {
      "set_aside": "small_business",
      "min_value": 10000,
      "max_value": 1000000
    }
  }'
```

---

## 🔍 DEBUGGING TESTS

### **Health Check**
```bash
# Simple health check
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{"task": "embed", "options": {"limit": 1}}'
```

### **Error Testing**
```bash
# Test error handling
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{"operation": "invalid_op"}'

# Expected: Proper error message with details
```

---

## 🎯 SUCCESS CRITERIA

### **Data Pipeline Success:**
- ✅ 10+ new tenders scraped in last week
- ✅ Florida portals responding with real data  
- ✅ SAM.gov API working with proper filtering
- ✅ All tenders have titles, descriptions, deadlines

### **AI Processor Success:**
- ✅ Embeddings generated for new tenders
- ✅ Company capabilities extracted successfully
- ✅ Match scores calculated with reasoning
- ✅ Document analysis extracting requirements

### **Integration Success:**
- ✅ End-to-end workflow: scrape → embed → match
- ✅ Real tenders showing in database
- ✅ Companies getting meaningful matches
- ✅ No critical errors in processing

---

## 🚀 RECOMMENDED TEST SEQUENCE

```bash
# 1. Start with health check
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{"operation": "scrape", "source": "florida", "limit": 2}'

# 2. If successful, scale up
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/super-function" \
  -H "Content-Type: application/json" \
  -d '{"operation": "scrape", "source": "all", "limit": 15}'

# 3. Generate embeddings
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{"task": "embed", "target": "tenders", "options": {"limit": 15}}'

# 4. Calculate matches
curl -X POST "https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/ai-processor" \
  -H "Content-Type: application/json" \
  -d '{"task": "match", "target": "companies"}'
```

**CILJ: 15-20 real tenders iz zadnjega tedna z AI matching!** 🎯
# 🔥 Firecrawl Enhancement Plan za BidHunter

Plan za uporabo Firecrawl API za pridobivanje manjkajočih descriptions iz SAM.gov razpisov.

## 🎯 Problem Analysis

Iz analize 398 razpisov:
- ✅ 99.5% ima source URLs
- ❌ 0% ima descriptions 
- ❌ 3% ima deadlines
- ❌ 0% ima value estimates

**Root cause:** SAM.gov API vrača samo osnovne metapodatke, content pa je na ločenih URL-jih.

## 🔥 Firecrawl Solution

### 1. Setup Firecrawl

```bash
# Install Firecrawl SDK
npm install @mendable/firecrawl-js
# Ali
pip install firecrawl-py
```

### 2. API Configuration

```javascript
// firecrawl-config.js
import FirecrawlApp from '@mendable/firecrawl-js';

const app = new FirecrawlApp({
  apiKey: "fc-YOUR_API_KEY_HERE"  // Potrebuješ Firecrawl API key
});

export default app;
```

### 3. Implementation Strategy

#### Phase 1: Single URL Processing
```javascript
// enhance-tender-descriptions.js
import app from './firecrawl-config.js';
import { createClient } from '@supabase/supabase-js';

const supabase = createClient(
  'https://iiuvcxvwzyottissoxks.supabase.co',
  'service_role_key_here'
);

async function enhanceSingleTender(tender) {
  try {
    // Firecrawl scrape
    const scrapeResult = await app.scrapeUrl(tender.source_url, {
      formats: ['markdown', 'extract'],
      extractorOptions: {
        mode: 'llm-extraction',
        extractionPrompt: `Extract the following from this government tender:
        - Full description/statement of work
        - Deadline/due date
        - Estimated contract value/amount
        - Location/place of performance
        - Key requirements
        - Contact information
        Return in JSON format.`
      }
    });

    // Update database
    const { data, error } = await supabase
      .from('tenders')
      .update({
        description: scrapeResult.extract?.description || scrapeResult.markdown,
        deadline: scrapeResult.extract?.deadline,
        value_estimate: scrapeResult.extract?.value,
        location: scrapeResult.extract?.location,
        raw_content: scrapeResult.markdown,
        enhanced_at: new Date().toISOString()
      })
      .eq('id', tender.id);

    return { success: true, tender: tender.title };
  } catch (error) {
    console.error(`Failed to enhance ${tender.title}:`, error);
    return { success: false, error: error.message };
  }
}
```

#### Phase 2: Batch Processing
```javascript
// batch-enhance-tenders.js
async function batchEnhanceTenders() {
  // Get tenders without descriptions
  const { data: tenders } = await supabase
    .from('tenders')
    .select('id, title, source_url')
    .is('description', null)
    .limit(10); // Start small for testing

  const results = [];
  
  for (const tender of tenders) {
    const result = await enhanceSingleTender(tender);
    results.push(result);
    
    // Rate limiting - Firecrawl usually has limits
    await new Promise(resolve => setTimeout(resolve, 2000)); // 2s delay
  }

  console.log(`Enhanced ${results.filter(r => r.success).length}/${results.length} tenders`);
  return results;
}
```

### 4. Python Implementation (Alternative)

```python
# enhance_with_firecrawl.py
import os
import time
from firecrawl import FirecrawlApp
import requests
from dotenv import load_dotenv

load_dotenv('tender.env')

# Initialize Firecrawl
app = FirecrawlApp(api_key="fc-YOUR_API_KEY")

# Supabase config
SUPABASE_URL = os.getenv('SUPABASE_URL')
SERVICE_ROLE_KEY = os.getenv('SUPABASE_SERVICE_KEY')

def enhance_tender_with_firecrawl(tender_id, source_url):
    """Enhance single tender with Firecrawl"""
    try:
        # Scrape with Firecrawl
        result = app.scrape_url(source_url, {
            'formats': ['markdown', 'extract'],
            'extractorOptions': {
                'mode': 'llm-extraction',
                'extractionPrompt': '''Extract from this government tender:
                - description: Full work statement/description
                - deadline: Due date (ISO format if possible)
                - value: Contract value/estimate
                - location: Place of performance
                - requirements: Key requirements list
                Return as JSON.'''
            }
        })
        
        # Update Supabase
        headers = {
            'apikey': SERVICE_ROLE_KEY,
            'Authorization': f'Bearer {SERVICE_ROLE_KEY}',
            'Content-Type': 'application/json'
        }
        
        update_data = {
            'description': result.get('extract', {}).get('description') or result.get('markdown', ''),
            'deadline': result.get('extract', {}).get('deadline'),
            'value_estimate': result.get('extract', {}).get('value'),
            'location': result.get('extract', {}).get('location'),
            'raw_content': result.get('markdown'),
            'enhanced_at': time.strftime('%Y-%m-%dT%H:%M:%SZ')
        }
        
        response = requests.patch(
            f"{SUPABASE_URL}/rest/v1/tenders?id=eq.{tender_id}",
            headers=headers,
            json=update_data
        )
        
        return response.status_code == 200
        
    except Exception as e:
        print(f"Error enhancing tender {tender_id}: {e}")
        return False

def batch_enhance_tenders(limit=20):
    """Batch enhance tenders without descriptions"""
    # Get tenders needing enhancement
    headers = {
        'apikey': SERVICE_ROLE_KEY,
        'Authorization': f'Bearer {SERVICE_ROLE_KEY}',
    }
    
    response = requests.get(
        f"{SUPABASE_URL}/rest/v1/tenders?select=id,title,source_url&description=is.null&limit={limit}",
        headers=headers
    )
    
    tenders = response.json()
    print(f"Found {len(tenders)} tenders to enhance")
    
    success_count = 0
    for i, tender in enumerate(tenders):
        print(f"[{i+1}/{len(tenders)}] Enhancing: {tender['title'][:50]}...")
        
        if enhance_tender_with_firecrawl(tender['id'], tender['source_url']):
            success_count += 1
            print("  ✅ Success")
        else:
            print("  ❌ Failed")
        
        # Rate limiting
        time.sleep(3)  # 3 second delay between requests
    
    print(f"\n🎉 Enhanced {success_count}/{len(tenders)} tenders successfully")

if __name__ == "__main__":
    batch_enhance_tenders(10)  # Start with 10 for testing
```

## 📊 Cost & Rate Limits

### Firecrawl Pricing (approx)
- **Free tier**: 500 scrapes/month
- **Starter**: $29/month - 5,000 scrapes
- **Growth**: $99/month - 20,000 scrapes

### For 398 tenders:
- **One-time cost**: ~$29 (fits in Starter plan)
- **Monthly updates**: Depends on new tender volume

### Rate Limits:
- Usually 1-2 requests/second
- Our script uses 3-second delays = safe

## 🎯 Implementation Steps

### Step 1: Setup (15 min)
```bash
# Get Firecrawl API key from firecrawl.dev
# Add to tender.env
echo "FIRECRAWL_API_KEY=fc-your-key-here" >> tender.env

# Install dependencies
pip install firecrawl-py
```

### Step 2: Test Single Tender (30 min)
```python
# Test script
python3 test_single_tender_firecrawl.py
```

### Step 3: Batch Process (2-3 hours for 398 tenders)
```python
# Full batch enhancement
python3 enhance_with_firecrawl.py
```

### Step 4: Verify Results (15 min)
```python
# Re-run analysis
python3 analyze_tender_data.py
```

## 🔧 Alternative Approaches

### Option 1: Firecrawl + Custom Parsing
- Use Firecrawl for content extraction
- Custom regex for deadlines/values
- Most reliable for structured data

### Option 2: Firecrawl LLM Extraction
- Let Firecrawl's LLM extract structured data
- More expensive but more accurate
- Best for unstructured content

### Option 3: Hybrid Approach
- Firecrawl for content scraping
- Local LLM (Ollama) for extraction
- Cost-effective for large volumes

## 🚨 Risk Mitigation

### Rate Limiting
```javascript
const delay = (ms) => new Promise(resolve => setTimeout(resolve, ms));

// Add between requests
await delay(2000); // 2 second delay
```

### Error Handling
```javascript
const maxRetries = 3;
let attempt = 0;

while (attempt < maxRetries) {
  try {
    const result = await app.scrapeUrl(url);
    break; // Success
  } catch (error) {
    attempt++;
    if (attempt === maxRetries) throw error;
    await delay(5000); // Wait longer on retry
  }
}
```

### SAM.gov Blocking Protection
```javascript
const scrapeOptions = {
  formats: ['markdown'],
  waitFor: 2000, // Wait for JS to load
  headers: {
    'User-Agent': 'BidHunter-Bot/1.0 (Business Intelligence Tool)'
  }
};
```

## 📈 Expected Results

**After Firecrawl enhancement:**
- ✅ **Descriptions: 90-95%** (up from 0%)
- ✅ **Deadlines: 80-90%** (up from 3%)  
- ✅ **Values: 60-80%** (up from 0%)
- ✅ **AI matching ready: YES**

**Data quality score:**
- Current: 33.2% (slaba)
- Expected: 85%+ (odličnna)

## 🚀 Next Steps

1. **Sign up** for Firecrawl account
2. **Test** with 5-10 tenders first
3. **Validate** extraction quality  
4. **Scale** to all 398 tenders
5. **Setup** automated pipeline for new tenders

**Timeline:** 1-2 dni for complete enhancement

**ROI:** Unlocks $398 razpisov za AI matching - massive value!

---

*Firecrawl bo transformiral tvoj dataset iz "delno uporabnega" v "production ready".*
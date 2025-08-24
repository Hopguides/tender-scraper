# 🔥 Firecrawl Edge Function Deployment Guide

Korak-za-korakom navodila za deployment Firecrawl edge function v Supabase.

## 📁 Files Created

```
tender-scraper/
├── supabase/functions/enhance-tenders-with-firecrawl/
│   ├── index.ts                 # Main edge function
│   └── deno.json               # Deno configuration
├── test_firecrawl_function.py  # Test script
└── FIRECRAWL_DEPLOYMENT_GUIDE.md
```

## 🚀 Deployment Steps

### 1. Deploy Edge Function

```bash
# Make sure you're in the tender-scraper directory
cd /Users/klemen_mac/Documents/GitHub/Bidhunter\ master/tender-scraper

# Deploy the function to Supabase
supabase functions deploy enhance-tenders-with-firecrawl
```

### 2. Set Environment Variables (if needed)

```bash
# The Firecrawl API key is hardcoded in the function for simplicity
# But you can set it as environment variable if preferred:
supabase secrets set FIRECRAWL_API_KEY=fc-ecd64e2aaba2466eb28ec69420969fa4
```

## 🧪 Testing

### Test Single Tender Enhancement
```bash
# Run the test script
python3 test_firecrawl_function.py
```

### Manual curl test
```bash
# Test single tender
curl -X POST https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/enhance-tenders-with-firecrawl \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlpdXZjeHZ3enlvdHRpc3NveGtzIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1MDg2MTk1OSwiZXhwIjoyMDY2NDM3OTU5fQ.F5XIAReidT4rxEtuPfqsX3PDgsQ7DHPZf3KW4U3Caps" \
  -H "Content-Type: application/json" \
  -d '{"tender_id": "SOME_TENDER_ID_HERE"}'

# Test batch enhancement
curl -X POST https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/enhance-tenders-with-firecrawl \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlpdXZjeHZ3enlvdHRpc3NveGtzIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1MDg2MTk1OSwiZXhwIjoyMDY2NDM3OTU5fQ.F5XIAReidT4rxEtuPfqsX3PDgsQ7DHPZf3KW4U3Caps" \
  -H "Content-Type: application/json" \
  -d '{"batch_size": 5}'
```

## 🎯 Function Usage

### API Endpoints

**URL:** `https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/enhance-tenders-with-firecrawl`

### Single Tender Enhancement
```json
POST /functions/v1/enhance-tenders-with-firecrawl
{
  "tender_id": "uuid-of-specific-tender"
}
```

### Batch Enhancement
```json
POST /functions/v1/enhance-tenders-with-firecrawl
{
  "batch_size": 10
}
```

## 📊 Expected Response

### Success Response
```json
{
  "success": true,
  "processed": 5,
  "successful": 4,
  "failed": 1,
  "results": [
    {
      "success": true,
      "tender_id": "uuid",
      "title": "Tender Title",
      "solicitation_number": "ABC123",
      "extracted_data": {
        "description": "Full description...",
        "deadline": "2025-09-15T00:00:00.000Z",
        "value": "$100,000 - $500,000",
        "location": "Washington, DC",
        "requirements": ["Requirement 1", "Requirement 2"],
        "contact": "John Doe, john@agency.gov"
      }
    }
  ]
}
```

### Error Response
```json
{
  "success": false,
  "error": "Error message here"
}
```

## 🎛️ Function Features

### 🔥 Firecrawl Integration
- **LLM-powered extraction** - Uses Firecrawl's AI to extract structured data
- **Markdown conversion** - Gets clean markdown content for further processing
- **Custom prompts** - Specifically designed for government tender extraction

### 📊 Data Extraction
- **Description** - Full work statement and scope
- **Deadline** - Due dates for submissions
- **Value** - Contract values and estimates
- **Location** - Place of performance
- **Requirements** - Key qualifications and specs
- **Contact** - Point of contact information

### 🛡️ Safety Features
- **Rate limiting** - 3-second delays between requests
- **Error handling** - Comprehensive error catching and reporting
- **Retry logic** - Built-in resilience for network issues
- **CORS support** - Proper headers for web requests

### 🗃️ Database Updates
Automatically updates the following fields in the `tenders` table:
- `description` - Extracted description
- `deadline` - Parsed deadline (ISO format when possible)
- `value_estimate` - Contract value
- `location` - Place of performance
- `raw_content` - Full markdown content
- `enhanced_at` - Timestamp of enhancement
- `enhancement_status` - Status flag ('completed')

## 🚦 Production Usage

### Small Batch (Testing)
```bash
curl -X POST https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/enhance-tenders-with-firecrawl \
  -H "Authorization: Bearer [SERVICE_KEY]" \
  -d '{"batch_size": 10}'
```

### Medium Batch (Production)
```bash
curl -X POST https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/enhance-tenders-with-firecrawl \
  -H "Authorization: Bearer [SERVICE_KEY]" \
  -d '{"batch_size": 25}'
```

### Full Enhancement (All 398 tenders)
```bash
# Run multiple times until all are processed
for i in {1..20}; do
  echo "Batch $i"
  curl -X POST https://iiuvcxvwzyottissoxks.supabase.co/functions/v1/enhance-tenders-with-firecrawl \
    -H "Authorization: Bearer [SERVICE_KEY]" \
    -d '{"batch_size": 20}'
  echo "Waiting 30 seconds..."
  sleep 30
done
```

## 📈 Monitoring & Analytics

### Check Enhancement Progress
```sql
-- Count enhanced vs non-enhanced
SELECT 
  enhancement_status,
  COUNT(*) as count,
  ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM tenders), 1) as percentage
FROM tenders 
GROUP BY enhancement_status;

-- Sample enhanced tenders
SELECT title, description, deadline, value_estimate, enhanced_at
FROM tenders 
WHERE enhancement_status = 'completed'
LIMIT 5;
```

### Monitor Function Performance
- Check Supabase Functions dashboard for:
  - Execution time
  - Success/failure rates
  - Error logs
  - Resource usage

## 🔧 Troubleshooting

### Common Issues

**"Function not found"**
```bash
# Redeploy the function
supabase functions deploy enhance-tenders-with-firecrawl
```

**"Firecrawl API error: 429"**
- Rate limit hit, wait and retry
- Reduce batch_size
- Add longer delays

**"Firecrawl API error: 401"**
- Check API key is correct
- Verify Firecrawl account has credits

**"Timeout errors"**
- Increase timeout in requests
- Process smaller batches
- Check network connectivity

### Debug Mode
Add `console.log` statements in the function and check Supabase function logs.

## 💰 Cost Estimation

### Firecrawl Costs
- **Free tier**: 500 requests/month
- **Starter ($29/month)**: 5,000 requests
- **Growth ($99/month)**: 20,000 requests

### For 398 tenders:
- **One-time**: Uses ~400 credits (fits in Starter plan)
- **Monthly**: Depends on new tender volume

### Supabase Edge Function Costs
- **Free tier**: 500,000 function invocations/month
- **Pro tier**: 2,000,000 invocations/month
- Our usage: ~400-500 invocations (well within limits)

## 🎉 Success Metrics

After running the function, you should see:
- **Descriptions**: 0% → 85-95%
- **Deadlines**: 3% → 70-90%
- **Values**: 0% → 60-80%
- **Overall data quality**: 33% → 80%+

## 🚀 Next Steps After Deployment

1. **Test with small batch** (5-10 tenders)
2. **Verify extraction quality**
3. **Run medium batches** (20-25 tenders)
4. **Monitor for errors/rate limits**
5. **Process all 398 tenders**
6. **Re-run data analysis** (`python3 analyze_tender_data.py`)
7. **Generate embeddings** for enhanced descriptions
8. **Enable AI matching** with improved data

---

*This edge function will transform your dataset from "partially useful" to "production ready"!*
#!/bin/bash

# Process all remaining 334 tenders in controlled batches
echo "🚀 PROCESSING ALL REMAINING 334 TENDERS"
echo "========================================"
echo "This will run in batches to avoid timeouts"
echo ""

# Configuration
BATCH_SIZE=20
DELAY_BETWEEN_BATCHES=15
PYTHON_SCRIPT="firecrawl_batch_enhancer.py"

# Calculate number of batches needed (334 / 20 = ~17 batches)
TOTAL_BATCHES=17

echo "📋 Configuration:"
echo "   Batch size: $BATCH_SIZE tenders"
echo "   Total batches: $TOTAL_BATCHES"
echo "   Delay between batches: $DELAY_BETWEEN_BATCHES seconds"
echo "   Estimated total time: $(($TOTAL_BATCHES * $BATCH_SIZE * 4 / 60)) minutes"
echo ""

# Process batches
for i in $(seq 1 $TOTAL_BATCHES)
do
    echo "================================================"
    echo "📦 BATCH $i/$TOTAL_BATCHES - Starting..."
    echo "Time: $(date '+%H:%M:%S')"
    
    # Run the batch
    python3 $PYTHON_SCRIPT $BATCH_SIZE
    
    # Check remaining count
    REMAINING=$(python3 -c "
import requests
import os
from dotenv import load_dotenv

load_dotenv('tender.env')
SUPABASE_URL = os.getenv('SUPABASE_URL')
SERVICE_ROLE_KEY = os.getenv('SUPABASE_SERVICE_KEY')

headers = {
    'apikey': SERVICE_ROLE_KEY,
    'Authorization': f'Bearer {SERVICE_ROLE_KEY}',
}

response = requests.get(f'{SUPABASE_URL}/rest/v1/tenders?select=count&description=is.null', headers=headers)
remaining = response.json()[0]['count']
print(remaining)
")
    
    echo "📊 Remaining tenders: $REMAINING"
    
    # Break if no more tenders
    if [ "$REMAINING" -eq "0" ]; then
        echo "🎉 All tenders processed!"
        break
    fi
    
    # Delay between batches (except for last batch)
    if [ $i -lt $TOTAL_BATCHES ]; then
        echo "⏳ Waiting $DELAY_BETWEEN_BATCHES seconds before next batch..."
        sleep $DELAY_BETWEEN_BATCHES
    fi
done

echo ""
echo "================================================"
echo "🎉 PROCESSING COMPLETED!"
echo "================================================"

# Final statistics
python3 -c "
import requests
import os
from dotenv import load_dotenv

load_dotenv('tender.env')
SUPABASE_URL = os.getenv('SUPABASE_URL')
SERVICE_ROLE_KEY = os.getenv('SUPABASE_SERVICE_KEY')

headers = {
    'apikey': SERVICE_ROLE_KEY,
    'Authorization': f'Bearer {SERVICE_ROLE_KEY}',
}

total_response = requests.get(f'{SUPABASE_URL}/rest/v1/tenders?select=count', headers=headers)
enhanced_response = requests.get(f'{SUPABASE_URL}/rest/v1/tenders?select=count&description=not.is.null', headers=headers)

total = total_response.json()[0]['count']
enhanced = enhanced_response.json()[0]['count']
progress = enhanced / total * 100

print(f'📊 FINAL STATISTICS:')
print(f'   Total tenders: {total}')
print(f'   Enhanced tenders: {enhanced}')
print(f'   Progress: {progress:.1f}%')
print(f'   Success rate: {enhanced}/{total}')
"

echo ""
echo "💡 Next steps:"
echo "   1. Generate embeddings for enhanced descriptions"
echo "   2. Calculate AI matching scores"
echo "   3. Run data quality analysis"
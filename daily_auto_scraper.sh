#!/bin/bash

# Daily Auto Scraper - SAM.gov + Supabase
# Runs ultra_safe_8_calls.py followed by save_demo_to_supabase.py

set -e  # Exit on any error

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Log file with timestamp
LOG_FILE="logs/daily_scraper_$(date +%Y%m%d).log"
mkdir -p logs

echo "========================================" >> "$LOG_FILE"
echo "Daily Scraper Started: $(date)" >> "$LOG_FILE"
echo "Working Directory: $SCRIPT_DIR" >> "$LOG_FILE"
echo "========================================" >> "$LOG_FILE"

# Function to log with timestamp
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log "🚀 Starting daily SAM.gov scraper..."

# Step 1: Run ultra_safe_8_calls.py with auto-confirm
log "📡 Step 1: Fetching new tenders from SAM.gov..."
if echo "yes" | python3 ultra_safe_8_calls.py >> "$LOG_FILE" 2>&1; then
    log "✅ Step 1 completed successfully"
else
    log "❌ Step 1 failed - SAM.gov scraping error"
    exit 1
fi

# Step 2: Save to Supabase
log "💾 Step 2: Saving tenders to Supabase..."
if python3 save_demo_to_supabase.py >> "$LOG_FILE" 2>&1; then
    log "✅ Step 2 completed successfully"
else
    log "❌ Step 2 failed - Supabase saving error"
    exit 1
fi

log "🎉 Daily scraper completed successfully!"
log "========================================"

echo "Daily scraper completed at $(date)"
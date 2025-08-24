#!/bin/bash

# Setup Daily Cron Job for SAM.gov Scraper
# Runs daily at 9:00 AM

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_PATH="$SCRIPT_DIR"

echo "🔧 Setting up daily cron job for SAM.gov scraper..."
echo "Project path: $PROJECT_PATH"

# Create cron job entry
CRON_JOB="0 9 * * * cd \"$PROJECT_PATH\" && ./daily_auto_scraper.sh"

# Check if cron job already exists
if crontab -l 2>/dev/null | grep -q "daily_auto_scraper.sh"; then
    echo "⚠️  Cron job already exists. Removing old one..."
    # Remove existing cron job
    crontab -l 2>/dev/null | grep -v "daily_auto_scraper.sh" | crontab -
fi

# Add new cron job
echo "➕ Adding new cron job..."
(crontab -l 2>/dev/null; echo "$CRON_JOB") | crontab -

echo "✅ Cron job added successfully!"
echo ""
echo "📅 Schedule: Daily at 9:00 AM"
echo "📄 Command: $CRON_JOB"
echo ""
echo "📋 Current cron jobs:"
crontab -l 2>/dev/null | grep -E "(daily_auto_scraper|#)" || echo "No cron jobs found"
echo ""
echo "🔍 To verify:"
echo "   crontab -l"
echo ""
echo "🗑️  To remove:"
echo "   crontab -e  # then delete the line"
echo ""
echo "📊 Logs will be saved to: $PROJECT_PATH/logs/"
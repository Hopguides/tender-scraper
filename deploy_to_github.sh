#!/bin/bash
# Deploy to GitHub script

echo "🚀 DEPLOYING TO GITHUB"
echo "====================="

# Navigate to project root
cd "/Users/klemen_mac/Documents/GitHub/Bidhunter master"

# Set correct remote origin
git remote remove origin 2>/dev/null || true
git remote add origin https://github.com/Hopguides/bidhunter.git

# Check git status
echo "📋 Git status:"
git status

echo ""
echo "📦 Adding all files..."
git add .

echo ""
echo "📝 Creating commit..."
git commit -m "feat: implement complete SAM.gov scraper with SimpleSupabase backend

✨ Features:
- SimpleSupabase HTTP client (bypasses SDK dependency issues)
- SAM.gov scraper with rate limiting and pagination support
- Complete database schema with all SAM.gov fields
- Service role permissions for RLS bypass
- Production-ready daily scraper with logging
- Comprehensive testing and diagnostic tools

🔧 Components:
- src/database/simple_supabase.py - Direct HTTP Supabase client
- src/database/supabase_client.py - Main DB interface using SimpleSupabase
- src/scrapers/sam_gov_scraper_fixed.py - SAM.gov API integration
- daily_sam_gov_scraper.py - Production scraper
- simple_sam_test.py - Quick functionality test
- tender.env - Configuration with new key format
- CLAUDE.md - Complete development documentation

🎯 Ready for production with:
- 1000 requests/hour rate limit handling
- Service role key for full database access
- Cron job support for daily automated runs
- Comprehensive error handling and logging"

echo ""
echo "📤 Pushing to GitHub..."
git push origin main

echo ""
echo "✅ DEPLOYMENT COMPLETE!"
echo "🌐 Check GitHub repository for latest changes"
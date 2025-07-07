# Claude Memory - Tender Scraper Project

## Project Context
Tender Scraper system for government contracts with SAM.gov and TED integration.

## Key Files to Read First
1. **REQUIREMENTS_CRITICAL.md** - Contains ALL critical information before starting work
2. **docs/integrations/TED_INTEGRATION_GUIDE.md** - TED API implementation guide  
3. **docs/integrations/SAMGOV_INTEGRATION_GUIDE.md** - SAM.gov reference implementation

## Current Status
- ✅ SAM.gov: Fully functional with rate limiting and 24h filters
- ⚠️ TED: Needs query syntax implementation  
- ✅ Database: Supabase fully configured
- ✅ GUI: Streamlit dashboard working
- ✅ CLI: All commands functional

## Critical Configurations
- Environment file: `tender.env` 
- API Keys: SAM.gov and TED configured
- Database: Supabase with sources/tenders/logs tables

## Immediate Priorities
1. Fix TED API query syntax in `src/scrapers/ted_scraper.py`
2. Implement dateutil.parser for SAM.gov date parsing
3. Test production deployment

## Working Directory
`/Users/klemen_mac/Documents/GitHub/Morining briefing/tender-scraper`
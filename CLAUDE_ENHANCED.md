# 🔧 CLAUDE.md - Enhanced Development Documentation

## 📋 Project Overview
This is an enhanced tender/bid scraping system for SAM.gov (US Federal contracts) with full BidHunter SaaS platform schema support.

## 🎯 What We Built

### 1. **Enhanced Database Schema**
Full BidHunter SaaS platform support:
- **companies**: User companies with profiles  
- **company_capabilities**: Granular company skills/certifications  
- **tenders**: Enhanced government contracts (28+ fields)
- **tender_matches**: Pre-calculated AI matches  
- **saved_searches**: User's saved search criteria  
- **ai_conversations**: Chat history with AI assistant  
- **notification_queue**: Email/in-app notifications
- **authorities**: Legacy compatibility (Federal agencies)

### 2. **Enhanced Models & Client**
- **enhanced_models.py**: Pydantic models for full schema
- **enhanced_supabase_client.py**: Advanced operations
- Type-safe data handling with enums
- Vector embeddings support (768 dimensions)
- Advanced validation and transformations

### 3. **Migration System**
- **full_bidhunter_schema.sql**: Complete SQL schema
- **migrate_to_enhanced_schema.py**: Upgrade existing data
- **enhanced_save_to_supabase.py**: New save script
- Backward compatibility maintained

### 4. **AI-Ready Architecture**
- Vector embeddings for semantic search
- AI conversation tracking
- Automatic tender matching
- Company capability analysis
- GPT-4 integration ready

## 🔑 Key Configuration

### Environment Variables (`tender.env`)
```bash
# Supabase
SUPABASE_URL=https://iiuvcxvwzyottissoxks.supabase.co
SUPABASE_KEY=sb_publishable_6TUh_pmD2p0AB6QZg00Avg_BgS5mR9t
SUPABASE_SECRET_KEY=sb_secret_dkhCXJjwX2Nl-6Hvpj59sQ_USM82PVe

# APIs
SAM_GOV_API_KEY=cfIiI2ojQzFDW4mhFfQY1WY5aMiI6FOfvqQkejDs

# AI (for future use)
OPENAI_API_KEY=your_openai_key
```

## 🚀 Running the Enhanced System

### Migration (One-time)
```bash
# 1. Run migration script
python3 migrate_to_enhanced_schema.py

# 2. Manually run SQL in Supabase dashboard:
# Copy contents of schema_migrations/full_bidhunter_schema.sql
```

### Enhanced Scraping
```bash
# Enhanced save script (supports full schema)
python3 enhanced_save_to_supabase.py

# Legacy ultra safe scraper (still works)
echo "yes" | python3 ultra_safe_8_calls.py
```

### Automated Pipeline
```bash
# Update daily_auto_scraper.sh to use enhanced script
./daily_auto_scraper.sh
```

## 🗄️ Enhanced Database Schema

### Core Business Tables
```sql
-- User companies
companies (id, name, description, industry, certifications, ...)

-- Company skills/services
company_capabilities (id, company_id, capability_type, naics_code, ...)

-- Enhanced tenders (28 fields)
tenders (id, external_id, title, agency_name, naics_codes, embedding, ...)

-- AI-calculated matches
tender_matches (id, company_id, tender_id, similarity_score, final_score, ...)
```

### AI & User Experience
```sql
-- User search preferences
saved_searches (id, company_id, keywords, semantic_query, embedding, ...)

-- AI chat history
ai_conversations (id, company_id, tender_id, messages, total_tokens, ...)

-- Notification system
notification_queue (id, company_id, type, title, message, status, ...)
```

### Indexes & Performance
- **Vector indexes**: For semantic search (pgvector)
- **GIN indexes**: For JSONB and array fields
- **Composite indexes**: For common queries
- **Full-text search**: On titles and descriptions

## 🤖 AI Integration Features

### Vector Embeddings
- **Text-embedding-3-small** (768 dimensions)
- Tender descriptions → embeddings
- Company capabilities → embeddings
- Search queries → embeddings
- Semantic similarity matching

### Matching Algorithm
```python
# Business logic implementation
base_score = cosine_similarity(tender_embedding, company_embedding)
naics_bonus = 0.1 if naics_codes_match else 0.0
location_bonus = 0.1 if states_match else 0.0
set_aside_penalty = -0.3 if incompatible else 0.0

final_score = base_score + naics_bonus + location_bonus + set_aside_penalty
```

### GPT-4 Integration Ready
- Conversation tracking
- Token counting
- Cost monitoring
- Context preservation

## 📁 Enhanced Project Structure
```
tender-scraper/
├── src/
│   ├── database/
│   │   ├── enhanced_models.py           # Full schema models
│   │   ├── enhanced_supabase_client.py  # Advanced operations
│   │   ├── simple_supabase.py           # Legacy client
│   │   └── models.py                    # Legacy models
│   └── scrapers/
│       ├── sam_gov_scraper_fixed.py     # Production scraper
│       └── base_scraper.py              # Base class
├── schema_migrations/
│   └── full_bidhunter_schema.sql        # Complete SQL schema
├── enhanced_save_to_supabase.py         # Enhanced save script
├── migrate_to_enhanced_schema.py        # Migration tool
├── ultra_safe_8_calls.py               # Ultra safe scraper
├── daily_auto_scraper.sh               # Automated pipeline
└── tender.env                          # Configuration
```

## 🔄 Enhanced Workflows

### Development Workflow
```bash
# 1. Setup enhanced schema
python3 migrate_to_enhanced_schema.py

# 2. Test enhanced scraping
echo "yes" | python3 ultra_safe_8_calls.py
python3 enhanced_save_to_supabase.py

# 3. Verify data
python3 -c "
from src.database.enhanced_supabase_client import EnhancedSupabaseClient
client = EnhancedSupabaseClient(use_service_role=True)
print('Tenders:', len(client.get_active_tenders(limit=10)))
"
```

### Production Workflow
```bash
# Daily automated scraping
0 9 * * * cd /path/to/tender-scraper && ./daily_auto_scraper.sh
```

### AI Workflow (Future)
```bash
# Generate embeddings for new tenders
python3 generate_embeddings.py

# Calculate matches for companies
python3 calculate_matches.py

# Send notifications
python3 process_notifications.py
```

## ✅ Enhanced Testing Checklist

### Database
- [x] Enhanced schema deployed
- [x] All tables accessible
- [x] Indexes created for performance
- [x] RLS policies configured
- [x] Vector extension enabled

### Scraping
- [x] Enhanced models working
- [x] Enhanced client operations
- [x] Data transformation correct
- [x] Backward compatibility maintained
- [x] Error handling robust

### AI Ready
- [x] Vector columns created
- [x] Embedding storage working
- [x] Similarity search prepared
- [x] Conversation tracking ready
- [x] Match calculation structure

## 🎉 Enhanced Success Metrics

When everything works:
```
✅ Enhanced schema deployed
✅ 8 tables created and accessible
✅ Vector indexes operational
✅ Enhanced models validate data
✅ AI-ready architecture
✅ Backward compatibility maintained
✅ Migration completed successfully
```

## 📝 Enhanced Notes

### Architecture Benefits
- **Scalable**: Supports multi-tenant SaaS
- **AI-Ready**: Vector search and GPT integration
- **Type-Safe**: Pydantic models with validation
- **Performance**: Optimized indexes and queries
- **Flexible**: Backward compatibility maintained

### Migration Strategy
- **Phase 1**: Deploy enhanced schema (non-breaking)
- **Phase 2**: Migrate existing data
- **Phase 3**: Switch to enhanced scripts
- **Phase 4**: Add AI features (embeddings, matching)
- **Phase 5**: Full SaaS platform integration

### Future Enhancements
1. **Embedding Generation**: Auto-embed new tenders
2. **Smart Matching**: AI-powered company-tender matching
3. **Multi-Source**: Add TED, state, local sources
4. **Real-time**: WebSocket notifications
5. **Analytics**: Usage and performance metrics

## 🎯 Quick Start Commands (Enhanced)

```bash
# Migration (one-time)
python3 migrate_to_enhanced_schema.py

# Enhanced scraping
python3 enhanced_save_to_supabase.py

# Test enhanced client
python3 -c "
from src.database.enhanced_supabase_client import EnhancedSupabaseClient
client = EnhancedSupabaseClient(use_service_role=True)
print('Health check:', client.health_check())
print('Active tenders:', len(client.get_active_tenders(limit=5)))
"

# Check schema
python3 get_complete_schema.py
```

---

**Last updated:** 2025-08-01  
**Version:** 2.0 Enhanced  
**Schema:** Full BidHunter SaaS Platform
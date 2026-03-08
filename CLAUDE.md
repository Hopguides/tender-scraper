# CLAUDE.md — BidHunter PoC Rebuild (Netlify Edition)

REPO: github.com/Hopguides/tender-scraper
DEPLOY: Netlify (integrated in Claude Code)
DB: Netlify DB (Neon PostgreSQL)
PURPOSE: Legal evidence — rebuild = proof that work was done and works.

## PLATFORM: NETLIFY

Why Netlify:
- Background Functions = 15 min timeout for scrapers
- Scheduled Functions = built-in CRON for daily scraping
- Netlify DB = Neon PostgreSQL, no separate DB service
- Already in Claude Code, deploy from same terminal

## Architecture

```
bidhunter-poc/
├── netlify/functions/
│   ├── scrape-sam-gov.mts          ← SAM.gov API
│   ├── scrape-florida.mts          ← Static FL scrapers
│   ├── api-opportunities.mts       ← Search API for frontend
│   ├── api-profile.mts             ← User profile CRUD
│   ├── scrape-all-background.mts   ← Background: 15 min full scrape
│   └── scrape-scheduled.mts        ← Scheduled: daily CRON
├── src/
│   ├── App.tsx
│   ├── pages/
│   │   ├── Dashboard.tsx           ← Search + filter
│   │   ├── Matches.tsx             ← AI match results
│   │   ├── Profile.tsx             ← Company profile
│   │   └── Admin.tsx               ← Scraper admin
│   └── main.tsx
├── netlify.toml
├── .env
└── CLAUDE.md
```

## Netlify Functions Format

```typescript
import type { Context, Config } from "@netlify/functions";
import { neon } from "@netlify/neon";

export default async (req: Request, context: Context) => {
  const sql = neon();
  return new Response(JSON.stringify({ success: true }));
};

export const config: Config = {
  path: "/api/scrape/sam-gov"
};
```

## Netlify DB (Neon PostgreSQL)

```typescript
import { neon } from "@netlify/neon";
const sql = neon();

const tenders = await sql("SELECT * FROM tenders WHERE active = true LIMIT 25");
await sql(`INSERT INTO tenders (external_id, title, source_url, source_system)
           VALUES ($1, $2, $3, $4)`, [id, title, url, 'sam_gov']);
```

## Environment Variables

```
SAM_GOV_API_KEY=cfIiI2ojQzFDW4mhFfQY1WY5aMiI6FOfvqQkejDs
OPENROUTER_API_KEY=sk-or-xxx
GEMINI_API_KEY=AIzaSyDNjWqfeQYfzpABEGTHTduqhlBxwpP4SA4
# NETLIFY_DATABASE_URL is auto-provisioned by @netlify/neon
```

## Key API Keys

- SAM.gov: cfIiI2ojQzFDW4mhFfQY1WY5aMiI6FOfvqQkejDs
- Supabase URL: https://iiuvcxvwzyottissoxks.supabase.co
- Supabase Service Role: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlpdXZjeHZ3enlvdHRpc3NveGtzIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1MDg2MTk1OSwiZXhwIjoyMDY2NDM3OTU5fQ.F5XIAReidT4rxEtuPfqsX3PDgsQ7DHPZf3KW4U3Caps

## DB Schema

Full schema in: schema_migrations/full_bidhunter_schema.sql
Key tables: tenders, companies, company_capabilities, tender_matches, saved_searches

## Stil

- Brez pozdravov
- Brez emoji
- Jedrnato in direktno
- Samo potrebne informacije
- MVP first — ugliest working version

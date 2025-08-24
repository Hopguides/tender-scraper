# 📊 Supabase Database Export Guide

Korak-za-korakom navodila za izvoz SQL sheme iz Supabase baze podatkov.

## 🎯 Pregled

Ta priročnik opisuje, kako izvoziti popolno SQL shemo iz Supabase, vključno z:
- Dejanskimi table strukturami
- Indeksi in omejitvami
- RLS policies
- Custom funkcijami in triggerji
- Vzorčnimi podatki

## 📋 Predpogoji

### 1. Okolje
```bash
# Preveri, da si v pravilni mapi
cd /Users/klemen_mac/Documents/GitHub/Bidhunter\ master/tender-scraper

# Preveri, da imaš Python dependencies
pip install requests python-dotenv
```

### 2. Konfiguracija
Preveri, da imaš `tender.env` datoteko z:
```bash
SUPABASE_URL=https://iiuvcxvwzyottissoxks.supabase.co
SUPABASE_SERVICE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

## 🚀 Izvoz SQL sheme

### Metoda 1: Hiter izvoz (priporočeno)

```bash
# Zaženi izboljšan export script
python3 export_improved_schema.py
```

**Rezultat:**
- Generira datoteko: `supabase_improved_export_YYYYMMDD_HHMMSS.sql`
- Velikost: ~80-100KB
- Vsebuje: dejanske table strukture + vzorčne podatke

### Metoda 2: Osnovni izvoz

```bash
# Zaženi osnovni export script
python3 export_database_schema.py
```

**Rezultat:**
- Generira datoteko: `supabase_schema_export_YYYYMMDD_HHMMSS.sql`
- Velikost: ~10-15KB
- Vsebuje: generične table strukture

## 📁 Kaj dobite v SQL datoteki

### ✅ Improved Export (priporočeno)
```sql
-- ACTUAL DATABASE DATA SUMMARY
-- Total Tenders: 398
-- Total Companies: 3
-- Total Capabilities: 107

-- TABLE DEFINITIONS (Based on Actual Structure)
CREATE TABLE IF NOT EXISTS public.tenders (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    -- ... dejanski stolpci iz baze
);

-- PERFORMANCE INDEXES
CREATE INDEX IF NOT EXISTS idx_tenders_embedding 
ON public.tenders USING ivfflat(embedding vector_cosine_ops);

-- ROW LEVEL SECURITY
ALTER TABLE public.tenders ENABLE ROW LEVEL SECURITY;

-- CUSTOM FUNCTIONS
CREATE OR REPLACE FUNCTION cosine_similarity(a vector, b vector)
RETURNS float AS $$...

-- SAMPLE DATA (Commented out)
-- INSERT INTO public.tenders VALUES (...);
```

## 🔧 Troubleshooting

### Problem: "Error querying table"
```bash
# Preveri service role key
echo $SUPABASE_SERVICE_KEY

# Preveri povezavo
curl -H "Authorization: Bearer $SUPABASE_SERVICE_KEY" \
     -H "apikey: $SUPABASE_SERVICE_KEY" \
     "https://iiuvcxvwzyottissoxks.supabase.co/rest/v1/tenders?limit=1"
```

### Problem: "Module not found"
```bash
# Namesti dependencies
pip install requests python-dotenv

# Ali z conda
conda install requests python-dotenv
```

### Problem: "Permission denied"
```bash
# Preveri RLS policies v Supabase
# Service role mora imeti bypass permissions
```

## 🎯 Uporaba izvožene SQL datoteke

### Import v novo Supabase projekt
1. Odidi na Supabase Dashboard
2. SQL Editor
3. Kopiraj vsebino izvožene datoteke
4. Zaženi SQL

### Import v lokalno PostgreSQL
```bash
# Če imaš lokalno PostgreSQL
psql -d your_database -f supabase_improved_export_20250817_131312.sql
```

### Import preko CLI (če imaš geslo)
```bash
# Samo če uspeš linked project
supabase db reset
supabase db push
```

## 📊 Verification

Po importu preveri:

```sql
-- Preveri tabele
SELECT table_name, table_rows 
FROM information_schema.tables 
WHERE table_schema = 'public';

-- Preveri podatke
SELECT COUNT(*) FROM tenders;
SELECT COUNT(*) FROM company_capabilities;

-- Preveri indekse
SELECT indexname FROM pg_indexes 
WHERE tablename IN ('tenders', 'company_capabilities');

-- Preveri RLS
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE schemaname = 'public';
```

## 🔄 Avtomatizacija

### Dodaj v cron job
```bash
# Dodaj v crontab za tedenski izvoz
crontab -e

# Dodaj vrstico (vsak petek ob 2:00)
0 2 * * 5 cd /path/to/tender-scraper && python3 export_improved_schema.py
```

### Git backup
```bash
# Dodaj izvožene datoteke v git
git add supabase_improved_export_*.sql
git commit -m "Database schema backup $(date +%Y-%m-%d)"
git push
```

## 📝 Best Practices

### 1. Redni izvozi
- **Tedensko** - pred večjimi spremembami
- **Pred deployment** - vedno backup
- **Po migraciji** - preveri novo stanje

### 2. Poimenovanje datotek
Format: `supabase_improved_export_YYYYMMDD_HHMMSS.sql`
- Omogoča kronološko sortiranje
- Preprečuje prepisovanje
- Jasno identificira verzijo

### 3. Version control
```bash
# Obdrži zadnjih 5 izvozov
ls -t supabase_*_export_*.sql | tail -n +6 | xargs rm

# Periodično cleanup
find . -name "supabase_*_export_*.sql" -mtime +30 -delete
```

## 🚨 Security Notes

### Sensitive data
- Service role key = polni dostop
- Nikoli ne committaj `.env` datotek
- Redni key rotation

### SQL injection
- Scripts uporabljajo parameterized queries
- Service role bypassa RLS - pazljivo ravnanje

## 📞 Support

Če imaš težave:

1. **Preveri error log** - script izpiše detailed errors
2. **Validiraj credentials** - test API connection 
3. **Check table permissions** - RLS policies
4. **Verify network** - firewall, VPN issues

---

## 🎯 Quick Reference

```bash
# Osnovni workflow
cd tender-scraper
python3 export_improved_schema.py

# Rezultat
ls -la supabase_improved_export_*.sql

# Import test
head -20 supabase_improved_export_*.sql
```

**Tipična velikost datotek:**
- Improved export: 80-100KB
- Basic export: 10-15KB  
- Z vzorčnimi podatki: 100-200KB

**Čas izvoza:**
- Majhne baze (<1000 records): 30-60 sekund
- Srednje baze (1000-10000): 2-5 minut
- Velike baze (>10000): 5-15 minut

---

*Zadnja posodobitev: 17. avgust 2025*
*Verzija: 2.0 (Improved Export)*
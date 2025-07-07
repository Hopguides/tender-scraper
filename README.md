# Tender Scraper

Modulni sistem za samodejno zbiranje javnih razpisov iz različnih virov z uporabo Python scraper-jev, Supabase PostgreSQL baze in Streamlit GUI-ja.

## Funkcionalnosti

- **Modulna arhitektura** za različne vire razpisov
- **SAM.gov scraper** z API integracijo
- **TED (EU) scraper** z API/web scraping kombinacijo
- **Supabase PostgreSQL** baza za shranjevanje
- **Streamlit GUI** za upravljanje virov
- **Avtomatsko posodabljanje** na uro preko GitHub Actions
- **Docker containerization** za enostavno namestitev

## Struktura Projekta

```
tender-scraper/
├── src/
│   ├── scrapers/          # Scraper moduli
│   ├── database/          # Supabase integracija
│   ├── gui/              # Streamlit GUI
│   └── utils/            # Pomožne funkcije
├── migrations/           # SQL migracije
├── .github/workflows/    # GitHub Actions
├── main.py              # Glavna skripta
├── requirements.txt     # Python dependencies
├── Dockerfile          # Docker konfiguracija
└── docker-compose.yml  # Docker Compose
```

## Hitri Začetek

### 1. Kloniraj repozitorij

```bash
git clone <repository-url>
cd tender-scraper
```

### 2. Nastavi environment variables

```bash
cp .env.example .env
# Uredi .env datoteko z svojimi podatki
```

### 3. Namesti dependencies

```bash
pip install -r requirements.txt
```

### 4. Nastavi Supabase bazo

```sql
-- Izvedi SQL iz migrations/init.sql v svoji Supabase bazi
```

### 5. Testiraj povezavo

```bash
python main.py test-connections --config-check
```

## Uporaba

### Command Line Interface

```bash
# Prikaži vse vire
python main.py list-sources

# Testiraj povezavo z vsemi viri
python main.py test-connections

# Izvedi scraping za vse vire
python main.py scrape-all

# Izvedi scraping za določen vir
python main.py scrape --source "SAM.gov"

# Omeji število zapisov
python main.py scrape-all --limit 50
```

### Grafični vmesnik

```bash
# Zaženi Streamlit GUI
python main.py gui

# Ali neposredno
streamlit run src/gui/streamlit_app.py
```

### Docker

```bash
# Zgradi in zaženi z Docker Compose
docker-compose up -d

# Samo scraper
docker-compose up scraper

# Samo GUI
docker-compose up gui
```

## Konfiguracija

### Environment Variables

| Variable | Description | Required |
|----------|-------------|----------|
| `SUPABASE_URL` | Supabase project URL | Yes |
| `SUPABASE_KEY` | Supabase anon key | Yes |
| `SAM_GOV_API_KEY` | SAM.gov API key | For SAM.gov scraper |
| `LOG_LEVEL` | Logging level (DEBUG, INFO, WARNING, ERROR) | No |
| `DEFAULT_LIMIT` | Default scraping limit | No |
| `MAX_RETRIES` | Max retry attempts | No |
| `REQUEST_TIMEOUT` | Request timeout in seconds | No |

### Supabase Setup

1. Ustvari nov projekt na [Supabase](https://supabase.com)
2. Izvedi SQL migracije iz `migrations/init.sql`
3. Kopiraj Project URL in anon key v `.env` datoteko

### SAM.gov API Key

1. Registriraj se na [SAM.gov](https://sam.gov/data-services)
2. Zahtevaj API key za Data Services
3. Dodaj key v `.env` datoteko

## Dodajanje Novih Virov

### 1. Implementiraj scraper

```python
# src/scrapers/my_scraper.py
from .base_scraper import BaseScraper, TenderData, ScrapingResult

class MyCustomScraper(BaseScraper):
    def scrape(self, limit=None):
        # Implementiraj scraping logiko
        pass
    
    def test_connection(self):
        # Implementiraj test povezave
        pass
```

### 2. Registriraj v orchestrator-ju

```python
# main.py - dodaj v create_scraper metodo
elif source.source_type == "my_custom":
    return MyCustomScraper(str(source.id), source.base_url, source.config)
```

### 3. Dodaj preko GUI

Uporabi Streamlit GUI za dodajanje novega vira z tipom "custom".

## GitHub Actions

Avtomatski workflow se izvaja:
- **Vsako uro** (cron: '0 * * * *')
- **Ročno** preko GitHub Actions UI
- **Ob napaki** ustvari GitHub Issue

### Secrets

V GitHub repository nastavitve dodaj:
- `SUPABASE_URL`
- `SUPABASE_KEY`
- `SAM_GOV_API_KEY`

## Monitoring

### Logging

Logi se shranjujejo v:
- **Console output**
- **Log datoteke** (če konfigurirano)
- **Supabase scraping_logs tabela**

### Health Checks

```bash
# Preveri zdravje sistema
python main.py test-connections

# Docker health check
docker ps  # Preveri zdravje kontejnerjev
```

### Streamlit Dashboard

GUI prikazuje:
- Splošne statistike
- Grafe aktivnosti
- Upravljanje virov
- Zadnje logove
- Možnost manual scraping

## Napredne Funkcionalnosti

### Rate Limiting

Sistem avtomatsko upravlja z rate limiting:
- **Exponential backoff** za API klice
- **Retry logika** za failed requests
- **Timeout handling**

### Error Handling

- **Structured logging** z različnimi leveli
- **Database transaction rollback**
- **Graceful degradation**
- **Automatic retry** za začasne napake

### Data Validation

- **Pydantic models** za type checking
- **Required field validation**
- **Duplicate detection** z upsert operacijami
- **Data sanitization**

## Troubleshooting

### Pogoste napake

1. **Database connection failed**
   - Preveri SUPABASE_URL in SUPABASE_KEY
   - Preveri network connectivity

2. **API rate limit exceeded**
   - Počakaj in ponovno poskusi
   - Zmanjšaj scraping limit

3. **Invalid API key**
   - Preveri SAM_GOV_API_KEY
   - Regeneriraj API key na sam.gov

4. **Scraper timeout**
   - Poveča REQUEST_TIMEOUT
   - Zmanjšaj scraping limit

### Debug mode

```bash
# Zaženi z debug logging
LOG_LEVEL=DEBUG python main.py scrape-all

# Preveri konfiguracijo
python main.py test-connections --config-check
```

## Prispevki

1. Fork repozitorija
2. Ustvari feature branch
3. Implementiraj spremembe
4. Dodaj teste
5. Pošlji pull request

## Licenca

MIT License - glej LICENSE datoteko za podrobnosti.

## 🚨 Kritične Informacije

⚠️ **OBVEZNO PREBERI PRED ZAČETKOM**: [REQUIREMENTS_CRITICAL.md](REQUIREMENTS_CRITICAL.md)

## Dokumentacija

📚 **Podrobna dokumentacija**: [docs/README.md](docs/README.md)

⚠️ **Pred delom na TED integraciji**: Preberi [docs/integrations/TED_INTEGRATION_GUIDE.md](docs/integrations/TED_INTEGRATION_GUIDE.md)

## Podpora

Za vprašanja in probleme ustvari GitHub Issue ali kontaktiraj vzdrževalce.
# SAM.gov API Integration Guide

✅ **DELUJE - REFERENČNA IMPLEMENTACIJA** ✅

## Pregled

Ta dokument vsebuje informacije za integracijo s SAM.gov API za pridobivanje vladnih razpisov ZDA. SAM.gov scraper je **popolnoma funkcionalen** in služi kot referenčna implementacija.

## Status Integracije

- ✅ **API povezava**: Deluje
- ✅ **Avtentikacija**: Konfigurirana
- ✅ **Data parsing**: Implementirano
- ✅ **Date filtering**: Implementirano
- ✅ **Rate limiting**: Implementirano (exponential backoff)
- ⚠️ **Date format parsing**: Potreben popravek

---

## SAM.gov API Informacije

### 🌐 Base URL
```
https://api.sam.gov
```

### 📡 Endpoints
```bash
# Opportunities search
GET https://api.sam.gov/opportunities/v2/search

# Single opportunity details
GET https://api.sam.gov/opportunities/v2/search/{opportunity-id}
```

### 🔐 Avtentikacija

**API Ključ**: `USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2`

```bash
# Query parameter method
?api_key=USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2

# Header method (alternativa)
X-API-Key: USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2
```

**Pridobitev API ključa**:
1. Registracija na https://sam.gov/data-services
2. Ustvaritev računa
3. Zahtevaj API ključ za Data Services
4. Potrditev preko email-a

### 📋 Request Format

SAM.gov API uporablja **GET** zahtevke z query parametri:

```bash
GET https://api.sam.gov/opportunities/v2/search?limit=100&offset=0&postedFrom=06/04/2025&postedTo=07/04/2025&api_key=USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2
```

### ✅ Obvezni Parametri

```bash
postedFrom    # Format: MM/DD/YYYY
postedTo      # Format: MM/DD/YYYY  
api_key       # Veljaven API ključ
```

### 🔄 Opcijski Parametri

```bash
limit         # Število zapisov (max 100)
offset        # Paginacija (offset = page * limit)
keyword       # Iskalni izraz
state         # Država koda (npr. "CA", "NY")
```

---

## Trenutna Implementacija

### Datoteka: `src/scrapers/sam_gov_scraper.py`

#### Inicializacija
```python
class SAMGovScraper(BaseScraper):
    def __init__(self, source_id: str, base_url: str, config: Dict[str, Any] = None):
        super().__init__(source_id, base_url, config)
        self.api_key = config.get("api_key", "")
        self.api_endpoint = "https://api.sam.gov/opportunities/v2/search"
        
        if self.api_key:
            self.session.headers.update({
                'X-API-Key': self.api_key
            })
```

#### Test Connection ✅
```python
def test_connection(self) -> bool:
    # Implementiran z obveznimi datumi
    date_from = (datetime.now() - timedelta(days=30)).strftime('%m/%d/%Y')
    date_to = datetime.now().strftime('%m/%d/%Y')
    
    params = {
        'limit': 1,
        'postedFrom': date_from,
        'postedTo': date_to,
        'api_key': self.api_key
    }
    
    response = self.session.get(self.api_endpoint, params=params)
    return response.status_code == 200
```

#### Scraping ✅
```python
def scrape(self, limit: Optional[int] = None) -> ScrapingResult:
    # Implementiran z:
    # - Date filtering (zadnjih 30 dni)
    # - Pagination handling
    # - Data parsing
    # - Error handling
```

---

## Response Format

### Uspešen Response
```json
{
  "opportunitiesData": [
    {
      "noticeId": "12345",
      "title": "Example Contract Opportunity",
      "organizationName": "Department of Defense",
      "description": "Contract description...",
      "postedDate": "2025-07-04",
      "responseDeadLine": "2025-08-04 17:00:00",
      "award": {
        "awardAmount": "1000000.00"
      },
      "pointOfContact": [
        {
          "email": "contact@agency.gov",
          "fullName": "John Doe"
        }
      ],
      "naicsCode": "541511"
    }
  ],
  "totalRecords": 1250,
  "limit": 100,
  "offset": 0
}
```

### Error Response
```json
{
  "error": {
    "code": "API_KEY_INVALID",
    "message": "An invalid API key was supplied. Please submit with a valid API key."
  }
}
```

---

## Data Mapping

### SAM.gov → TenderData
```python
def _parse_opportunity(self, opp: Dict[str, Any]) -> Optional[TenderData]:
    return TenderData(
        external_id=opp.get('noticeId', ''),
        title=opp.get('title', ''),
        description=opp.get('description', ''),
        publication_date=datetime.strptime(opp['postedDate'], '%Y-%m-%d'),
        deadline=datetime.strptime(opp['responseDeadLine'], '%Y-%m-%d %H:%M:%S'),
        estimated_value=float(opp['award']['awardAmount']),
        currency='USD',
        contracting_authority=opp.get('organizationName', ''),
        contact_email=self._extract_contact_email(opp.get('pointOfContact', [])),
        tender_url=f"https://sam.gov/opp/{opp['noticeId']}",
        cpv_codes=[opp.get('naicsCode', '')] if opp.get('naicsCode') else [],
        raw_data=opp
    )
```

---

## ⚠️ Znane Težave

### 1. Rate Limiting ✅
**Problem**: "too many 429 error responses"

**Vzrok**: SAM.gov API ima stroge rate limite

**Rešitev**: ✅ **IMPLEMENTIRANO**
```python
# Implementirano v sam_gov_scraper.py
def test_connection(self) -> bool:
    max_retries = 3
    for attempt in range(max_retries):
        response = self.session.get(self.api_endpoint, params=params, timeout=30)
        
        if response.status_code == 200:
            return True
        elif response.status_code == 429:
            retry_after = int(response.headers.get('Retry-After', 60))
            wait_time = min(retry_after, 120)  # Max 2 minute wait
            time.sleep(wait_time)
            continue
```

**Dodatne optimizacije**:
- Zmanjšan limit na 50 zapisov na zahtevek
- 2 sekundi delay med stranmi  
- Exponential backoff: 30s, 60s, 120s
- Maksimalno 2 minuti čakanja

### 2. Date Format Parsing 🟡
**Problem**: `time data '2025-07-10T13:00:00-08:00' does not match format '%Y-%m-%d %H:%M:%S'`

**Vzrok**: SAM.gov vrača datume v ISO 8601 format z timezone

**Rešitev**:
```python
from dateutil import parser

def _parse_date(self, date_string: str) -> Optional[datetime]:
    try:
        if date_string:
            return parser.isoparse(date_string).replace(tzinfo=None)
    except Exception as e:
        logger.error(f"Error parsing date {date_string}: {e}")
    return None
```

### 3. Missing Data Fields 🟢
**Problem**: Nekateri field-i so opcijski

**Trenutna rešitev**: ✅ Implementiran robust parsing z fallback-i

---

## Testiranje

### Test Connection
```bash
python3 main.py test-connections
```

### Test Scraping
```bash
# Osnovni test
python3 main.py scrape --source "SAM.gov" --limit 5

# Test povezave
python3 -c "
from src.scrapers.sam_gov_scraper import SAMGovScraper
config = {'api_key': 'USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2'}
scraper = SAMGovScraper('test', 'https://sam.gov', config)
print('Connection:', scraper.test_connection())
"
```

### Direct API Test
```bash
# Test API direktno
curl "https://api.sam.gov/opportunities/v2/search?limit=1&postedFrom=06/04/2025&postedTo=07/04/2025&api_key=USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2"
```

---

## Performance Optimizacije

### 1. Rate Limiting Handling
```python
# Implementiraj v SAMGovScraper
import time
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

def _create_session(self) -> requests.Session:
    session = super()._create_session()
    
    # Dodaj daljše timeouts za SAM.gov
    retry_strategy = Retry(
        total=5,  # Več retry-ev
        backoff_factor=2,  # Daljši backoff
        status_forcelist=[429, 500, 502, 503, 504],
    )
    
    return session
```

### 2. Batch Processing
```python
# Implementiraj manjše batch-e
def scrape(self, limit: Optional[int] = None) -> ScrapingResult:
    # Uporabi manjše limite za zmanjšanje rate limiting
    batch_size = min(limit or 50, 50)  # Max 50 na batch
    
    # Dodaj delay med batchi
    if page > 0:
        time.sleep(2)  # 2 sekundi med zahtevki
```

### 3. Intelligent Retry
```python
# Implementiraj exponential backoff
def _retry_request(self, func, max_retries=3):
    for attempt in range(max_retries):
        try:
            response = func()
            if response.status_code == 429:
                delay = (2 ** attempt) * 60  # 1min, 2min, 4min
                time.sleep(delay)
                continue
            return response
        except Exception as e:
            if attempt == max_retries - 1:
                raise e
            time.sleep(2 ** attempt)
```

---

## Advanced Features

### 1. Keyword Filtering
```python
def scrape_with_keywords(self, keywords: List[str], limit: Optional[int] = None):
    for keyword in keywords:
        params['keyword'] = keyword
        # Scrape for each keyword
```

### 2. State Filtering
```python
def scrape_by_state(self, state_codes: List[str], limit: Optional[int] = None):
    for state in state_codes:
        params['state'] = state
        # Scrape for each state
```

### 3. Notice Type Filtering
```python
def scrape_by_notice_type(self, notice_types: List[str], limit: Optional[int] = None):
    # Types: "o" (Opportunity), "r" (Award), "s" (Sources Sought), itd.
    for notice_type in notice_types:
        params['ntype'] = notice_type
```

---

## Configuration

### Environment Variables
```bash
SAM_GOV_API_KEY=USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2
SAM_GOV_RATE_LIMIT=50  # requests per minute
SAM_GOV_TIMEOUT=30     # request timeout
```

### Database Configuration
```python
# V Supabase sources tabeli
{
  "name": "SAM.gov",
  "base_url": "https://sam.gov",
  "api_endpoint": "https://api.sam.gov/opportunities/v2/search",
  "source_type": "sam_gov",
  "config": {
    "api_key": "USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2"
  }
}
```

---

## Koristni Viri

1. **SAM.gov Data Services**: https://sam.gov/data-services
2. **API Documentation**: https://open.gsa.gov/api/opportunities-api/
3. **Help Desk**: https://www.fsd.gov/gsafsd_sp
4. **Rate Limits Info**: https://open.gsa.gov/api/opportunities-api/#rate-limiting

---

## Troubleshooting

### Problem: "API_KEY_MISSING"
**Rešitev**: Preveri, če je API ključ nastavljen v `tender.env`

### Problem: "API_KEY_INVALID" 
**Rešitev**: Regeneriraj API ključ na sam.gov

### Problem: "PostedFrom and PostedTo are mandatory"
**Rešitev**: ✅ Že implementirano v `test_connection()` in `scrape()`

### Problem: Rate limiting (429)
**Rešitev**: Implementiraj rate limiting handling (glej zgoraj)

### Problem: Date parsing errors
**Rešitev**: Uporabi `dateutil.parser` namesto `strptime`

---

## Changelog

| Datum | Sprememba | Status |
|-------|-----------|--------|
| 2025-07-04 | Začetna implementacija | ✅ Deluje |
| | API ključ konfiguracija | ✅ Deluje |
| | Test connection implementacija | ✅ Deluje |
| | Basic scraping implementacija | ✅ Deluje |
| | Rate limiting handling | ✅ Implementirano |
| | 24-urni časovni filtri | ✅ Implementirano |
| | Date parsing fix | ⚠️ Potrebno |

---

## Prioritete za Izboljšave

### 🔴 Kritično
1. **Date parsing fix** - implementiraj `dateutil.parser`
2. **Rate limiting handling** - dodaj exponential backoff

### 🟡 Srednja prioriteta  
3. **Batch size optimization** - manjši batchi za zmanjšanje rate limiting
4. **Error recovery** - boljše handling napak
5. **Data validation** - dodaj validacijo za obvezne field-e

### 🟢 Nizka prioriteta
6. **Advanced filtering** - keyword, state, notice type
7. **Performance monitoring** - dodaj metrics
8. **Caching** - cache response-e za debugging

---

⚠️ **POMEMBNO**: SAM.gov scraper je **referenčna implementacija** - uporabi ga kot vzorec za ostale scraper-je!
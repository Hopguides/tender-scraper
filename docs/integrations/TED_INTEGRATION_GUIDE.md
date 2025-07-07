# TED API v3 Integration Guide

⚠️ **OBVEZNO BRANJE PRED SPREMINJANJEM TED SCRAPER-JA** ⚠️

## Pregled

Ta dokument vsebuje ključne informacije za integracijo s TED (Tenders Electronic Daily) API v3. Preberi ga pred začetkom dela na TED scraper-ju.

## Status Integracije

- ✅ **Osnovna povezava**: Deluje
- ⚠️ **Query syntax**: Potrebna implementacija
- ⚠️ **Data parsing**: Potrebna implementacija
- ✅ **API endpoint**: Konfiguriran

---

## TED API v3 Ključne Informacije

### 🌐 Base URL
```
https://api.ted.europa.eu
```

### 📡 Endpoints
```bash
# Search endpoint
POST https://api.ted.europa.eu/v3/notices/search

# Detail endpoint  
GET https://api.ted.europa.eu/v3/notices/{notice-id}

# Swagger dokumentacija
https://api.ted.europa.eu/swagger
```

### 🔐 Avtentikacija

**API Ključ**: `53d4e768c7f54a749c9f1fac197389c1`

```bash
# Header format
X-API-Key: 53d4e768c7f54a749c9f1fac197389c1
```

**Pomembno**: 
- API ključ **NI potreben** za search operacije (anonymous access)
- API ključ **JE potreben** za oddajo, upravljanje, validacijo

### 📋 Request Format

TED API v3 zahteva **POST** zahtevke z JSON payload:

```json
{
  "query": "query_string",
  "fields": ["field1", "field2"],
  "pageSize": 20,
  "pageNum": 0
}
```

### ⚠️ Znane Težave

#### 1. Query Syntax
TED API uporablja specifično query syntax, ki **NI** standardni Lucene format:

```bash
❌ NE DELUJE:
- "*" (wildcard)
- "ND:[* TO *]" (range)
- "tender" (simple term)
- "ND:tender" (field:term)

✅ POTREBNO RAZISKATI:
- Pravi format za query syntax
- Veljavni field names
- Comparison operators
```

#### 2. Required Fields
API zahteva obvezne parametre:
- `query` - mora biti neprazen
- `fields` - mora biti neprazen array

#### 3. Error Responses
```json
{
  "message": "Syntax error in expert query...",
  "error": {
    "type": "QUERY_SYNTAX_ERROR",
    "location": {...}
  }
}
```

---

## Trenutna Implementacija

### Datoteka: `src/scrapers/ted_scraper.py`

```python
class TEDScraper(BaseScraper):
    def __init__(self, source_id: str, base_url: str, config: Dict[str, Any] = None):
        # API setup
        self.search_url = "https://api.ted.europa.eu/v3/notices/search"
        self.api_key = config.get("api_key", "")
        
        # Headers
        headers = {
            'Accept': 'application/json',
            'Content-Type': 'application/json'
        }
        if self.api_key:
            headers['X-API-Key'] = self.api_key
```

### Test Connection Method
```python
def test_connection(self) -> bool:
    # Trenutno preverja osnovni TED portal
    # POTREBNO: Implementirati pravi API test
    basic_response = self.session.get("https://ted.europa.eu")
    return basic_response.status_code == 200
```

---

## Naloge za Implementacijo

### 🔴 Kritično (mora biti narejeno)

1. **Raziskaj Query Syntax**
   - Preveri https://api.ted.europa.eu/swagger
   - Najdi delujočo query syntax
   - Implementiraj osnovne search parametre

2. **Implementiraj test_connection()**
   ```python
   def test_connection(self) -> bool:
       # TODO: Implementiraj pravi API test
       payload = {
           "query": "PRAVILNA_QUERY_SYNTAX", 
           "fields": ["VELJAVNI_FIELD"]
       }
       response = self.session.post(self.search_url, json=payload)
       return response.status_code == 200
   ```

3. **Implementiraj scrape() metodo**
   - Pridobi seznam razpisov
   - Parse JSON response
   - Mapiraj na TenderData model

### 🟡 Srednja prioriteta

4. **Data Mapping**
   - Mapiraj TED fields na naš TenderData model
   - Implementiraj `_parse_ted_notice()` metodo
   - Dodaj error handling za manjkajoče podatke

5. **Pagination**
   - Implementiraj page-by-page scraping
   - Upravljaj z `pageSize` in `pageNum`

### 🟢 Nizka prioriteta

6. **Advanced Features**
   - Date filtering za zadnje objave
   - CPV code filtering
   - Country/region filtering

---

## Testiranje

### Direktni API Testi

```bash
# Test osnovne povezljivosti
curl -X POST -H "Content-Type: application/json" \
  -d '{"query":"QUERY","fields":["FIELD"]}' \
  "https://api.ted.europa.eu/v3/notices/search"

# Z API ključem
curl -X POST -H "Content-Type: application/json" \
  -H "X-API-Key: 53d4e768c7f54a749c9f1fac197389c1" \
  -d '{"query":"QUERY","fields":["FIELD"]}' \
  "https://api.ted.europa.eu/v3/notices/search"
```

### Python Test Script

```python
import requests

url = "https://api.ted.europa.eu/v3/notices/search"
headers = {
    'Content-Type': 'application/json',
    'X-API-Key': '53d4e768c7f54a749c9f1fac197389c1'
}

# Poskusi različne query format-e
queries = [
    {"query": "...", "fields": ["..."]},
    # Dodaj različne možnosti
]

for payload in queries:
    response = requests.post(url, json=payload, headers=headers)
    print(f"Query: {payload}")
    print(f"Status: {response.status_code}")
    print(f"Response: {response.text[:200]}")
    print("-" * 50)
```

---

## Koristni Viri

1. **Glavna Dokumentacija**: https://api.ted.europa.eu/swagger
2. **TED Portal**: https://ted.europa.eu
3. **API Migration Guide**: Prehod z v2 na v3 (do 30.9.2025)
4. **Support**: EU TED Help Desk

---

## Struktura Response-a

Ko API začne delovati, pričakuj JSON response v tej obliki:

```json
{
  "results": [
    {
      "noticeId": "...",
      "title": "...",
      "publicationDate": "...",
      "deadline": "...",
      "contractingAuthority": "...",
      "estimatedValue": "...",
      "currency": "...",
      "cpvCodes": [...],
      "description": "...",
      "contactEmail": "...",
      "noticeUrl": "..."
    }
  ],
  "totalResults": 1234,
  "pageSize": 20,
  "pageNum": 0
}
```

---

## Dodatne Opombe

### Rate Limiting
- TED API ima rate limiting
- Implementiraj exponential backoff
- Uporabi obstoječe retry mehanizme iz `base_scraper.py`

### Error Handling
- Handle `QUERY_SYNTAX_ERROR`
- Handle `VALIDATION_ERROR`
- Log vse API responses za debugging

### Data Quality
- TED podatki so v več jezikih
- Nekateri field-i so opcijski
- Implementiraj robust parsing z fallback-i

---

## Changelog

| Datum | Sprememba | Avtor |
|-------|-----------|-------|
| 2025-07-04 | Začetna dokumentacija | Claude |
| | TED v3 API raziskovanje | |
| | Konfiguracija endpointov | |

---

⚠️ **POMEMBNO**: Posodobi ta dokument z novimi ugotovitvami in rešitvami!
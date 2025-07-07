# Vodič za Integracijo in Diagnostiko API-jev (TED & Opportunities API)

Ta dokument služi kot celovit vodnik za razvijalce pri integraciji z API-ji, ki zahtevajo avtentikacijo s ključem, s poudarkom na sistemih TED in SAM.gov (Opportunities API).

## 1. Upravljanje z API ključi

Avtentikacija in avtorizacija sta ključnega pomena. Proces se razlikuje glede na sistem.

### 1.1. TED API ključi

TED ključi se uporabljajo za dostop do storitev, kot je npr. API za objave (Publication API).

#### Ključne značilnosti:
- **Format**: UUID brez vezajev
- **Edinstvenost**: Samo en aktiven ključ na uporabnika. Generiranje novega samodejno prekliče starega
- **Življenjska doba**: 24 mesecev
- **Obnova**: Možna za dodatnih 12 mesecev preko e-poštnega obvestila, ki ga prejmete 4 tedne pred iztekom

#### Postopek pridobitve in upravljanja:

1. **EU Login račun**: Če ga še nimate, ga ustvarite [tukaj](https://webgate.ec.europa.eu/cas/). Potreben je za prijavo.

2. **Prijava v TED Developer Portal**: Obiščite [TED Developer Portal](https://developer.ted.europa.eu/) in se prijavite s svojim EU Login računom.

3. **Generiranje ključa**: Kliknite na gumb "Manage your API Keys" in sledite navodilom za generiranje novega ključa.

4. **⚠️ VARNO SHRANJEVANJE**: Ob generiranju ključ takoj skopirajte in varno shranite (npr. v upravitelja gesel ali kot spremenljivko okolja). Portal ga ne hrani in ga kasneje ne morete pridobiti. Če ga izgubite, morate generirati novega.

5. **Preklic (Revocation)**: Neuporabljene ali kompromitirane ključe lahko kadar koli prekličete v portalu.

#### Posebnost za Publication API:
Po generiranju ključa se morate vsaj enkrat prijaviti na spletno stran [eNotices2](https://enotices2.ted.europa.eu/) in izvesti vsaj eno veljavno API zahtevo, da vas sistem prepozna kot "eSender".

### 1.2. Opportunities API (SAM.gov) ključi

Ta API omogoča iskanje poslovnih priložnosti.

#### Postopek pridobitve:

1. **Registracija**: Potrebujete registriran uporabniški račun na [SAM.gov](https://sam.gov/).

2. **Zahteva za ključ**:
   - Prijavite se v svoj račun
   - Pojdite na stran "Account Details"
   - Za ogled informacij o API ključu boste morali vnesti geslo svojega računa
   - Tukaj lahko generirate svoj javni API ključ

3. **⚠️ Vidnost ključa**: Ključ je viden takoj po generaciji, a samo dokler ne zapustite strani. Shranite ga na varno mesto.

---

## 2. Integracija z API-jem za Priložnosti (Opportunities API v2)

Ta razdelek opisuje, kako pošiljati zahteve in obdelovati odgovore.

### 2.1. Pošiljanje zahtev (Request)

**Osnovni URL končne točke**: `https://api.sam.gov/opportunities/v2/search`

#### Ključni parametri zahteve:

| Parameter | Opis | Obvezno? | Tip | Primer |
|-----------|------|----------|-----|--------|
| `api_key` | Vaš javni API ključ | Da | String | `vaš_api_ključ` |
| `postedFrom` | Začetni datum objave. Format: MM/dd/yyyy | Da | String | `01/01/2023` |
| `postedTo` | Končni datum objave. Format: MM/dd/yyyy | Da | String | `12/31/2023` |
| `limit` | Število zapisov na stran. (Max: 1000, Privzeto: 1) | Ne | Integer | `100` |
| `offset` | Indeks strani za paginacijo. (Privzeto: 0) | Ne | Integer | `0` |
| `title` | Iskanje po naslovu priložnosti | Ne | String | `"IT Services"` |
| `ncode` | Iskanje po NAICS kodi (do 6 števk) | Ne | String | `541511` |
| `typeOfSetAside` | Koda za "Set-Aside" (glej tabelo kod spodaj) | Ne | String | `SBA` |
| `ptype` | Tip naročila (npr. 'o' za Solicitation) | Ne | String | `o` |

#### ⚠️ Pomembno:
- Časovno obdobje med `postedFrom` in `postedTo` ne sme presegati enega leta
- Podobno velja za `rdlfrom` in `rdlto` (rok za oddajo)

#### Primer zahteve (Request URL):
```
https://api.sam.gov/opportunities/v2/search?api_key=VAŠ_API_KLJUČ&postedFrom=10/01/2023&postedTo=10/31/2023&limit=50&ptype=o
```

### 2.2. Obdelava odgovora (Response)

Odgovor je v formatu JSON.

#### Ključni parametri odgovora:

| Parameter | Opis | Tip |
|-----------|------|-----|
| `totalRecords` | Skupno število najdenih zapisov za poizvedbo | Number |
| `limit` | Uporabljena omejitev števila zapisov na stran | Number |
| `offset` | Uporabljen indeks strani | Number |
| `opportunitiesData` | Seznam (array) najdenih priložnosti | Array[Object] |
| `opportunitiesData[].title` | Naslov priložnosti | String |
| `opportunitiesData[].solicitationNumber` | Številka razpisa | String |
| `opportunitiesData[].postedDate` | Datum objave | String |
| `opportunitiesData[].fullParentPathName` | Ime organizacije (npr. oddelek, agencija) | String |
| `opportunitiesData[].type` | Trenutni tip priložnosti | String |
| `opportunitiesData[].active` | Status (Yes/No) | String |
| `opportunitiesData[].uiLink` | Direktna povezava do objave v uporabniškem vmesniku | String |
| `opportunitiesData[].links` | Povezave, vključno s self linkom do samega vira | Array |
| `opportunitiesData[].resourceLinks` | Povezave za prenos prilog | Array |

#### Primer poenostavljenega odgovora (JSON):
```json
{
  "totalRecords": 125,
  "limit": 50,
  "offset": 0,
  "opportunitiesData": [
    {
      "title": "Cybersecurity Support Services",
      "solicitationNumber": "CYBER-2023-001",
      "postedDate": "2023-10-15 14:30:00",
      "department": "Department of Defense",
      "active": "Yes",
      "uiLink": "https://sam.gov/opp/...",
      "resourceLinks": [
        "https://api.sam.gov/some/attachment/1?api_key=VAŠ_API_KLJUČ"
      ]
    }
    // ... še 49 priložnosti ...
  ]
}
```

---

## 3. TED API Integration

### 3.1. TED API v3 Endpoints

**Osnovni URL**: `https://api.ted.europa.eu`

#### Ključne končne točke:
- **Search notices**: `POST /v3/notices/search`
- **Get notice details**: `GET /v3/notices/{notice_id}`

### 3.2. TED API Authentication

TED API uporablja API ključ v header-ju:
```
Authorization: Bearer YOUR_TED_API_KEY
```

### 3.3. TED Search Query Format

⚠️ **KRITIČNO**: TED API v3 uporablja specifično query syntax, ki se razlikuje od standardnih formatov.

#### Priporočena query struktura:
```json
{
  "query": {
    "bool": {
      "must": [
        {
          "range": {
            "PD": {
              "gte": "2025-07-04",
              "lte": "2025-07-05"
            }
          }
        }
      ]
    }
  },
  "fields": ["ND", "TI", "DD", "PD", "TD", "ORG"],
  "size": 50,
  "from": 0
}
```

#### Veljavni field kodi za TED:
- `ND` - Notice Document identifier
- `TI` - Title
- `DD` - Deadline Date
- `PD` - Publication Date
- `TD` - Tender Description
- `ORG` - Organization/Contracting Authority
- `AU` - Award Amount
- `CY` - Country
- `CPV` - Common Procurement Vocabulary codes

### 3.4. TED Error Responses

Pogosti TED API error-ji:
- `400 Bad Request` - Invalid query syntax
- `401 Unauthorized` - Invalid API key
- `403 Forbidden` - API key without proper permissions
- `429 Too Many Requests` - Rate limit exceeded

---

## 4. Diagnostika in odpravljanje napak

### 4.1. HTTP statusne kode

| Koda | Pomen | Možen vzrok in rešitev |
|------|-------|------------------------|
| `200 OK` | Uspeh. Zahteva je bila uspešno obdelana | Vse je v redu. Obdelajte podatke iz odgovora |
| `400 Bad Request` | Napačna zahteva | Preverite parametre. Pogoste napake: napačen format datuma, neveljavni znaki v limit/offset |
| `401 Unauthorized` | Neavtoriziran dostop | Preverite, ali je api_key pravilen, veljaven in ni potekel |
| `404 Not Found` | Ni podatkov | Zahteva je veljavna, vendar poizvedba ni vrnila nobenega rezultata. Lahko pomeni tudi napačen URL |
| `429 Too Many Requests` | Rate limit exceeded | Počakajte in poskusite znova. Implementirajte exponential backoff |
| `500 Internal Server Error` | Interna napaka strežnika | Težava je na strani strežnika API-ja. Poskusite znova kasneje |

### 4.2. Pogosta sporočila o napakah (SAM.gov)

| Scenarij | Sporočilo o napaki | Rešitev |
|----------|-------------------|---------|
| limit je večji od 1000 | `Limit valid range is 0-1000. Please provide valid input.` | Zmanjšajte vrednost parametra limit |
| limit ali offset vsebujeta znake | `limit/offset must be a positive number.` | Uporabite samo cele, pozitivne številke |
| Napačen format datuma | `Invalid Date Entered. Expected date format is MM/dd/yyyy` | Popravite format datumov v postedFrom/postedTo |
| Manjkata postedFrom in postedTo | `PostedFrom and PostedTo are mandatory` | Dodajte obvezna datumska parametra |
| Časovni razpon daljši od 1 leta | `Date range must be 1 year(s) apart` | Zmanjšajte časovni razpon poizvedbe |
| Neveljaven API ključ | `An invalid api_key was supplied` | Preverite, ali ste pravilno skopirali svoj ključ |
| Manjkajoč API ključ | `No api_key was supplied` | Dodajte parameter api_key v vašo zahtevo |
| Povezava do opisa je prazna | `Description Not Found` | Opis za to priložnost ni na voljo preko API-ja |

### 4.3. TED API Diagnostika

#### Pogosti TED problemi in rešitve:

| Problem | Rešitev |
|---------|---------|
| `"query": "*"` syntax error | Uporabite strukturiran query z `bool` in `must` objekti |
| `"fields": ["ND"]` invalid field | Uporabite veljavne field kode (ND, TI, DD, PD, TD, ORG) |
| Rate limiting | Implementirajte retry logic z exponential backoff |
| Authentication failure | Preverite API key format in Bearer token |

---

## 5. Best Practices za Implementation

### 5.1. Rate Limiting Handling

#### SAM.gov Recommendations:
```python
# Implementacija v sam_gov_scraper.py
def handle_rate_limit(response):
    if response.status_code == 429:
        retry_after = int(response.headers.get('Retry-After', 60))
        wait_time = min(retry_after, 120)  # Max 2 minute wait
        time.sleep(wait_time)
        return True
    return False
```

#### TED API Recommendations:
```python
# Implementacija za TED
def ted_rate_limit_handler():
    # TED allows 100 requests per minute
    time.sleep(0.6)  # 600ms between requests
```

### 5.2. Error Recovery Strategies

#### Exponential Backoff:
```python
def exponential_backoff(attempt):
    delay = min(300, (2 ** attempt) * 30)  # Max 5 minutes
    time.sleep(delay)
```

#### Retry Logic:
```python
def retry_with_backoff(func, max_retries=3):
    for attempt in range(max_retries):
        try:
            return func()
        except Exception as e:
            if attempt == max_retries - 1:
                raise e
            exponential_backoff(attempt)
```

### 5.3. Data Validation

#### Required Fields Validation:
```python
def validate_tender_data(tender_data):
    required_fields = ['external_id', 'title', 'publication_date']
    for field in required_fields:
        if not getattr(tender_data, field):
            return False
    return True
```

### 5.4. Date Handling

#### ISO 8601 Date Parsing:
```python
from dateutil import parser

def parse_api_date(date_string):
    try:
        return parser.isoparse(date_string).replace(tzinfo=None)
    except (ValueError, TypeError):
        return None
```

---

## 6. Set-Aside kode (SAM.gov)

| Koda | Opis |
|------|------|
| `SBA` | Small Business Set-Aside |
| `8A` | 8(a) Business Development |
| `HZC` | HubZone Set-Aside |
| `SDVOSB` | Service-Disabled Veteran-Owned Small Business |
| `WOSB` | Women-Owned Small Business |
| `EDWOSB` | Economically Disadvantaged Women-Owned Small Business |

---

## 7. Dodatni viri

- **TED Developer Portal**: https://developer.ted.europa.eu/
- **EU Login**: https://webgate.ec.europa.eu/cas/
- **SAM.gov Data Services**: https://sam.gov/data-services
- **TED API Swagger**: https://api.ted.europa.eu/swagger
- **SAM.gov OpenAPI Specification**: https://open.gsa.gov/api/opportunities-api/

---

## 8. Environment Configuration

### Primer konfiguracije (`tender.env`):
```bash
# SAM.gov Configuration
SAM_GOV_API_KEY=USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2
SAM_GOV_ENDPOINT=https://api.sam.gov/opportunities/v2/search
SAM_GOV_RATE_LIMIT=50
SAM_GOV_TIMEOUT=30

# TED Configuration
TED_API_KEY=53d4e768c7f54a749c9f1fac197389c1
TED_ENDPOINT=https://api.ted.europa.eu/v3/notices/search
TED_RATE_LIMIT=100
TED_TIMEOUT=30

# Database Configuration
SUPABASE_URL=https://iiuvcxvwzyottissoxks.supabase.co
SUPABASE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

---

*Dokument nazadnje posodobljen: 2025-07-05*
*Status: Pripravljen za implementacijo*
*Verzija: 1.0*
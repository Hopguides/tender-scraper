# Tender Scraper Documentation

Dobrodošli v dokumentaciji za Tender Scraper sistem.

## 📋 Kazalo

### Splošno
- [Glavni README](../README.md) - Pregled sistema in namestitev
- [Struktura Projekta](PROJECT_STRUCTURE.md) - Organizacija kode

### Integracije
- [TED Integration Guide](integrations/TED_INTEGRATION_GUIDE.md) - **OBVEZNO BRANJE** pred delo na TED scraper-ju
- [SAM.gov Integration Guide](integrations/SAMGOV_INTEGRATION_GUIDE.md) - **REFERENČNA IMPLEMENTACIJA** za SAM.gov API

### API Dokumentacija
- [Scrapers API](api/SCRAPERS_API.md) - Dokumentacija scraper vmesnikov
- [Database API](api/DATABASE_API.md) - Supabase integracije
- [GUI Components](api/GUI_COMPONENTS.md) - Streamlit komponente

### Deployment
- [Docker Setup](deployment/DOCKER_SETUP.md) - Containerization navodila
- [GitHub Actions](deployment/GITHUB_ACTIONS.md) - CI/CD pipeline
- [Production Setup](deployment/PRODUCTION_SETUP.md) - Produkcijska namestitev

### Development
- [Contributing Guidelines](development/CONTRIBUTING.md) - Kako prispevati
- [Testing Guide](development/TESTING.md) - Testiranje sistema
- [Debugging Guide](development/DEBUGGING.md) - Odpravljanje napak

## 🚨 Pomembne Opombe

### Pred Začetkom Dela

1. **TED Integration**: Preberi [TED_INTEGRATION_GUIDE.md](integrations/TED_INTEGRATION_GUIDE.md) pred delom na TED scraper-ju
2. **Environment Setup**: Konfiguriraj `tender.env` datoteko
3. **Database**: Izvršiti `migrations/init.sql` v Supabase

### Aktualni Status

- ✅ **SAM.gov**: Popolnoma funkcionalen
- ⚠️ **TED**: Osnovna povezava OK, potrebna implementacija query syntax
- ✅ **Database**: Popolnoma funkcionalen  
- ✅ **GUI**: Popolnoma funkcionalen

## 📞 Podpora

Za vprašanja in probleme:
1. Preveri ustrezno dokumentacijo zgoraj
2. Ustvari GitHub Issue
3. Kontaktiraj vzdrževalce

---

*Dokumentacija nazadnje posodobljena: 2025-07-04*
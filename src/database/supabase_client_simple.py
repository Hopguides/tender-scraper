# src/database/supabase_client_simple.py

from typing import List, Optional, Dict, Any
from datetime import datetime, timezone
import logging
import os
from dotenv import load_dotenv

# Uporabi simple client namesto SDK
try:
    from .simple_supabase import SimpleSupabase
except ImportError:
    from simple_supabase import SimpleSupabase

# Nastavitev logging-a
logging.basicConfig(level=os.getenv('LOG_LEVEL', 'INFO'), format='%(asctime)s - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)

# Naloži okoljske spremenljivke
load_dotenv(dotenv_path='tender.env')

class SupabaseClient:
    def __init__(self, url: str = None, key: str = None, use_service_role: bool = True):
        # Uporabi SimpleSupabase namesto problematičnega SDK
        self.client = SimpleSupabase(use_service_role=use_service_role)
        self.authorities_cache = {}
        self.AUTHORITY_TYPE_MAP = {
            'sam.gov': 'Public - Federal',
            'ted.europa.eu': 'EU Public Body',
        }
        logger.info("✅ SupabaseClient initialized with SimpleSupabase backend")

    # --- PRIVATNE POMOŽNE FUNKCIJE ---

    def _parse_date(self, date_str: Optional[str]) -> Optional[str]:
        if not date_str: 
            return None
        try: 
            return datetime.fromisoformat(date_str.replace('Z', '+00:00')).isoformat()
        except (ValueError, TypeError):
            for fmt in ['%Y-%m-%d %H:%M:%S', '%Y-%m-%d', '%m/%d/%Y']:
                try: 
                    return datetime.strptime(date_str, fmt).replace(tzinfo=timezone.utc).isoformat()
                except ValueError: 
                    continue
        logger.warning(f"Could not parse date: {date_str}")
        return None

    def _parse_float(self, value: Any) -> Optional[float]:
        """Robustno pretvori različne formate vrednosti (vključno z EU) v float."""
        if value is None: 
            return None
        if isinstance(value, (int, float)): 
            return float(value)
        if isinstance(value, str):
            try:
                # Najprej zamenjaj vejice in odstrani vse, kar ni števka ali pika
                cleaned_val = value.replace(',', '.')
                cleaned_val = ''.join(c for c in cleaned_val if c.isdigit() or c == '.')
                return float(cleaned_val) if cleaned_val else None
            except ValueError:
                logger.warning(f"Could not parse float value: {value}")
                return None
        return None
    
    def _validate_tender_for_upsert(self, tender_data: dict) -> bool:
        """Preveri, ali so vsi potrebni ključi prisotni pred vstavljanjem."""
        required_fields = ['external_id', 'title', 'authority_id']
        for field in required_fields:
            if not tender_data.get(field):
                logger.error(f"Validation failed for tender. Missing required field: {field}. Data: {tender_data}")
                return False
        return True

    # --- FUNKCIJA ZA STANDARDIZACIJO PODATKOV ---

    def prepare_tender_data(self, raw_data: dict, source_name: str) -> dict:
        """Prevede podatke iz specifičnega formata vira v naš standardni format."""
        if source_name == 'sam.gov':
            # Handle authority name - fullParentPathName je primarni vir
            authority_name = raw_data.get('fullParentPathName')
            
            # Extract NAICS and PSC codes
            def ensure_list(value):
                if value is None:
                    return []
                if isinstance(value, str):
                    return [value] if value else []
                if isinstance(value, list):
                    return [str(v) for v in value if v]
                return [str(value)]
            
            # Extract award data safely
            award_data = raw_data.get('award', {}) or {}
            
            # Extract place of performance
            pop_data = raw_data.get('placeOfPerformance', {}) or {}
            pop_state = pop_data.get('state', {}) if isinstance(pop_data.get('state'), dict) else {}
            
            return {
                'external_id': raw_data.get('noticeId'),
                'source_url': raw_data.get('uiLink'),
                'title': raw_data.get('title'),
                'description': raw_data.get('description', ''),  # This might be URL or text
                'solicitation_number': raw_data.get('solicitationNumber'),
                'type': raw_data.get('type'),  # Fixed: use 'type' not 'opportunity_type'
                'base_type': raw_data.get('baseType'),
                'set_aside_code': raw_data.get('setAsideCode'),
                'set_aside_description': raw_data.get('setAside'),  # Fixed: use correct column name
                'active': raw_data.get('active') == 'Yes',
                'publication_date': self._parse_date(raw_data.get('postedDate')),
                'deadline': self._parse_date(raw_data.get('responseDeadLine')),
                'archive_date': self._parse_date(raw_data.get('archiveDate')),
                'value_estimate': self._parse_float(award_data.get('amount')),
                'currency': 'USD',
                'authority_name': authority_name,
                'organization_codes': raw_data.get('fullParentPathCode'),
                'naics_codes': ensure_list(raw_data.get('naicsCode')),
                'psc_codes': ensure_list(raw_data.get('classificationCode')),
                'pop_state': pop_state.get('code') if pop_state else None,
                'pop_zip': pop_data.get('zip'),
                'archive_type': raw_data.get('archiveType'),
                'point_of_contact': raw_data.get('pointOfContact'),  # JSONB field
                'office_address': raw_data.get('officeAddress'),      # JSONB field
                'raw_data': raw_data
            }
        elif source_name == 'ted.europa.eu':
            return {
                'external_id': raw_data.get('ted_id') or raw_data.get('id'),
                'source_url': raw_data.get('link_to_pin'),
                'title': raw_data.get('title_en') or raw_data.get('title'),
                'description': raw_data.get('short_descr_en') or raw_data.get('description'),
                'publication_date': self._parse_date(raw_data.get('dt_dispatch')),
                'deadline': self._parse_date(raw_data.get('dt_deadline_receipt')),
                'value_estimate': self._parse_float(raw_data.get('val_estimated_total')),
                'currency': raw_data.get('currency', 'EUR'),
                'authority_name': raw_data.get('ca_name_en') or raw_data.get('ca_name'),
                'naics_codes': [],
                'psc_codes': raw_data.get('cpv_codes', []) if isinstance(raw_data.get('cpv_codes'), list) else [],
                'raw_data': raw_data
            }
        else:
            raise ValueError(f"Unknown source name for data preparation: {source_name}")

    # --- GLAVNA, VISOKONIVOJSKA FUNKCIJA ZA SCRAPERJE ---

    def upsert_tenders_from_source(self, raw_tenders: List[dict], source_name: str, dry_run: bool = False) -> Dict[str, int]:
        """Celoten proces: sprejme seznam surovih podatkov in jih shrani v bazo. Vrne statistiko."""
        stats = {'total': len(raw_tenders), 'success': 0, 'failed': 0}
        tenders_to_batch_upsert = []

        for raw_tender in raw_tenders:
            try:
                tender_data = self.prepare_tender_data(raw_tender, source_name)
                authority_name = tender_data.pop('authority_name', None)
                authority_id = self.get_or_create_authority(authority_name, source_name)
                
                if authority_id:
                    tender_data['authority_id'] = authority_id
                    if self._validate_tender_for_upsert(tender_data):
                        tenders_to_batch_upsert.append(tender_data)
                    else:
                        stats['failed'] += 1
                else:
                    stats['failed'] += 1
            except Exception as e:
                logger.error(f"Error preparing tender for upsert: {e}")
                stats['failed'] += 1
                continue
        
        if dry_run:
            logger.info(f"[DRY RUN] Would attempt to upsert {len(tenders_to_batch_upsert)} tenders.")
            stats['success'] = len(tenders_to_batch_upsert)
            stats['failed'] = stats['total'] - stats['success']
            logger.info(f"[DRY RUN] Processing complete: {stats}")
            return stats

        if tenders_to_batch_upsert:
            try:
                # Použij SimpleSupabase batch upsert
                response = self.client.batch_upsert('tenders', tenders_to_batch_upsert)
                
                if response.get('success'):
                    stats['success'] = response.get('count', 0)
                    logger.info(f"✅ Batch upsert successful: {stats['success']} records")
                else:
                    logger.error(f"❌ Batch upsert failed: {response.get('error')}")
                    stats['failed'] = stats['total']
                    
            except Exception as e:
                logger.error(f"Error during batch upsert from {source_name}: {e}")
                stats['failed'] = stats['total']
        
        stats['failed'] = stats['total'] - stats['success']
        logger.info(f"Processing complete for {source_name}: {stats}")
        return stats

    # --- Nizkonivojske funkcije ---
    
    def get_or_create_authority(self, authority_name: str, source_name: str) -> Optional[str]:
        """Get or create authority using SimpleSupabase"""
        if not authority_name: 
            authority_name = f"Unknown Authority from {source_name}"
            
        if authority_name in self.authorities_cache: 
            return self.authorities_cache[authority_name]
            
        try:
            # Search for existing authority
            results = self.client.select('authorities', {'name': authority_name}, limit=1)
            
            if results:
                authority_id = results[0]['id']
                logger.info(f"Found existing authority: {authority_name}")
            else:
                # Create new authority
                authority_type = self.AUTHORITY_TYPE_MAP.get(source_name, 'Unknown')
                new_authority = self.client.insert('authorities', {
                    'name': authority_name, 
                    'authority_type': authority_type
                })
                
                if 'error' not in new_authority:
                    authority_id = new_authority['id']
                    logger.info(f"Created new authority: {authority_name}")
                else:
                    logger.error(f"Failed to create authority: {new_authority['error']}")
                    return None
            
            self.authorities_cache[authority_name] = authority_id
            return authority_id
            
        except Exception as e:
            logger.error(f"Error in get_or_create_authority: {e}")
            return None

    # --- TESTNE FUNKCIJE ---

    def cleanup_test_data(self) -> bool:
        """Odstrani vse testne zapise iz baze."""
        try:
            # Delete test tenders
            tender_result = self.client.delete('tenders', {'external_id': 'TEST-%'})
            
            # Delete test authorities  
            auth_result = self.client.delete('authorities', {'name': 'Full Flow Test Authority'})
            
            logger.info("Test data cleaned up successfully.")
            return True
        except Exception as e:
            logger.error(f"Error cleaning up test data: {e}")
            return False

    def test_full_flow(self) -> bool:
        """Testira celoten flow in preveri, ali so bili podatki pravilno vstavljeni."""
        try:
            test_id = f'TEST-{datetime.now().isoformat()}'
            test_tender = {
                'noticeId': test_id, 
                'title': 'Full Flow Test Tender',
                'uiLink': 'https://test.com', 
                'fullParentPathName': 'Full Flow Test Authority',
                'postedDate': '2025-01-01', 
                'responseDeadLine': '2025-02-01T12:00:00Z',
                'award': '$1,234,567.89'
            }
            
            # 1. Počisti stare testne podatke
            self.cleanup_test_data()
            
            # 2. Vstavi nov testni podatek
            stats = self.upsert_tenders_from_source([test_tender], 'sam.gov')
            
            # 3. Preveri, ali je bil res vstavljen
            check_results = self.client.select('tenders', {'external_id': test_id})
            
            if stats.get('success') == 1 and len(check_results) == 1:
                logger.info("✅ Full flow test PASSED.")
                # 4. Počisti za seboj
                self.cleanup_test_data()
                return True
            else:
                logger.error(f"❌ Full flow test FAILED. Stats: {stats}, DB check count: {len(check_results)}")
                self.cleanup_test_data()
                return False
        except Exception as e:
            logger.error(f"❌ Full flow test FAILED with exception: {e}")
            self.cleanup_test_data()
            return False
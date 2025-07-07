from typing import Optional, List, Dict, Any
from datetime import datetime, timedelta
import logging
import json
import time
from urllib.parse import urlencode

from .base_scraper import BaseScraper, TenderData, ScrapingResult

logger = logging.getLogger(__name__)


class SAMGovScraper(BaseScraper):
    def __init__(self, source_id: str, base_url: str, config: Dict[str, Any] = None):
        super().__init__(source_id, base_url, config)
        self.api_key = config.get("api_key", "") if config else ""
        self.api_endpoint = config.get("api_endpoint", "https://api.sam.gov/opportunities/v2/search")
        # Konfiguracijski parametri
        self.days_back = config.get("days_back", 1) if config else 1  # Default 24 ur
        
        if self.api_key:
            self.session.headers.update({
                'X-API-Key': self.api_key
            })
    
    def test_connection(self) -> bool:
        try:
            from datetime import datetime, timedelta
            
            # SAM.gov API zahteva postedFrom in postedTo datume
            date_from = (datetime.now() - timedelta(days=self.days_back)).strftime('%m/%d/%Y')
            date_to = datetime.now().strftime('%m/%d/%Y')
            
            params = {
                'limit': 1,
                'postedFrom': date_from,
                'postedTo': date_to,
                'api_key': self.api_key
            }
            
            # Implementiraj retry z exponential backoff za rate limiting
            max_retries = 3
            for attempt in range(max_retries):
                try:
                    response = self.session.get(self.api_endpoint, params=params, timeout=30)
                    
                    if response.status_code == 200:
                        return True
                    elif response.status_code == 429:
                        retry_after = int(response.headers.get('Retry-After', 60))
                        wait_time = min(retry_after, 120)  # Max 2 minute wait
                        logger.warning(f"Rate limit hit (attempt {attempt + 1}). Waiting {wait_time} seconds...")
                        time.sleep(wait_time)
                        continue
                    else:
                        logger.error(f"SAM.gov API error: {response.status_code} - {response.text}")
                        return False
                        
                except Exception as e:
                    if "429" in str(e) and attempt < max_retries - 1:
                        wait_time = (2 ** attempt) * 30  # 30s, 60s, 120s
                        logger.warning(f"Rate limit exception (attempt {attempt + 1}). Waiting {wait_time} seconds...")
                        time.sleep(wait_time)
                        continue
                    raise e
            
            return False
        except Exception as e:
            logger.error(f"SAM.gov connection test failed: {e}")
            return False
    
    def scrape(self, limit: Optional[int] = None) -> ScrapingResult:
        result = ScrapingResult(
            success=False,
            records_found=0,
            records_new=0,
            records_updated=0,
            tenders=[]
        )
        
        try:
            # Omejimo na konfigurirane dni (default 24 ur)
            date_from = (datetime.now() - timedelta(days=self.days_back)).strftime('%m/%d/%Y')
            date_to = datetime.now().strftime('%m/%d/%Y')
            
            params = {
                'limit': min(limit or 50, 50),  # Zmanjšaj na 50 za rate limiting
                'offset': 0,
                'postedFrom': date_from,
                'postedTo': date_to,
                'api_key': self.api_key
            }
            
            page = 0
            max_pages = 5  # Zmanjšaj število strani
            
            while page < max_pages:
                params['offset'] = page * params['limit']
                
                # Rate limiting handling z retry
                max_retries = 3
                response = None
                
                for attempt in range(max_retries):
                    try:
                        response = self.session.get(self.api_endpoint, params=params, timeout=30)
                        
                        if response.status_code == 200:
                            break
                        elif response.status_code == 429:
                            retry_after = int(response.headers.get('Retry-After', 60))
                            wait_time = min(retry_after, 120)
                            logger.warning(f"Rate limit hit on page {page}, attempt {attempt + 1}. Waiting {wait_time}s...")
                            time.sleep(wait_time)
                            continue
                        else:
                            logger.error(f"SAM.gov API error: {response.status_code} - {response.text}")
                            break
                            
                    except Exception as e:
                        if "429" in str(e) and attempt < max_retries - 1:
                            wait_time = (2 ** attempt) * 30
                            logger.warning(f"Rate limit exception on page {page}, attempt {attempt + 1}. Waiting {wait_time}s...")
                            time.sleep(wait_time)
                            continue
                        logger.error(f"Request failed: {e}")
                        break
                
                if not response or response.status_code != 200:
                    break
                
                try:
                    data = response.json()
                except json.JSONDecodeError:
                    logger.error("Invalid JSON response from SAM.gov API")
                    break
                
                opportunities = data.get('opportunitiesData', [])
                
                if not opportunities:
                    logger.info("No more opportunities found")
                    break
                
                for opp in opportunities:
                    tender_data = self._parse_opportunity(opp)
                    if tender_data and self.validate_tender_data(tender_data):
                        result.tenders.append(tender_data)
                
                result.records_found += len(opportunities)
                page += 1
                
                # Dodaj delay med stranmi za rate limiting
                if page < max_pages and len(opportunities) >= params['limit']:
                    time.sleep(2)  # 2 sekundi med zahtevki
                
                # Če je manj zapisov kot limit, smo na koncu
                if len(opportunities) < params['limit']:
                    break
            
            result.success = True
            result.records_new = len(result.tenders)
            
        except Exception as e:
            logger.error(f"Error scraping SAM.gov: {e}")
            result.error_message = str(e)
        
        return result
    
    def _parse_opportunity(self, opp: Dict[str, Any]) -> Optional[TenderData]:
        try:
            # Preverimo če je opp veljaven
            if not opp or not isinstance(opp, dict):
                logger.warning("Invalid opportunity data: not a dict or None")
                return None
                
            # Izvlečemo osnovne podatke
            external_id = opp.get('noticeId', '')
            title = opp.get('title', '')
            description = opp.get('description', '')
            
            # Preverimo obvezne podatke
            if not external_id or not title:
                logger.warning(f"Missing required data - ID: {external_id}, Title: {title}")
                return None
            
            # Datumi - uporabi robust date parsing
            publication_date = self._parse_date(opp.get('postedDate'))
            deadline = self._parse_date(opp.get('responseDeadLine'))
            
            # Vrednost - safe parsing
            estimated_value = None
            try:
                award = opp.get('award')
                if award and isinstance(award, dict):
                    amount = award.get('awardAmount')
                    if amount and str(amount).replace('.', '').replace(',', '').isdigit():
                        estimated_value = float(str(amount).replace(',', ''))
            except (ValueError, TypeError) as e:
                logger.warning(f"Could not parse award amount: {e}")
            
            # Kontaktni podatki - safe parsing
            contact_email = None
            contacts = opp.get('pointOfContact')
            if contacts and isinstance(contacts, list):
                for contact in contacts:
                    if contact and isinstance(contact, dict) and contact.get('email'):
                        contact_email = contact['email']
                        break
            
            # URL
            tender_url = f"https://sam.gov/opp/{external_id}"
            
            # NAICS kodi (podobni CPV) - safe parsing
            naics_codes = []
            naics_code = opp.get('naicsCode')
            if naics_code and str(naics_code).strip():
                naics_codes = [str(naics_code).strip()]
            
            # Organizacija
            contracting_authority = opp.get('organizationName', '')
            
            return TenderData(
                external_id=external_id,
                title=title,
                description=description,
                publication_date=publication_date,
                deadline=deadline,
                estimated_value=estimated_value,
                currency='USD',
                contracting_authority=contracting_authority,
                contact_email=contact_email,
                tender_url=tender_url,
                cpv_codes=naics_codes,
                raw_data=opp
            )
            
        except Exception as e:
            logger.error(f"Error parsing SAM.gov opportunity: {e}")
            return None
    
    def _parse_date(self, date_string: str) -> Optional[datetime]:
        """
        Robust date parsing za različne ISO 8601 formate
        """
        if not date_string:
            return None
            
        try:
            # Poskusi z dateutil.parser za ISO 8601 format
            try:
                from dateutil import parser
                return parser.isoparse(date_string).replace(tzinfo=None)
            except ImportError:
                # Fallback na osnovni parsing
                logger.warning("dateutil.parser not available, using basic parsing")
                
            # Osnovni parsing formati
            formats = [
                '%Y-%m-%d',
                '%Y-%m-%d %H:%M:%S',
                '%Y-%m-%dT%H:%M:%S',
                '%Y-%m-%dT%H:%M:%SZ',
                '%Y-%m-%dT%H:%M:%S%z'
            ]
            
            for fmt in formats:
                try:
                    return datetime.strptime(date_string, fmt)
                except ValueError:
                    continue
                    
            # Če nič ne deluje, poskusi z regex za ISO 8601
            import re
            # Remove timezone info za osnovni parsing
            clean_date = re.sub(r'[+-]\d{2}:\d{2}$', '', date_string)
            clean_date = re.sub(r'Z$', '', clean_date)
            
            try:
                return datetime.fromisoformat(clean_date)
            except ValueError:
                pass
                
            logger.error(f"Could not parse date: {date_string}")
            return None
            
        except Exception as e:
            logger.error(f"Error parsing date {date_string}: {e}")
            return None
    
    def get_tender_details(self, tender_id: str) -> Optional[TenderData]:
        try:
            # SAM.gov API endpoint za posamezno priložnost
            url = f"https://api.sam.gov/opportunities/v2/search"
            params = {
                'noticeId': tender_id,
                'api_key': self.api_key
            }
            
            response = self.session.get(url, params=params)
            
            if response.status_code != 200:
                logger.error(f"SAM.gov API error for tender {tender_id}: {response.status_code}")
                return None
            
            data = response.json()
            opportunities = data.get('opportunitiesData', [])
            
            if opportunities:
                return self._parse_opportunity(opportunities[0])
            
            return None
            
        except Exception as e:
            logger.error(f"Error fetching SAM.gov tender details {tender_id}: {e}")
            return None
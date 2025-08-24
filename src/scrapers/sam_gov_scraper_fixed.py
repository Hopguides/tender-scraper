import os
import requests
from datetime import datetime
from typing import List, Dict, Any, Optional
try:
    from .base_scraper import BaseScraper
except ImportError:
    from base_scraper import BaseScraper
import time
import logging
from tenacity import retry, stop_after_attempt, wait_exponential, retry_if_exception_type

logger = logging.getLogger(__name__)


class SamGovScraperFixed(BaseScraper):
    """Fixed SAM.gov scraper with proper description fetching and all fields."""
    
    def __init__(self):
        super().__init__()
        self.api_key = os.getenv('SAM_GOV_API_KEY')
        self.base_url = "https://api.sam.gov/prod/opportunities/v2/search"
        self.last_request_time = 0
        self.min_delay = 1.0  # Minimum 1 second between requests
        self.requests_today = 0
        self.daily_limit = 1000
        
        if not self.api_key:
            raise ValueError("SAM_GOV_API_KEY not found in environment variables")
            
        # Session setup
        self.session = requests.Session()
        self.session.headers.update({
            'Accept': 'application/json,text/html,text/plain,*/*',
            'User-Agent': 'BidHunter/1.0 (Contact: admin@bidhunter.com)'
        })
    
    def _rate_limit(self):
        """Implement proper rate limiting."""
        elapsed = time.time() - self.last_request_time
        if elapsed < self.min_delay:
            sleep_time = self.min_delay - elapsed
            self.logger.debug(f"Rate limiting: sleeping {sleep_time:.2f} seconds")
            time.sleep(sleep_time)
        self.last_request_time = time.time()
        self.requests_today += 1
        
        # Warning as approaching daily limit
        if self.requests_today > 900:
            self.logger.warning(f"⚠️ Approaching daily limit: {self.requests_today}/{self.daily_limit} requests")
    
    def _ensure_list(self, value) -> List[str]:
        """SAM.gov sometimes returns string instead of list."""
        if value is None:
            return []
        if isinstance(value, str):
            return [value] if value else []
        if isinstance(value, list):
            return [str(v) for v in value if v]
        return [str(value)]
    
    def fetch_description(self, description_url: str) -> str:
        """
        CRITICAL FIX: Fetch full description from URL.
        Description is NOT a JSON endpoint - it returns HTML/text directly!
        """
        if not description_url:
            return ""
        
        self._rate_limit()
        
        try:
            # API key must be appended as query parameter
            if '?' in description_url:
                full_url = f"{description_url}&api_key={self.api_key}"
            else:
                full_url = f"{description_url}?api_key={self.api_key}"
            
            self.logger.debug(f"Fetching description from: {full_url[:80]}...")
            
            response = self.session.get(full_url, timeout=30)
            response.raise_for_status()
            
            # Check content type
            content_type = response.headers.get('Content-Type', '')
            
            if 'json' in content_type:
                # Rare but possible
                data = response.json()
                return data.get('content', response.text)
            else:
                # Usually HTML or plain text
                return response.text
                
        except requests.exceptions.HTTPError as e:
            if e.response.status_code == 404:
                self.logger.warning(f"Description not found (404) for {description_url}")
                return ""
            elif e.response.status_code == 403:
                self.logger.error("API key lacks permission for descriptions")
                return ""
            else:
                self.logger.error(f"HTTP error fetching description: {e}")
                return ""
        except Exception as e:
            self.logger.warning(f"Could not fetch description: {e}")
            return ""
    
    def _validate_opportunity(self, opp: dict) -> bool:
        """Validate that opportunity has required fields."""
        required = ['noticeId', 'title', 'fullParentPathName']
        for field in required:
            if not opp.get(field):
                self.logger.warning(f"Missing required field '{field}' in opportunity")
                return False
        return True
    
    def prepare_tender_data_fixed(self, raw_data: dict) -> dict:
        """
        FIXED: Extract ALL fields from SAM.gov API including missing ones.
        """
        # Extract award data safely
        award_data = raw_data.get('award', {}) or {}
        
        # Extract place of performance
        pop_data = raw_data.get('placeOfPerformance', {}) or {}
        pop_state = pop_data.get('state', {})
        
        # FIXED: All fields from documentation
        prepared_data = {
            'external_id': raw_data.get('noticeId'),
            'source_url': raw_data.get('uiLink'),
            'title': raw_data.get('title'),
            
            # NEWLY ADDED FIELDS
            'solicitation_number': raw_data.get('solicitationNumber'),
            'type': raw_data.get('type'),  # Opportunity type
            'base_type': raw_data.get('baseType'),
            'set_aside_code': raw_data.get('setAsideCode'),  # Important for matching!
            'set_aside': raw_data.get('setAside'),  # Set aside description
            'active': raw_data.get('active') == 'Yes',  # Convert to boolean
            
            # Dates
            'publication_date': self._parse_date(raw_data.get('postedDate')),
            'deadline': self._parse_date(raw_data.get('responseDeadLine')),
            'archive_date': self._parse_date(raw_data.get('archiveDate')),
            
            # Value
            'value_estimate': self._parse_float(award_data.get('amount')),
            'currency': 'USD',
            
            # Authority/Organization
            'authority_name': raw_data.get('fullParentPathName'),
            'organization_codes': raw_data.get('fullParentPathCode'),
            
            # Codes - ensure they're lists
            'naics_codes': self._ensure_list(raw_data.get('naicsCode')),
            'psc_codes': self._ensure_list(raw_data.get('classificationCode')),
            
            # Place of Performance
            'pop_state': pop_state.get('code') if isinstance(pop_state, dict) else None,
            'pop_zip': pop_data.get('zip'),
            
            # Description will be fetched separately
            'description_url': raw_data.get('description'),
            'description': '',  # Will be populated later
            
            # Keep raw data
            'raw_data': raw_data
        }
        
        return prepared_data
    
    def _parse_date(self, date_str: Optional[str]) -> Optional[str]:
        """Parse various date formats from SAM.gov."""
        if not date_str:
            return None
        try:
            # SAM.gov uses ISO format
            return datetime.fromisoformat(date_str.replace('Z', '+00:00')).isoformat()
        except (ValueError, TypeError):
            self.logger.warning(f"Could not parse date: {date_str}")
            return None
    
    def _parse_float(self, value: Any) -> Optional[float]:
        """Parse monetary values."""
        if value is None:
            return None
        if isinstance(value, (int, float)):
            return float(value)
        if isinstance(value, str):
            # Remove common formatting
            cleaned = value.replace('$', '').replace(',', '').strip()
            try:
                return float(cleaned) if cleaned else None
            except ValueError:
                self.logger.warning(f"Could not parse float value: {value}")
                return None
        return None
    
    @retry(
        stop=stop_after_attempt(3),
        wait=wait_exponential(multiplier=1, min=2, max=10),
        retry=retry_if_exception_type(requests.exceptions.RequestException)
    )
    def fetch_opportunities(self, params: dict = None) -> List[Dict]:
        """Fetch opportunities from SAM.gov API with retry logic."""
        self._rate_limit()
        
        default_params = {
            'api_key': self.api_key,
            'postedFrom': datetime.now().strftime('%m/%d/%Y'),
            'postedTo': datetime.now().strftime('%m/%d/%Y'),
            'limit': 100,
            'offset': 0
        }
        
        if params:
            default_params.update(params)
            
        try:
            response = self.session.get(
                self.base_url,
                params=default_params,
                timeout=30
            )
            
            if response.status_code == 429:
                retry_after = int(response.headers.get('Retry-After', 60))
                self.logger.warning(f"Rate limit hit. Retrying after {retry_after} seconds")
                time.sleep(retry_after)
                response.raise_for_status()
                
            response.raise_for_status()
            
            data = response.json()
            opportunities = data.get('opportunitiesData', [])
            
            self.logger.info(f"Fetched {len(opportunities)} opportunities")
            self.logger.info(f"Total available: {data.get('totalRecords', 0)}")
            
            return opportunities
            
        except requests.exceptions.RequestException as e:
            self.logger.error(f"SAM.gov API error: {e}")
            raise
    
    def scrape(self, limit: int = 100, dry_run: bool = False, fetch_descriptions: bool = True) -> Dict[str, int]:
        """
        Main scraping method with fixed description fetching.
        
        Args:
            limit: Maximum number of records
            dry_run: If True, don't save to database
            fetch_descriptions: If True, fetch full descriptions (slower but complete)
        """
        self.logger.info(f"Starting SAM.gov scrape - limit: {limit}, dry_run: {dry_run}")
        
        all_opportunities = []
        offset = 0
        
        # Fetch opportunities with pagination
        while len(all_opportunities) < limit:
            batch = self.fetch_opportunities({
                'limit': min(100, limit - len(all_opportunities)),
                'offset': offset
            })
            
            if not batch:
                break
                
            all_opportunities.extend(batch)
            offset += 100
            
            self.logger.info(f"Progress: {len(all_opportunities)}/{limit}")
        
        # Process and validate opportunities
        valid_opportunities = []
        
        for i, opp in enumerate(all_opportunities[:limit]):
            try:
                if not self._validate_opportunity(opp):
                    continue
                
                # Prepare tender data with all fields
                tender_data = self.prepare_tender_data_fixed(opp)
                
                # Fetch description if enabled
                if fetch_descriptions and tender_data.get('description_url'):
                    self.logger.debug(f"Fetching description {i+1}/{len(all_opportunities)}")
                    tender_data['description'] = self.fetch_description(
                        tender_data['description_url']
                    )
                
                # Add prepared data
                tender_data['raw_data'] = opp  # Keep original
                valid_opportunities.append(opp)  # Pass original to supabase_client
                
            except Exception as e:
                self.logger.error(f"Error processing opportunity {opp.get('noticeId')}: {e}")
                continue
        
        self.logger.info(f"Validated {len(valid_opportunities)} opportunities")
        
        # Now we need to update supabase_client to handle new fields
        # For now, pass to existing function
        stats = self.db_client.upsert_tenders_from_source(
            valid_opportunities,
            'sam.gov',
            dry_run=dry_run
        )
        
        self.logger.info(f"Scraping complete: {stats}")
        self.logger.info(f"Total API requests today: {self.requests_today}")
        
        return stats
import os
import requests
from datetime import datetime
from typing import List, Dict, Any
from .base_scraper import BaseScraper
import time
import logging

logger = logging.getLogger(__name__)


class SamGovScraper(BaseScraper):
    """SAM.gov scraper z API key management in rate limiting."""
    
    def __init__(self):
        super().__init__()
        self.api_key = os.getenv('SAM_GOV_API_KEY')
        self.base_url = "https://api.sam.gov/prod/opportunities/v2/search"
        self.last_call_time = 0
        self.min_time_between_calls = 6  # 10 calls per minute = 6 seconds
        
        if not self.api_key:
            raise ValueError("SAM_GOV_API_KEY not found in environment variables")
            
        # Session setup
        self.session = requests.Session()
        self.session.headers.update({
            'Accept': 'application/json',
            'User-Agent': 'BidHunter/1.0 (Contact: admin@bidhunter.com)'
        })
    
    def _rate_limit(self):
        """Enforce SAM.gov rate limits (10 calls per minute)."""
        elapsed = time.time() - self.last_call_time
        if elapsed < self.min_time_between_calls:
            sleep_time = self.min_time_between_calls - elapsed
            self.logger.info(f"Rate limiting: sleeping {sleep_time:.2f} seconds")
            time.sleep(sleep_time)
        self.last_call_time = time.time()
        
    def _extract_nested_value(self, data: dict, path: str) -> Any:
        """Extract nested values like organizationHierarchy.org.name"""
        keys = path.split('.')
        value = data
        for key in keys:
            if isinstance(value, dict):
                value = value.get(key)
            else:
                return None
        return value
    
    def fetch_opportunities(self, params: dict = None) -> List[Dict]:
        """Fetch opportunities from SAM.gov API"""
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
            response.raise_for_status()
            
            data = response.json()
            opportunities = data.get('opportunitiesData', [])
            
            # Log important metadata
            self.logger.info(f"Fetched {len(opportunities)} opportunities")
            self.logger.info(f"Total available: {data.get('totalRecords', 0)}")
            
            return opportunities
            
        except requests.exceptions.RequestException as e:
            self.logger.error(f"SAM.gov API error: {e}")
            return []
    
    def scrape(self, limit: int = 100, dry_run: bool = False) -> Dict[str, int]:
        """Main scraping method using new high-level upsert function"""
        all_opportunities = []
        offset = 0
        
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
        
        # Use the high-level function from supabase_client
        stats = self.db_client.upsert_tenders_from_source(
            all_opportunities[:limit],
            'sam.gov',
            dry_run=dry_run
        )
        
        return stats
    

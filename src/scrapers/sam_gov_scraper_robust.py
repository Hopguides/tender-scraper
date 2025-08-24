import os
import requests
from datetime import datetime
from typing import List, Dict, Any, Optional
from .base_scraper import BaseScraper
import time
import logging
from tenacity import retry, stop_after_attempt, wait_exponential, retry_if_exception_type

logger = logging.getLogger(__name__)


class SamGovScraperRobust(BaseScraper):
    """Robust SAM.gov scraper with proper pagination and rate limiting."""
    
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
        
        # Rate limit tracking
        self.rate_limit_remaining = None
        self.rate_limit_reset = None
    
    def _rate_limit(self):
        """Enforce SAM.gov rate limits (10 calls per minute)."""
        elapsed = time.time() - self.last_call_time
        if elapsed < self.min_time_between_calls:
            sleep_time = self.min_time_between_calls - elapsed
            self.logger.info(f"Rate limiting: sleeping {sleep_time:.2f} seconds")
            time.sleep(sleep_time)
        self.last_call_time = time.time()
    
    def _handle_429_error(self, response: requests.Response):
        """Handle 429 rate limit errors with retry-after header."""
        if response.status_code == 429:
            retry_after = int(response.headers.get('Retry-After', 60))
            self.logger.warning(f"🚨 Rate limit hit (429). Waiting {retry_after} seconds...")
            self.logger.info(f"Response headers: {dict(response.headers)}")
            time.sleep(retry_after)
            raise requests.exceptions.RequestException("Rate limit - retrying after wait")
    
    @retry(
        stop=stop_after_attempt(5),
        wait=wait_exponential(multiplier=1, min=4, max=60),
        retry=retry_if_exception_type(requests.exceptions.RequestException)
    )
    def _make_api_request(self, params: dict) -> dict:
        """Make API request with retry logic and proper error handling."""
        self._rate_limit()
        
        self.logger.debug(f"Making request with params: {params}")
        
        try:
            response = self.session.get(
                self.base_url,
                params=params,
                timeout=30
            )
            
            # Log response headers for debugging
            self.logger.debug(f"Response status: {response.status_code}")
            self.logger.debug(f"Response headers: {dict(response.headers)}")
            
            # Update rate limit info from headers
            if 'X-RateLimit-Remaining' in response.headers:
                self.rate_limit_remaining = int(response.headers['X-RateLimit-Remaining'])
                self.logger.info(f"Rate limit remaining: {self.rate_limit_remaining}")
                
            if 'X-RateLimit-Reset' in response.headers:
                self.rate_limit_reset = int(response.headers['X-RateLimit-Reset'])
                reset_time = datetime.fromtimestamp(self.rate_limit_reset)
                self.logger.info(f"Rate limit resets at: {reset_time}")
            
            # Handle 429 specifically
            self._handle_429_error(response)
            
            # Raise for other HTTP errors
            response.raise_for_status()
            
            return response.json()
            
        except requests.exceptions.Timeout:
            self.logger.error("Request timeout - will retry")
            raise
        except requests.exceptions.ConnectionError:
            self.logger.error("Connection error - will retry")
            raise
        except Exception as e:
            self.logger.error(f"Unexpected error: {e}")
            raise
    
    def fetch_all_opportunities_with_pagination(self, limit: Optional[int] = None) -> List[dict]:
        """
        Fetch ALL opportunities using proper pagination.
        Handles both offset-based and token-based pagination.
        """
        all_opportunities = []
        page_num = 1
        offset = 0
        next_page_token = None
        
        # Base params
        base_params = {
            'api_key': self.api_key,
            'postedFrom': datetime.now().strftime('%m/%d/%Y'),
            'postedTo': datetime.now().strftime('%m/%d/%Y'),
            'limit': 100  # Always use max page size
        }
        
        while True:
            # Update params for pagination
            params = base_params.copy()
            
            # Check if API uses token-based pagination
            if next_page_token:
                params['pageToken'] = next_page_token
            else:
                params['offset'] = offset
            
            self.logger.info(f"📄 Fetching page {page_num} (offset: {offset})...")
            
            try:
                data = self._make_api_request(params)
                
                # Extract opportunities
                opportunities = data.get('opportunitiesData', [])
                
                if not opportunities:
                    self.logger.info("No more opportunities found. Stopping pagination.")
                    break
                
                all_opportunities.extend(opportunities)
                
                self.logger.info(
                    f"✅ Page {page_num}: Found {len(opportunities)} opportunities. "
                    f"Total so far: {len(all_opportunities)}"
                )
                
                # Check for next page token (if API provides it)
                pagination_info = data.get('pagination', {})
                next_page_token = pagination_info.get('nextPageToken')
                
                # Also check if there's a flag indicating more pages
                has_more = pagination_info.get('hasMore', True)
                
                # Update offset for next iteration
                offset += len(opportunities)
                page_num += 1
                
                # Check if we've reached user-specified limit
                if limit and len(all_opportunities) >= limit:
                    self.logger.info(f"Reached requested limit of {limit}. Stopping.")
                    return all_opportunities[:limit]
                
                # Safety check - if we get less than requested, we're probably at the end
                if len(opportunities) < base_params['limit']:
                    self.logger.info("Received less than requested limit. Assuming end of data.")
                    break
                
                # Additional safety - check total records if provided
                total_records = data.get('totalRecords')
                if total_records and len(all_opportunities) >= total_records:
                    self.logger.info(f"Fetched all {total_records} available records.")
                    break
                
                # If no next page token and no more flag, check offset
                if not next_page_token and not has_more:
                    self.logger.info("No pagination indicators. Checking if more data exists...")
                    # Continue with offset-based pagination
                    
            except Exception as e:
                self.logger.error(f"Failed to fetch page {page_num}: {e}")
                self.logger.warning(f"Returning {len(all_opportunities)} opportunities fetched so far.")
                break
        
        self.logger.info(f"🎯 Pagination complete. Total opportunities fetched: {len(all_opportunities)}")
        return all_opportunities
    
    def scrape(self, limit: int = 100, dry_run: bool = False, verbose: bool = False) -> Dict[str, int]:
        """
        Main scraping method with robust pagination and error handling.
        
        Args:
            limit: Maximum number of records to fetch
            dry_run: If True, don't save to database
            verbose: If True, enable detailed logging
        """
        # Set logging level based on verbose flag
        if verbose:
            self.logger.setLevel(logging.DEBUG)
            logging.getLogger('requests').setLevel(logging.DEBUG)
        
        self.logger.info(f"🚀 Starting SAM.gov scrape - limit: {limit}, dry_run: {dry_run}")
        
        # Fetch all opportunities with robust pagination
        all_opportunities = self.fetch_all_opportunities_with_pagination(limit=limit)
        
        if not all_opportunities:
            self.logger.warning("No opportunities found.")
            return {'total': 0, 'success': 0, 'failed': 0}
        
        self.logger.info(f"📊 Fetched {len(all_opportunities)} opportunities. Processing...")
        
        # Use the high-level function from supabase_client
        stats = self.db_client.upsert_tenders_from_source(
            all_opportunities,
            'sam.gov',
            dry_run=dry_run
        )
        
        # Log final stats
        self.logger.info(f"✅ Scraping complete: {stats}")
        
        # Log rate limit status
        if self.rate_limit_remaining is not None:
            self.logger.info(f"⏱️  Final rate limit status: {self.rate_limit_remaining} calls remaining")
        
        return stats
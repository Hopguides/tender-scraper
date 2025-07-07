from abc import ABC, abstractmethod
from typing import List, Dict, Any, Optional
from datetime import datetime
import time
import logging
from pydantic import BaseModel, Field
import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

logger = logging.getLogger(__name__)


class TenderData(BaseModel):
    external_id: str
    title: str
    description: Optional[str] = None
    publication_date: Optional[datetime] = None
    deadline: Optional[datetime] = None
    estimated_value: Optional[float] = None
    currency: Optional[str] = None
    contracting_authority: Optional[str] = None
    contact_email: Optional[str] = None
    tender_url: str
    cpv_codes: List[str] = Field(default_factory=list)
    status: str = "active"
    raw_data: Dict[str, Any] = Field(default_factory=dict)


class ScrapingResult(BaseModel):
    success: bool
    records_found: int
    records_new: int
    records_updated: int
    error_message: Optional[str] = None
    tenders: List[TenderData] = Field(default_factory=list)


class BaseScraper(ABC):
    def __init__(self, source_id: str, base_url: str, config: Dict[str, Any] = None):
        self.source_id = source_id
        self.base_url = base_url
        self.config = config or {}
        self.session = self._create_session()
        
    def _create_session(self) -> requests.Session:
        session = requests.Session()
        
        # Retry strategija
        retry_strategy = Retry(
            total=3,
            backoff_factor=1,
            status_forcelist=[429, 500, 502, 503, 504],
        )
        
        adapter = HTTPAdapter(max_retries=retry_strategy)
        session.mount("http://", adapter)
        session.mount("https://", adapter)
        
        # Osnovni headers
        session.headers.update({
            'User-Agent': 'TenderScraper/1.0 (Contact: admin@tenderscraper.com)'
        })
        
        return session
    
    def _handle_rate_limit(self, response: requests.Response) -> bool:
        if response.status_code == 429:
            retry_after = int(response.headers.get('Retry-After', 60))
            logger.warning(f"Rate limit hit. Waiting {retry_after} seconds...")
            time.sleep(retry_after)
            return True
        return False
    
    def _exponential_backoff(self, attempt: int, base_delay: float = 1.0) -> None:
        delay = base_delay * (2 ** attempt)
        logger.info(f"Exponential backoff: waiting {delay:.2f} seconds (attempt {attempt})")
        time.sleep(delay)
    
    @abstractmethod
    def scrape(self, limit: Optional[int] = None) -> ScrapingResult:
        pass
    
    @abstractmethod
    def test_connection(self) -> bool:
        pass
    
    @abstractmethod
    def get_tender_details(self, tender_id: str) -> Optional[TenderData]:
        pass
    
    def validate_tender_data(self, tender: TenderData) -> bool:
        if not tender.external_id or not tender.title or not tender.tender_url:
            logger.warning(f"Invalid tender data: missing required fields")
            return False
        
        if tender.deadline and tender.deadline < datetime.now():
            logger.debug(f"Tender {tender.external_id} has expired deadline")
            
        return True
    
    def close(self):
        if self.session:
            self.session.close()
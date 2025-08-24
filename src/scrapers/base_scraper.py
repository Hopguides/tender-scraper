from abc import ABC, abstractmethod
from typing import Dict, Any, Optional
import logging
import os
try:
    from ..database.supabase_client import SupabaseClient
except ImportError:
    import sys
    import os
    sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from database.supabase_client import SupabaseClient

logger = logging.getLogger(__name__)


class BaseScraper(ABC):
    """Poenostavljen base scraper - samo osnovne funkcionalnosti."""
    
    def __init__(self, use_service_role: bool = True):
        """Osnovni init z database clientom."""
        self.db_client = SupabaseClient(use_service_role=use_service_role)
        self.logger = logging.getLogger(self.__class__.__name__)
        
        # Osnovne nastavitve - lahko jih override-a child class
        self.max_retries = 3
        self.base_delay = 1.0
    
    @abstractmethod
    def scrape(self, limit: int = 100, dry_run: bool = False) -> Dict[str, int]:
        """
        Glavna scraping metoda - mora biti implementirana v child classu.
        
        Args:
            limit: Maksimalno število zapisov za scraping
            dry_run: Če True, ne shrani v bazo, samo poroča statistike
            
        Returns:
            Dict z statistikami: {'total': X, 'success': Y, 'failed': Z}
        """
        pass
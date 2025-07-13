import os
import logging
from typing import Dict, Any, Optional
from dotenv import load_dotenv

# Setup logging first
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

def load_environment():
    """Load environment variables with Railway fallback"""
    try:
        # Za lokalni razvoj
        if os.path.exists('tender.env'):
            load_dotenv('tender.env')
            logger.info("✅ Loaded tender.env for local development")
        else:
            logger.info("ℹ️ Using Railway system environment variables")
    except Exception as e:
        logger.warning(f"⚠️ Environment loading warning: {e}")
    
    # Preveri kritične spremenljivke
    required_vars = [
        'SUPABASE_URL',
        'SUPABASE_KEY'
    ]
    
    missing = []
    for var in required_vars:
        if not os.getenv(var):
            missing.append(var)
    
    if missing:
        logger.error(f"❌ Missing environment variables: {missing}")
        # Don't raise exception for Railway - some vars might be set later
        logger.warning("⚠️ Some environment variables missing - check Railway dashboard")
    else:
        logger.info("✅ All critical environment variables loaded")

# Load environment on import
load_environment()


class Config:
    # Supabase
    SUPABASE_URL: str = os.getenv("SUPABASE_URL", "")
    SUPABASE_KEY: str = os.getenv("SUPABASE_KEY", "")
    
    # API Keys
    SAM_GOV_API_KEY: str = os.getenv("SAM_GOV_API_KEY", "")
    TED_API_KEY: str = os.getenv("TED_API_KEY", "")
    
    # Logging
    LOG_LEVEL: str = os.getenv("LOG_LEVEL", "INFO")
    LOG_FILE: str = os.getenv("LOG_FILE", "tender_scraper.log")
    
    # Scraping
    DEFAULT_LIMIT: int = int(os.getenv("DEFAULT_LIMIT", "100"))
    MAX_RETRIES: int = int(os.getenv("MAX_RETRIES", "3"))
    REQUEST_TIMEOUT: int = int(os.getenv("REQUEST_TIMEOUT", "30"))
    
    # Rate limiting
    RATE_LIMIT_DELAY: float = float(os.getenv("RATE_LIMIT_DELAY", "1.0"))
    
    @classmethod
    def get_source_config(cls, source_type: str) -> Dict[str, Any]:
        """Vrne konfiguracijo za specifičen tip vira"""
        configs = {
            "sam_gov": {
                "api_key": cls.SAM_GOV_API_KEY,
                "api_endpoint": "https://api.sam.gov/opportunities/v2/search",
                "rate_limit": 1000,  # requests per hour
                "timeout": cls.REQUEST_TIMEOUT
            },
            "ted": {
                "api_key": cls.TED_API_KEY,
                "api_endpoint": "https://api.ted.europa.eu/v3/notices/search",
                "rate_limit": 100,  # requests per minute
                "timeout": cls.REQUEST_TIMEOUT
            },
            "custom": {
                "timeout": cls.REQUEST_TIMEOUT
            }
        }
        
        return configs.get(source_type, {})
    
    @classmethod
    def validate(cls) -> bool:
        """Preveri, če so nastavljene potrebne konfiguracije"""
        required = [
            cls.SUPABASE_URL,
            cls.SUPABASE_KEY
        ]
        
        missing = [name for name, value in zip(
            ["SUPABASE_URL", "SUPABASE_KEY"], 
            required
        ) if not value]
        
        if missing:
            raise ValueError(f"Missing required configuration: {', '.join(missing)}")
        
        return True
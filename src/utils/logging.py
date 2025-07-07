import logging
import sys
from datetime import datetime
from typing import Optional

from .config import Config


def setup_logging(log_level: Optional[str] = None, log_file: Optional[str] = None) -> logging.Logger:
    """Nastavi logging za aplikacijo"""
    
    level = getattr(logging, (log_level or Config.LOG_LEVEL).upper(), logging.INFO)
    
    # Osnovni format
    formatter = logging.Formatter(
        '%(asctime)s - %(name)s - %(levelname)s - %(message)s',
        datefmt='%Y-%m-%d %H:%M:%S'
    )
    
    # Root logger
    root_logger = logging.getLogger()
    root_logger.setLevel(level)
    
    # Odstrani obstoječe handler-je
    for handler in root_logger.handlers[:]:
        root_logger.removeHandler(handler)
    
    # Console handler
    console_handler = logging.StreamHandler(sys.stdout)
    console_handler.setFormatter(formatter)
    root_logger.addHandler(console_handler)
    
    # File handler (če je nastavljen)
    if log_file or Config.LOG_FILE:
        file_handler = logging.FileHandler(log_file or Config.LOG_FILE)
        file_handler.setFormatter(formatter)
        root_logger.addHandler(file_handler)
    
    # Specifični logger za aplikacijo
    app_logger = logging.getLogger("tender_scraper")
    app_logger.setLevel(level)
    
    return app_logger


class ScrapingLogger:
    """Specialen logger za scraping operacije"""
    
    def __init__(self, source_name: str):
        self.source_name = source_name
        self.logger = logging.getLogger(f"tender_scraper.{source_name}")
        self.start_time = None
        self.stats = {
            "requests_made": 0,
            "records_found": 0,
            "records_processed": 0,
            "errors": 0
        }
    
    def start_scraping(self):
        """Označi začetek scraping operacije"""
        self.start_time = datetime.now()
        self.logger.info(f"Starting scraping for {self.source_name}")
    
    def log_request(self, url: str, status_code: int, duration: float):
        """Zabeležiti HTTP zahtevek"""
        self.stats["requests_made"] += 1
        self.logger.debug(
            f"Request to {url} - Status: {status_code}, Duration: {duration:.2f}s"
        )
    
    def log_records_found(self, count: int):
        """Zabeležiti število najdenih zapisov"""
        self.stats["records_found"] += count
        self.logger.info(f"Found {count} records in current batch")
    
    def log_record_processed(self, record_id: str, action: str = "processed"):
        """Zabeležiti obdelavo posameznega zapisa"""
        self.stats["records_processed"] += 1
        self.logger.debug(f"Record {record_id} {action}")
    
    def log_error(self, error: Exception, context: str = ""):
        """Zabeležiti napako"""
        self.stats["errors"] += 1
        self.logger.error(f"Error in {context}: {str(error)}")
    
    def finish_scraping(self):
        """Zaključi scraping in izpiši statistike"""
        if self.start_time:
            duration = datetime.now() - self.start_time
            self.logger.info(
                f"Scraping completed for {self.source_name} in {duration.total_seconds():.2f}s"
            )
            self.logger.info(f"Statistics: {self.stats}")
        else:
            self.logger.warning("finish_scraping called without start_scraping")
    
    def get_stats(self) -> dict:
        """Vrni statistike scraping operacije"""
        return self.stats.copy()
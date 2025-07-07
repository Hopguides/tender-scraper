#!/usr/bin/env python3
"""
Tender Scraper - Glavni orchestration script
"""

import argparse
import asyncio
import sys
from typing import List, Optional
import time
from datetime import datetime

from src.database.supabase_client import SupabaseClient
from src.database.models import Source, ScrapingLog
from src.scrapers.sam_gov_scraper import SAMGovScraper
from src.scrapers.ted_scraper import TEDScraper
from src.scrapers.base_scraper import BaseScraper
from src.utils.config import Config
from src.utils.logging import setup_logging, ScrapingLogger

# Nastavi logging
logger = setup_logging()


class TenderScraperOrchestrator:
    """Glavni orkestrator za scraping operacije"""
    
    def __init__(self):
        self.db = SupabaseClient()
        self.scrapers = {}
        
    def create_scraper(self, source: Source) -> Optional[BaseScraper]:
        """Kreiraj scraper za podani vir"""
        try:
            if source.source_type == "sam_gov":
                return SAMGovScraper(str(source.id), source.base_url, source.config)
            elif source.source_type == "ted":
                return TEDScraper(str(source.id), source.base_url, source.config)
            else:
                logger.warning(f"Unsupported source type: {source.source_type}")
                return None
        except Exception as e:
            logger.error(f"Error creating scraper for {source.name}: {e}")
            return None
    
    def scrape_source(self, source: Source, limit: Optional[int] = None) -> bool:
        """Izvedi scraping za posamezen vir"""
        scraper_logger = ScrapingLogger(source.name)
        scraper_logger.start_scraping()
        
        # Kreiraj scraping log v bazi
        log = self.db.create_scraping_log(source.id)
        if not log:
            logger.error(f"Failed to create scraping log for {source.name}")
            return False
        
        success = False
        
        try:
            # Kreiraj scraper
            scraper = self.create_scraper(source)
            if not scraper:
                raise Exception(f"Failed to create scraper for {source.name}")
            
            # Testiraj povezavo
            if not scraper.test_connection():
                raise Exception(f"Connection test failed for {source.name}")
            
            logger.info(f"Starting scraping for {source.name}")
            
            # Izvedi scraping
            result = scraper.scrape(limit=limit)
            
            if not result.success:
                raise Exception(result.error_message or "Scraping failed")
            
            # Shrani rezultate v bazo
            records_new = 0
            records_updated = 0
            
            for tender_data in result.tenders:
                try:
                    tender = self.db.upsert_tender(tender_data, source.id)
                    if tender:
                        records_new += 1
                        scraper_logger.log_record_processed(tender_data.external_id, "saved")
                except Exception as e:
                    logger.error(f"Error saving tender {tender_data.external_id}: {e}")
                    scraper_logger.log_error(e, f"saving tender {tender_data.external_id}")
            
            # Posodobi log
            self.db.update_scraping_log(log.id, {
                "status": "completed",
                "records_found": result.records_found,
                "records_new": records_new,
                "records_updated": records_updated
            })
            
            logger.info(f"Scraping completed for {source.name}: {result.records_found} found, {records_new} new")
            success = True
            
        except Exception as e:
            logger.error(f"Error scraping {source.name}: {e}")
            scraper_logger.log_error(e, "scraping")
            
            # Posodobi log z napako
            self.db.update_scraping_log(log.id, {
                "status": "failed",
                "error_message": str(e)
            })
        
        finally:
            scraper_logger.finish_scraping()
            if 'scraper' in locals():
                scraper.close()
        
        return success
    
    def scrape_all_sources(self, limit: Optional[int] = None) -> bool:
        """Izvedi scraping za vse aktivne vire"""
        sources = self.db.get_sources(active_only=True)
        
        if not sources:
            logger.warning("No active sources found")
            return False
        
        logger.info(f"Starting scraping for {len(sources)} sources")
        
        success_count = 0
        
        for source in sources:
            try:
                if self.scrape_source(source, limit):
                    success_count += 1
                
                # Kratka pavza med viri
                time.sleep(1)
                
            except Exception as e:
                logger.error(f"Unexpected error scraping {source.name}: {e}")
        
        logger.info(f"Scraping completed: {success_count}/{len(sources)} sources successful")
        return success_count > 0
    
    def list_sources(self):
        """Prikaži vse vire"""
        sources = self.db.get_sources(active_only=False)
        
        if not sources:
            print("No sources found")
            return
        
        print(f"Found {len(sources)} sources:")
        print("-" * 80)
        
        for source in sources:
            status = "✅ Active" if source.is_active else "❌ Inactive"
            print(f"{source.name:<30} {source.source_type:<10} {status}")
        
        print("-" * 80)
    
    def test_all_connections(self):
        """Testiraj povezavo z vsemi viri"""
        sources = self.db.get_sources(active_only=True)
        
        if not sources:
            print("No active sources found")
            return
        
        print(f"Testing {len(sources)} sources:")
        print("-" * 50)
        
        for source in sources:
            try:
                scraper = self.create_scraper(source)
                if not scraper:
                    print(f"{source.name:<30} ❌ Failed to create scraper")
                    continue
                
                if scraper.test_connection():
                    print(f"{source.name:<30} ✅ Connection OK")
                else:
                    print(f"{source.name:<30} ❌ Connection failed")
                
                scraper.close()
                
            except Exception as e:
                print(f"{source.name:<30} ❌ Error: {e}")
        
        print("-" * 50)


def main():
    """Glavna funkcija"""
    parser = argparse.ArgumentParser(description="Tender Scraper")
    parser.add_argument(
        "command",
        choices=["scrape", "scrape-all", "list-sources", "test-connections", "gui"],
        help="Command to execute"
    )
    parser.add_argument(
        "--source",
        help="Source name for single source operations"
    )
    parser.add_argument(
        "--limit",
        type=int,
        help="Limit number of records to scrape"
    )
    parser.add_argument(
        "--config-check",
        action="store_true",
        help="Check configuration before running"
    )
    
    args = parser.parse_args()
    
    # Preveri konfiguracijo
    if args.config_check:
        try:
            Config.validate()
            print("✅ Configuration is valid")
        except ValueError as e:
            print(f"❌ Configuration error: {e}")
            sys.exit(1)
    
    # Kreiraj orkestrator
    try:
        orchestrator = TenderScraperOrchestrator()
    except Exception as e:
        logger.error(f"Failed to initialize orchestrator: {e}")
        sys.exit(1)
    
    # Izvedi ukaz
    if args.command == "scrape":
        if not args.source:
            print("Error: --source is required for scrape command")
            sys.exit(1)
        
        # Najdi vir po imenu
        sources = orchestrator.db.get_sources(active_only=False)
        source = next((s for s in sources if s.name == args.source), None)
        
        if not source:
            print(f"Error: Source '{args.source}' not found")
            sys.exit(1)
        
        success = orchestrator.scrape_source(source, args.limit)
        sys.exit(0 if success else 1)
    
    elif args.command == "scrape-all":
        success = orchestrator.scrape_all_sources(args.limit)
        sys.exit(0 if success else 1)
    
    elif args.command == "list-sources":
        orchestrator.list_sources()
    
    elif args.command == "test-connections":
        orchestrator.test_all_connections()
    
    elif args.command == "gui":
        # Zaženi Streamlit GUI
        import subprocess
        try:
            subprocess.run([
                sys.executable, "-m", "streamlit", "run", 
                "src/gui/streamlit_app.py"
            ], check=True)
        except subprocess.CalledProcessError as e:
            print(f"Error running GUI: {e}")
            sys.exit(1)


if __name__ == "__main__":
    main()
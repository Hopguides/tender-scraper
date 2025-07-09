from supabase import create_client, Client
from typing import List, Optional, Dict, Any
from datetime import datetime
import logging
import os
from uuid import UUID
from dotenv import load_dotenv

from .models import Source, Tender, ScrapingLog
from ..scrapers.base_scraper import TenderData

# Load environment variables - Railway uses system env, local uses tender.env
try:
    load_dotenv('tender.env')  # For local development
except:
    pass  # Railway doesn't have tender.env, uses system environment

logger = logging.getLogger(__name__)


class SupabaseClient:
    def __init__(self, url: str = None, key: str = None):
        self.url = url or os.getenv("SUPABASE_URL")
        self.key = key or os.getenv("SUPABASE_KEY")
        
        if not self.url or not self.key:
            raise ValueError("Supabase URL and key must be provided")
        
        # Create Supabase client with explicit options for Railway compatibility
        try:
            self.client: Client = create_client(
                self.url, 
                self.key,
                options={
                    "auto_refresh_token": True,
                    "persist_session": False
                }
            )
        except Exception as e:
            # Fallback for older Supabase versions
            logger.warning(f"Advanced client options failed, using basic client: {e}")
            self.client: Client = create_client(self.url, self.key)
    
    def get_sources(self, active_only: bool = True) -> List[Source]:
        try:
            query = self.client.table("sources").select("*")
            if active_only:
                query = query.eq("is_active", True)
            
            response = query.execute()
            return [Source(**source) for source in response.data]
        except Exception as e:
            logger.error(f"Error fetching sources: {e}")
            return []
    
    def get_source(self, source_id: UUID) -> Optional[Source]:
        try:
            response = self.client.table("sources").select("*").eq("id", str(source_id)).execute()
            if response.data:
                return Source(**response.data[0])
            return None
        except Exception as e:
            logger.error(f"Error fetching source {source_id}: {e}")
            return None
    
    def create_source(self, source: Source) -> Optional[Source]:
        try:
            data = source.dict(exclude_none=True)
            if 'id' in data:
                del data['id']
            
            response = self.client.table("sources").insert(data).execute()
            if response.data:
                return Source(**response.data[0])
            return None
        except Exception as e:
            logger.error(f"Error creating source: {e}")
            return None
    
    def update_source(self, source_id: UUID, updates: Dict[str, Any]) -> Optional[Source]:
        try:
            response = self.client.table("sources").update(updates).eq("id", str(source_id)).execute()
            if response.data:
                return Source(**response.data[0])
            return None
        except Exception as e:
            logger.error(f"Error updating source {source_id}: {e}")
            return None
    
    def upsert_tender(self, tender_data: TenderData, source_id: UUID) -> Optional[Tender]:
        try:
            tender_dict = tender_data.dict()
            tender_dict['source_id'] = str(source_id)
            tender_dict['last_updated'] = datetime.now().isoformat()
            
            # Convert datetime objects to ISO strings for JSON serialization
            for key, value in tender_dict.items():
                if isinstance(value, datetime):
                    tender_dict[key] = value.isoformat()
                elif value is None:
                    # Keep None values as they are (Supabase handles NULL)
                    pass
            
            response = self.client.table("tenders").upsert(
                tender_dict,
                on_conflict="source_id,external_id"
            ).execute()
            
            if response.data:
                return Tender(**response.data[0])
            return None
        except Exception as e:
            logger.error(f"Error upserting tender {tender_data.external_id}: {e}")
            return None
    
    def get_tenders(self, 
                   source_id: Optional[UUID] = None,
                   status: Optional[str] = None,
                   limit: Optional[int] = None) -> List[Tender]:
        try:
            query = self.client.table("tenders").select("*")
            
            if source_id:
                query = query.eq("source_id", str(source_id))
            if status:
                query = query.eq("status", status)
            if limit:
                query = query.limit(limit)
            
            query = query.order("publication_date", desc=True)
            
            response = query.execute()
            return [Tender(**tender) for tender in response.data]
        except Exception as e:
            logger.error(f"Error fetching tenders: {e}")
            return []
    
    def create_scraping_log(self, source_id: UUID) -> Optional[ScrapingLog]:
        try:
            log_data = {
                "source_id": str(source_id),
                "started_at": datetime.now().isoformat(),
                "status": "running"
            }
            
            response = self.client.table("scraping_logs").insert(log_data).execute()
            if response.data:
                return ScrapingLog(**response.data[0])
            return None
        except Exception as e:
            logger.error(f"Error creating scraping log: {e}")
            return None
    
    def update_scraping_log(self, log_id: UUID, updates: Dict[str, Any]) -> Optional[ScrapingLog]:
        try:
            if 'completed_at' not in updates and updates.get('status') in ['completed', 'failed']:
                updates['completed_at'] = datetime.now().isoformat()
            
            response = self.client.table("scraping_logs").update(updates).eq("id", str(log_id)).execute()
            if response.data:
                return ScrapingLog(**response.data[0])
            return None
        except Exception as e:
            logger.error(f"Error updating scraping log {log_id}: {e}")
            return None
    
    def get_scraping_logs(self, 
                         source_id: Optional[UUID] = None,
                         limit: Optional[int] = 50) -> List[ScrapingLog]:
        try:
            query = self.client.table("scraping_logs").select("*")
            
            if source_id:
                query = query.eq("source_id", str(source_id))
            
            if limit:
                query = query.limit(limit)
            
            query = query.order("started_at", desc=True)
            
            response = query.execute()
            return [ScrapingLog(**log) for log in response.data]
        except Exception as e:
            logger.error(f"Error fetching scraping logs: {e}")
            return []
    
    def get_statistics(self) -> Dict[str, Any]:
        try:
            sources_count = self.client.table("sources").select("count", count="exact").execute().count
            tenders_count = self.client.table("tenders").select("count", count="exact").execute().count
            
            active_tenders = self.client.table("tenders").select("count", count="exact").eq("status", "active").execute().count
            
            latest_scraping = self.client.table("scraping_logs").select("*").order("started_at", desc=True).limit(1).execute()
            
            return {
                "sources_count": sources_count,
                "tenders_count": tenders_count,
                "active_tenders": active_tenders,
                "latest_scraping": latest_scraping.data[0] if latest_scraping.data else None
            }
        except Exception as e:
            logger.error(f"Error fetching statistics: {e}")
            return {}
    
    def get_active_sources(self) -> List[Source]:
        """Get all active sources"""
        return self.get_sources(active_only=True)
    
    def test_connection(self) -> bool:
        try:
            response = self.client.table("sources").select("count", count="exact").execute()
            return response.count is not None
        except Exception as e:
            # Log detailed error for debugging
            logger.error(f"Database connection test failed: {e}")
            print(f"Database connection test failed: {e}")
            
            # Additional debugging info
            print(f"SUPABASE_URL length: {len(self.url) if self.url else 'None'}")
            print(f"SUPABASE_KEY length: {len(self.key) if self.key else 'None'}")
            
            return False
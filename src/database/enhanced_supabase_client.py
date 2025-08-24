"""
Enhanced Supabase client for full BidHunter schema
Supports both scraper operations and main SaaS platform
"""

import os
import json
import requests
from typing import Dict, Any, List, Optional, Union
from datetime import datetime
from uuid import UUID
import logging

from .enhanced_models import (
    Company, CompanyCapability, Tender, TenderMatch, 
    SavedSearch, AIConversation, NotificationQueue, Authority
)

logger = logging.getLogger(__name__)


class EnhancedSupabaseClient:
    """Enhanced Supabase client supporting full BidHunter schema"""
    
    def __init__(self, use_service_role: bool = False):
        self.url = os.getenv("SUPABASE_URL")
        if not self.url:
            raise ValueError("SUPABASE_URL not found")
            
        self.url = self.url.rstrip('/')
        
        # Select appropriate key
        if use_service_role:
            # Try new secret key format first
            self.key = os.getenv("SUPABASE_SECRET_KEY")
            if not self.key:
                # Fallback to legacy keys
                self.key = (
                    os.getenv("SUPABASE_SERVICE_KEY") or 
                    os.getenv("SUPABASE_SERVICE_ROLE_KEY")
                )
            
            if not self.key:
                raise ValueError("No secret key found!")
                
            print(f"🔑 USING SECRET KEY: {self.key[:15]}...{self.key[-10:]}")
            logger.info("✅ Using SECRET KEY (full access)")
        else:
            # Publishable key
            self.key = os.getenv("SUPABASE_KEY")
            if not self.key:
                raise ValueError("SUPABASE_KEY not found!")
            print(f"🔑 Using PUBLISHABLE KEY: {self.key[:15]}...{self.key[-10:]}")
            logger.info("Using PUBLISHABLE KEY (RLS applies)")
        
        # Setup headers
        self.headers = {
            "apikey": self.key,
            "Authorization": f"Bearer {self.key}",
            "Content-Type": "application/json",
            "Prefer": "return=minimal"
        }
        
        print(f"🌐 Headers apikey starts with: {self.headers['apikey'][:20]}...")
        print(f"🌐 Authorization starts with: {self.headers['Authorization'][:30]}...")

    # =============================================================================
    # BASIC CRUD OPERATIONS
    # =============================================================================
    
    def select(self, table: str, columns: str = "*", filters: Optional[Dict] = None, 
               order_by: Optional[str] = None, limit: Optional[int] = None) -> Union[List[Dict], Dict]:
        """Enhanced SELECT with filtering and ordering"""
        url = f"{self.url}/rest/v1/{table}"
        params = {"select": columns}
        
        # Add filters
        if filters:
            for key, value in filters.items():
                if isinstance(value, list):
                    params[f"{key}"] = f"in.({','.join(map(str, value))})"
                else:
                    params[f"{key}"] = f"eq.{value}"
        
        # Add ordering
        if order_by:
            params["order"] = order_by
            
        # Add limit
        if limit:
            params["limit"] = str(limit)
        
        try:
            response = requests.get(url, headers=self.headers, params=params)
            response.raise_for_status()
            return response.json()
        except Exception as e:
            logger.error(f"Select failed: {e}")
            print(f"Select failed: {response.status_code} - {response.text if 'response' in locals() else str(e)}")
            return []

    def insert(self, table: str, data: Union[Dict, List[Dict]], 
               upsert: bool = False) -> Union[Dict, List[Dict]]:
        """Enhanced INSERT with upsert support"""
        url = f"{self.url}/rest/v1/{table}"
        
        headers = self.headers.copy()
        if upsert:
            headers["Prefer"] = "resolution=merge-duplicates,return=representation"
        else:
            headers["Prefer"] = "return=representation"
        
        try:
            response = requests.post(url, headers=headers, json=data)
            response.raise_for_status()
            return response.json()
        except Exception as e:
            logger.error(f"Insert failed: {e}")
            print(f"Insert failed: {response.status_code} - {response.text if 'response' in locals() else str(e)}")
            return {}

    def update(self, table: str, data: Dict, filters: Dict) -> Union[Dict, List[Dict]]:
        """Enhanced UPDATE with filtering"""
        url = f"{self.url}/rest/v1/{table}"
        params = {}
        
        # Add filters
        for key, value in filters.items():
            params[f"{key}"] = f"eq.{value}"
        
        headers = self.headers.copy()
        headers["Prefer"] = "return=representation"
        
        try:
            response = requests.patch(url, headers=headers, params=params, json=data)
            response.raise_for_status()
            return response.json()
        except Exception as e:
            logger.error(f"Update failed: {e}")
            print(f"Update failed: {response.status_code} - {response.text if 'response' in locals() else str(e)}")
            return {}

    def delete(self, table: str, filters: Dict) -> bool:
        """Enhanced DELETE with filtering"""
        url = f"{self.url}/rest/v1/{table}"
        params = {}
        
        # Add filters
        for key, value in filters.items():
            params[f"{key}"] = f"eq.{value}"
        
        try:
            response = requests.delete(url, headers=self.headers, params=params)
            response.raise_for_status()
            return True
        except Exception as e:
            logger.error(f"Delete failed: {e}")
            print(f"Delete failed: {response.status_code} - {response.text if 'response' in locals() else str(e)}")
            return False

    # =============================================================================
    # COMPANY OPERATIONS
    # =============================================================================
    
    def create_company(self, company: Company) -> Optional[Dict]:
        """Create a new company"""
        data = company.dict(exclude_unset=True, exclude_none=True)
        if 'id' in data and data['id'] is None:
            del data['id']
        
        result = self.insert("companies", data)
        return result[0] if isinstance(result, list) and result else result

    def get_company(self, company_id: UUID) -> Optional[Dict]:
        """Get company by ID"""
        result = self.select("companies", filters={"id": str(company_id)})
        return result[0] if result else None

    def update_company(self, company_id: UUID, updates: Dict) -> Optional[Dict]:
        """Update company"""
        updates["updated_at"] = datetime.now().isoformat()
        result = self.update("companies", updates, {"id": str(company_id)})
        return result[0] if isinstance(result, list) and result else result

    # =============================================================================
    # CAPABILITY OPERATIONS
    # =============================================================================
    
    def create_capability(self, capability: CompanyCapability) -> Optional[Dict]:
        """Create a new company capability"""
        data = capability.dict(exclude_unset=True, exclude_none=True)
        if 'id' in data and data['id'] is None:
            del data['id']
        
        result = self.insert("company_capabilities", data)
        return result[0] if isinstance(result, list) and result else result

    def get_company_capabilities(self, company_id: UUID) -> List[Dict]:
        """Get all capabilities for a company"""
        return self.select("company_capabilities", filters={"company_id": str(company_id)})

    def update_capability(self, capability_id: UUID, updates: Dict) -> Optional[Dict]:
        """Update capability"""
        updates["updated_at"] = datetime.now().isoformat()
        result = self.update("company_capabilities", updates, {"id": str(capability_id)})
        return result[0] if isinstance(result, list) and result else result

    # =============================================================================
    # ENHANCED TENDER OPERATIONS
    # =============================================================================
    
    def create_tender(self, tender: Tender) -> Optional[Dict]:
        """Create a new tender with enhanced schema"""
        data = tender.dict(exclude_unset=True, exclude_none=True)
        if 'id' in data and data['id'] is None:
            del data['id']
        
        # Convert UUID fields to strings
        for field in ['authority_id']:
            if field in data and data[field]:
                data[field] = str(data[field])
        
        # Handle embedded objects
        if 'office_address' in data and data['office_address']:
            data['office_address'] = json.dumps(data['office_address'])
        
        if 'point_of_contact' in data and data['point_of_contact']:
            data['point_of_contact'] = json.dumps(data['point_of_contact'])
        
        if 'place_of_performance' in data and data['place_of_performance']:
            data['place_of_performance'] = json.dumps(data['place_of_performance'])
        
        result = self.insert("tenders", data, upsert=True)  # Use upsert for tenders
        return result[0] if isinstance(result, list) and result else result

    def get_tender(self, tender_id: UUID) -> Optional[Dict]:
        """Get tender by ID"""
        result = self.select("tenders", filters={"id": str(tender_id)})
        return result[0] if result else None

    def get_tender_by_external_id(self, external_id: str) -> Optional[Dict]:
        """Get tender by external ID (SAM.gov notice ID)"""
        result = self.select("tenders", filters={"external_id": external_id})
        return result[0] if result else None

    def get_active_tenders(self, limit: Optional[int] = None) -> List[Dict]:
        """Get active tenders"""
        return self.select("tenders", 
                         filters={"active": True, "status": "active"}, 
                         order_by="publication_date.desc",
                         limit=limit)

    def search_tenders(self, query: str, limit: int = 20) -> List[Dict]:
        """Search tenders by text (basic implementation)"""
        # This is a simple implementation - in production you'd use full-text search
        # or vector similarity search
        return self.select("tenders", 
                         filters={"title": f"ilike.*{query}*"}, 
                         limit=limit)

    # =============================================================================
    # TENDER MATCH OPERATIONS
    # =============================================================================
    
    def create_tender_match(self, match: TenderMatch) -> Optional[Dict]:
        """Create a new tender match"""
        data = match.dict(exclude_unset=True, exclude_none=True)
        if 'id' in data and data['id'] is None:
            del data['id']
        
        # Convert UUID fields to strings
        for field in ['company_id', 'tender_id']:
            if field in data and data[field]:
                data[field] = str(data[field])
        
        # Convert UUID lists to string lists
        if 'matching_capabilities' in data:
            data['matching_capabilities'] = [str(cap_id) for cap_id in data['matching_capabilities']]
        
        result = self.insert("tender_matches", data)
        return result[0] if isinstance(result, list) and result else result

    def get_company_matches(self, company_id: UUID, min_score: float = 0.7, 
                          limit: Optional[int] = None) -> List[Dict]:
        """Get matches for a company above minimum score"""
        return self.select("tender_matches", 
                         filters={"company_id": str(company_id), "final_score": f"gte.{min_score}"}, 
                         order_by="final_score.desc",
                         limit=limit)

    def get_tender_matches(self, tender_id: UUID) -> List[Dict]:
        """Get all matches for a tender"""
        return self.select("tender_matches", filters={"tender_id": str(tender_id)})

    # =============================================================================
    # SAVED SEARCH OPERATIONS
    # =============================================================================
    
    def create_saved_search(self, search: SavedSearch) -> Optional[Dict]:
        """Create a new saved search"""
        data = search.dict(exclude_unset=True, exclude_none=True)
        if 'id' in data and data['id'] is None:
            del data['id']
        
        data["company_id"] = str(data["company_id"])
        
        result = self.insert("saved_searches", data)
        return result[0] if isinstance(result, list) and result else result

    def get_company_searches(self, company_id: UUID) -> List[Dict]:
        """Get all saved searches for a company"""
        return self.select("saved_searches", filters={"company_id": str(company_id), "active": True})

    # =============================================================================
    # AI CONVERSATION OPERATIONS
    # =============================================================================
    
    def create_conversation(self, conversation: AIConversation) -> Optional[Dict]:
        """Create a new AI conversation"""
        data = conversation.dict(exclude_unset=True, exclude_none=True)
        if 'id' in data and data['id'] is None:
            del data['id']
        
        data["company_id"] = str(data["company_id"])
        if 'tender_id' in data and data['tender_id']:
            data["tender_id"] = str(data["tender_id"])
        
        # Convert messages to JSON
        if 'messages' in data:
            data['messages'] = json.dumps([msg.dict() if hasattr(msg, 'dict') else msg for msg in data['messages']])
        
        result = self.insert("ai_conversations", data)
        return result[0] if isinstance(result, list) and result else result

    def get_company_conversations(self, company_id: UUID) -> List[Dict]:
        """Get all conversations for a company"""
        return self.select("ai_conversations", 
                         filters={"company_id": str(company_id)}, 
                         order_by="created_at.desc")

    # =============================================================================
    # NOTIFICATION OPERATIONS
    # =============================================================================
    
    def create_notification(self, notification: NotificationQueue) -> Optional[Dict]:
        """Create a new notification"""
        data = notification.dict(exclude_unset=True, exclude_none=True)
        if 'id' in data and data['id'] is None:
            del data['id']
        
        data["company_id"] = str(data["company_id"])
        
        result = self.insert("notification_queue", data)
        return result[0] if isinstance(result, list) and result else result

    def get_pending_notifications(self, limit: Optional[int] = None) -> List[Dict]:
        """Get pending notifications for processing"""
        return self.select("notification_queue", 
                         filters={"status": "pending"}, 
                         order_by="created_at.asc",
                         limit=limit)

    def mark_notification_sent(self, notification_id: UUID) -> bool:
        """Mark notification as sent"""
        updates = {
            "status": "sent",
            "sent_at": datetime.now().isoformat()
        }
        result = self.update("notification_queue", updates, {"id": str(notification_id)})
        return bool(result)

    # =============================================================================
    # LEGACY OPERATIONS (backward compatibility)
    # =============================================================================
    
    def create_authority(self, authority: Authority) -> Optional[Dict]:
        """Create authority (legacy compatibility)"""
        data = authority.dict(exclude_unset=True, exclude_none=True)
        if 'id' in data and data['id'] is None:
            del data['id']
        
        result = self.insert("authorities", data)
        return result[0] if isinstance(result, list) and result else result

    def get_or_create_authority(self, name: str, organization_code: str = None) -> Dict:
        """Get existing authority or create new one"""
        # Try to find existing
        existing = self.select("authorities", filters={"name": name})
        if existing:
            return existing[0]
        
        # Create new
        authority = Authority(
            name=name,
            organization_code=organization_code
        )
        return self.create_authority(authority)

    # =============================================================================
    # BATCH OPERATIONS
    # =============================================================================
    
    def batch_insert_tenders(self, tenders: List[Tender]) -> List[Dict]:
        """Batch insert multiple tenders"""
        data_list = []
        for tender in tenders:
            data = tender.dict(exclude_unset=True, exclude_none=True)
            if 'id' in data and data['id'] is None:
                del data['id']
            
            # Handle embedded objects
            for field in ['office_address', 'point_of_contact', 'place_of_performance']:
                if field in data and data[field]:
                    data[field] = json.dumps(data[field])
            
            data_list.append(data)
        
        return self.insert("tenders", data_list, upsert=True)

    def batch_create_matches(self, matches: List[TenderMatch]) -> List[Dict]:
        """Batch create tender matches"""
        data_list = []
        for match in matches:
            data = match.dict(exclude_unset=True, exclude_none=True)
            if 'id' in data and data['id'] is None:
                del data['id']
            
            # Convert UUID fields
            data["company_id"] = str(data["company_id"])
            data["tender_id"] = str(data["tender_id"])
            
            if 'matching_capabilities' in data:
                data['matching_capabilities'] = [str(cap_id) for cap_id in data['matching_capabilities']]
            
            data_list.append(data)
        
        return self.insert("tender_matches", data_list)

    # =============================================================================
    # UTILITY METHODS
    # =============================================================================
    
    def health_check(self) -> bool:
        """Check if database connection is working"""
        try:
            result = self.select("companies", limit=1)
            return True
        except Exception as e:
            logger.error(f"Health check failed: {e}")
            return False

    def get_table_count(self, table: str) -> int:
        """Get count of records in table"""
        try:
            # Supabase doesn't have a direct count endpoint, so we estimate
            result = self.select(table, columns="id", limit=1000)
            return len(result) if isinstance(result, list) else 0
        except:
            return 0
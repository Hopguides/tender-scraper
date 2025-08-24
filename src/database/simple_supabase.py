# src/database/simple_supabase.py
import requests
import os
from typing import Dict, Any, List, Optional
import logging
from datetime import datetime

logger = logging.getLogger(__name__)

class SimpleSupabase:
    """Direct Supabase API client without SDK dependencies"""
    
    def __init__(self, use_service_role: bool = False):
        self.url = os.getenv("SUPABASE_URL")
        if not self.url:
            raise ValueError("SUPABASE_URL not found")
            
        # Remove trailing slash
        self.url = self.url.rstrip('/')
        
        # Select appropriate key WITH DEBUG INFO
        if use_service_role:
            # Najprej poskusi novi secret key format
            self.key = os.getenv("SUPABASE_SECRET_KEY")
            if not self.key:
                # Fallback na stari sistem za backwards compatibility
                self.key = (
                    os.getenv("SUPABASE_SERVICE_KEY") or 
                    os.getenv("SUPABASE_SERVICE_ROLE_KEY")
                )
            
            if not self.key:
                raise ValueError("No secret key found! Need SUPABASE_SECRET_KEY, SUPABASE_SERVICE_KEY or SUPABASE_SERVICE_ROLE_KEY")
            
            print(f"🔑 USING SECRET KEY: {self.key[:15]}...{self.key[-10:]}")
            print(f"🔑 Secret key length: {len(self.key)} characters")
            logger.info("✅ Using SECRET KEY (full access)")
        else:
            # Publishable key za frontend/public access
            self.key = os.getenv("SUPABASE_KEY")
            if not self.key:
                raise ValueError("SUPABASE_KEY not found!")
            print(f"🔑 Using PUBLISHABLE KEY: {self.key[:15]}...{self.key[-10:]}")
            print(f"🔑 Publishable key length: {len(self.key)} characters")
            logger.info("Using PUBLISHABLE KEY (RLS applies)")
        
        # KRITIČNO: Headers setup with debug
        self.headers = {
            "apikey": self.key,
            "Authorization": f"Bearer {self.key}",
            "Content-Type": "application/json",
            "Prefer": "return=representation"
        }
        
        # DEBUG: Print actual headers being sent
        print(f"🌐 Headers apikey starts with: {self.headers['apikey'][:20]}...")
        print(f"🌐 Authorization starts with: {self.headers['Authorization'][:30]}...")
        
        logger.info(f"✅ SimpleSupabase client initialized - URL: {self.url[:50]}...")
    
    def insert(self, table: str, data: Dict[str, Any]) -> Dict[str, Any]:
        """Insert single record"""
        url = f"{self.url}/rest/v1/{table}"
        
        try:
            response = requests.post(url, json=data, headers=self.headers, timeout=30)
            
            if response.status_code == 201:
                result = response.json()
                return result[0] if isinstance(result, list) and result else result
            elif response.status_code == 409:
                logger.warning(f"Duplicate record in {table}")
                return {"error": "duplicate"}
            else:
                logger.error(f"Insert failed: {response.status_code} - {response.text[:200]}")
                return {"error": f"HTTP {response.status_code}"}
                
        except requests.exceptions.RequestException as e:
            logger.error(f"Insert request failed: {e}")
            return {"error": str(e)}
    
    def upsert(self, table: str, data: Dict[str, Any], on_conflict: str = None) -> Dict[str, Any]:
        """Upsert single record"""
        headers = self.headers.copy()
        headers["Prefer"] = "resolution=merge-duplicates,return=representation"
        
        url = f"{self.url}/rest/v1/{table}"
        
        try:
            response = requests.post(url, json=data, headers=headers, timeout=30)
            
            if response.status_code in [200, 201]:
                result = response.json()
                return result[0] if isinstance(result, list) and result else result
            else:
                logger.error(f"Upsert failed: {response.status_code} - {response.text[:200]}")
                return {"error": f"HTTP {response.status_code}"}
                
        except requests.exceptions.RequestException as e:
            logger.error(f"Upsert request failed: {e}")
            return {"error": str(e)}
    
    def select(self, table: str, filters: Dict[str, Any] = None, limit: int = None) -> List[Dict[str, Any]]:
        """Select records with optional filters"""
        url = f"{self.url}/rest/v1/{table}"
        
        query_parts = []
        if filters:
            for key, value in filters.items():
                if value is not None:
                    query_parts.append(f"{key}=eq.{value}")
        
        if limit:
            query_parts.append(f"limit={limit}")
            
        if query_parts:
            url += "?" + "&".join(query_parts)
        
        try:
            response = requests.get(url, headers=self.headers, timeout=30)
            
            if response.status_code == 200:
                return response.json()
            else:
                logger.error(f"Select failed: {response.status_code} - {response.text[:200]}")
                return []
                
        except requests.exceptions.RequestException as e:
            logger.error(f"Select request failed: {e}")
            return []
    
    def batch_upsert(self, table: str, data_list: List[Dict[str, Any]]) -> Dict[str, Any]:
        """Batch upsert multiple records"""
        headers = self.headers.copy()
        headers["Prefer"] = "resolution=merge-duplicates,return=representation"
        
        url = f"{self.url}/rest/v1/{table}"
        
        try:
            response = requests.post(url, json=data_list, headers=headers, timeout=60)
            
            if response.status_code in [200, 201]:
                result = response.json()
                return {
                    "success": True,
                    "count": len(result) if isinstance(result, list) else 1,
                    "data": result
                }
            else:
                logger.error(f"Batch upsert failed: {response.status_code} - {response.text[:200]}")
                return {
                    "success": False,
                    "error": f"HTTP {response.status_code}",
                    "count": 0
                }
                
        except requests.exceptions.RequestException as e:
            logger.error(f"Batch upsert request failed: {e}")
            return {
                "success": False,
                "error": str(e),
                "count": 0
            }
    
    def delete(self, table: str, filters: Dict[str, Any]) -> bool:
        """Delete records matching filters"""
        url = f"{self.url}/rest/v1/{table}"
        
        query_parts = []
        for key, value in filters.items():
            if value is not None:
                query_parts.append(f"{key}=eq.{value}")
        
        if query_parts:
            url += "?" + "&".join(query_parts)
        else:
            logger.error("Delete requires filters to prevent accidental table wipe")
            return False
        
        try:
            response = requests.delete(url, headers=self.headers, timeout=30)
            
            if response.status_code == 204:
                return True
            else:
                logger.error(f"Delete failed: {response.status_code} - {response.text[:200]}")
                return False
                
        except requests.exceptions.RequestException as e:
            logger.error(f"Delete request failed: {e}")
            return False
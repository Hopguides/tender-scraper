from pydantic import BaseModel, Field
from typing import Optional, List, Dict, Any
from datetime import datetime
from uuid import UUID


class Source(BaseModel):
    id: Optional[UUID] = None
    name: str
    base_url: str
    api_endpoint: Optional[str] = None
    source_type: str
    is_active: bool = True
    config: Dict[str, Any] = Field(default_factory=dict)
    created_at: Optional[datetime] = None


class Tender(BaseModel):
    id: Optional[UUID] = None
    source_id: UUID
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
    last_updated: Optional[datetime] = None


class ScrapingLog(BaseModel):
    id: Optional[UUID] = None
    source_id: UUID
    started_at: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    records_found: Optional[int] = None
    records_new: Optional[int] = None
    records_updated: Optional[int] = None
    status: str = "running"
    error_message: Optional[str] = None
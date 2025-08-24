from pydantic import BaseModel, Field, validator
from typing import Optional, List, Dict, Any
from datetime import datetime
from uuid import UUID
import re


class Authority(BaseModel):
    """Poenostavljen model za organe/ustanove."""
    id: Optional[UUID] = None
    name: str
    authority_type: Optional[str] = None
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None


class Tender(BaseModel):
    """Complete tender model with all SAM.gov fields."""
    id: Optional[UUID] = None
    authority_id: Optional[UUID] = None
    external_id: str
    source_url: Optional[str] = None
    title: str
    description: Optional[str] = None
    
    # SAM.gov specific fields
    solicitation_number: Optional[str] = None
    opportunity_type: Optional[str] = None  # type field from API
    base_type: Optional[str] = None
    set_aside_code: Optional[str] = None
    set_aside: Optional[str] = None
    active: Optional[bool] = True
    
    # Dates
    publication_date: Optional[datetime] = None
    deadline: Optional[datetime] = None
    archive_date: Optional[datetime] = None
    
    # Financial
    value_estimate: Optional[float] = None
    currency: str = 'USD'
    
    # Organization
    organization_codes: Optional[str] = None
    
    # Codes
    naics_codes: List[str] = Field(default_factory=list)
    psc_codes: List[str] = Field(default_factory=list)
    
    # Place of Performance
    pop_state: Optional[str] = None
    pop_zip: Optional[str] = None
    
    # Metadata
    raw_data: Dict[str, Any] = Field(default_factory=dict)
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None
    
    @validator('value_estimate', pre=True)
    def parse_value_estimate(cls, v):
        """Robustno parsiranje vrednosti iz različnih formatov."""
        if v is None:
            return None
        if isinstance(v, (int, float)):
            return float(v)
        if isinstance(v, str):
            # Odstrani vse kar ni številka ali pika
            cleaned = re.sub(r'[^\d.]', '', v)
            try:
                return float(cleaned) if cleaned else None
            except ValueError:
                return None
        return None
    
    @validator('naics_codes', 'psc_codes', pre=True)
    def parse_code_lists(cls, v):
        """Zagotovi da so kode vedno seznam stringov."""
        if v is None:
            return []
        if isinstance(v, list):
            return [str(code) for code in v if code]
        if isinstance(v, str):
            return [v] if v else []
        return []


class SamGovOpportunity(BaseModel):
    """Specifični model za SAM.gov API response validacijo."""
    noticeId: str
    title: str
    uiLink: Optional[str] = None
    description: Optional[str] = None
    postedDate: Optional[str] = None
    responseDeadLine: Optional[str] = None
    awardAmount: Optional[str] = None
    fullParentPathName: Optional[str] = None
    organizationHierarchy: Optional[Dict[str, Any]] = None
    naicsCode: Optional[List[str]] = Field(default_factory=list)
    classificationCode: Optional[List[str]] = Field(default_factory=list)
    
    class Config:
        extra = "allow"  # Dovoli dodatna polja za raw_data
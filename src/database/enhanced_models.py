"""
Enhanced Pydantic models for full BidHunter schema
Supports both scraper backend and main SaaS platform
"""

from pydantic import BaseModel, Field, validator
from typing import Optional, List, Dict, Any, Union
from datetime import datetime
from uuid import UUID
from enum import Enum
import re


# =============================================================================
# ENUMS
# =============================================================================

class CompanySize(str, Enum):
    SMALL = "small"
    MEDIUM = "medium" 
    LARGE = "large"
    ENTERPRISE = "enterprise"

class CapabilityType(str, Enum):
    SERVICE = "service"
    PRODUCT = "product"
    CERTIFICATION = "certification"
    NAICS = "naics"

class ProficiencyLevel(str, Enum):
    BEGINNER = "beginner"
    INTERMEDIATE = "intermediate"
    EXPERT = "expert"
    CERTIFIED = "certified"

class TenderStatus(str, Enum):
    ACTIVE = "active"
    CLOSED = "closed"
    AWARDED = "awarded"
    CANCELLED = "cancelled"

class MatchStatus(str, Enum):
    PENDING = "pending"
    REVIEWED = "reviewed"
    INTERESTED = "interested"
    IGNORED = "ignored"

class NotificationStatus(str, Enum):
    PENDING = "pending"
    SENT = "sent"
    FAILED = "failed"
    READ = "read"

class NotificationType(str, Enum):
    NEW_MATCH = "new_match"
    SEARCH_RESULTS = "search_results"
    DEADLINE_REMINDER = "deadline_reminder"

class ConversationStatus(str, Enum):
    ACTIVE = "active"
    COMPLETED = "completed"
    ARCHIVED = "archived"


# =============================================================================
# CORE MODELS
# =============================================================================

class Address(BaseModel):
    """Address structure for companies and contacts"""
    street: Optional[str] = None
    city: Optional[str] = None
    state: Optional[str] = None
    zip: Optional[str] = None
    country: Optional[str] = "USA"

class Contact(BaseModel):
    """Contact information structure"""
    name: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    title: Optional[str] = None
    type: Optional[str] = None  # 'primary', 'secondary'

class Company(BaseModel):
    """User companies with profiles"""
    id: Optional[UUID] = None
    name: str
    description: Optional[str] = None
    industry: Optional[str] = None
    website: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None
    address: Optional[Address] = None
    size: Optional[CompanySize] = None
    founded_year: Optional[int] = None
    duns_number: Optional[str] = None
    cage_code: Optional[str] = None
    certifications: List[Dict[str, Any]] = Field(default_factory=list)
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None

class CompanyCapability(BaseModel):
    """Granular company skills/certifications"""
    id: Optional[UUID] = None
    company_id: UUID
    capability_type: CapabilityType
    name: str
    description: Optional[str] = None
    naics_code: Optional[str] = None
    proficiency_level: Optional[ProficiencyLevel] = None
    years_experience: Optional[int] = None
    embedding: Optional[List[float]] = None  # Vector embedding
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None

class Tender(BaseModel):
    """Enhanced tender model supporting full BidHunter schema"""
    id: Optional[UUID] = None
    
    # Basic tender info
    external_id: str  # SAM.gov notice ID
    source_url: Optional[str] = None
    title: str
    description: Optional[str] = None
    
    # Dates and deadlines
    publication_date: Optional[datetime] = None
    deadline: Optional[datetime] = None
    archive_date: Optional[datetime] = None
    
    # Financial info
    value_estimate: Optional[float] = None
    currency: str = "USD"
    
    # Classification
    solicitation_number: Optional[str] = None
    type: Optional[str] = None  # 'Combined Synopsis/Solicitation', etc.
    base_type: Optional[str] = None
    archive_type: Optional[str] = None
    
    # Government agency info
    agency_name: Optional[str] = None
    department: Optional[str] = None
    office_address: Optional[Address] = None
    point_of_contact: List[Contact] = Field(default_factory=list)
    
    # Contract details
    naics_codes: List[str] = Field(default_factory=list)
    set_aside_code: Optional[str] = None
    set_aside_description: Optional[str] = None
    place_of_performance: Optional[Address] = None
    pop_state: Optional[str] = None
    pop_zip: Optional[str] = None
    
    # Status and flags
    active: bool = True
    status: TenderStatus = TenderStatus.ACTIVE
    
    # AI and search
    embedding: Optional[List[float]] = None  # Vector embedding
    keywords: List[str] = Field(default_factory=list)
    requirements_extracted: Optional[Dict[str, Any]] = None
    
    # Metadata
    raw_data: Dict[str, Any] = Field(default_factory=dict)
    source_system: str = "sam.gov"
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None
    
    @validator('value_estimate', pre=True)
    def parse_value_estimate(cls, v):
        """Robustly parse value from various formats"""
        if v is None:
            return None
        if isinstance(v, (int, float)):
            return float(v)
        if isinstance(v, str):
            # Remove everything that's not a digit or decimal point
            cleaned = re.sub(r'[^\d.]', '', v)
            try:
                return float(cleaned) if cleaned else None
            except ValueError:
                return None
        return None
    
    @validator('naics_codes', 'keywords', pre=True)
    def parse_string_lists(cls, v):
        """Ensure codes/keywords are always list of strings"""
        if v is None:
            return []
        if isinstance(v, list):
            return [str(item) for item in v if item]
        if isinstance(v, str):
            return [v] if v else []
        return []

class TenderMatch(BaseModel):
    """Pre-calculated AI matches between companies and tenders"""
    id: Optional[UUID] = None
    company_id: UUID
    tender_id: UUID
    
    # Matching scores
    similarity_score: float = Field(..., ge=0.0, le=1.0)
    naics_match_bonus: float = Field(default=0.0, ge=0.0, le=1.0)
    location_match_bonus: float = Field(default=0.0, ge=0.0, le=1.0)
    set_aside_penalty: float = Field(default=0.0, ge=0.0, le=1.0)
    final_score: float = Field(..., ge=0.0, le=1.0)
    
    # Match details
    matching_capabilities: List[UUID] = Field(default_factory=list)
    match_reasoning: Optional[str] = None
    confidence_level: Optional[str] = None  # 'low', 'medium', 'high'
    
    # Status
    status: MatchStatus = MatchStatus.PENDING
    user_feedback: Optional[int] = Field(None, ge=1, le=5)  # 1-5 rating
    
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None

class SavedSearch(BaseModel):
    """User's saved search criteria"""
    id: Optional[UUID] = None
    company_id: UUID
    
    # Search parameters
    name: str
    description: Optional[str] = None
    keywords: List[str] = Field(default_factory=list)
    naics_codes: List[str] = Field(default_factory=list)
    agencies: List[str] = Field(default_factory=list)
    states: List[str] = Field(default_factory=list)
    min_value: Optional[float] = None
    max_value: Optional[float] = None
    set_aside_types: List[str] = Field(default_factory=list)
    
    # AI search
    semantic_query: Optional[str] = None
    embedding: Optional[List[float]] = None
    
    # Notification settings
    email_notifications: bool = True
    frequency: str = "daily"  # 'realtime', 'daily', 'weekly'
    last_run_at: Optional[datetime] = None
    
    # Status
    active: bool = True
    
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None

class AIMessage(BaseModel):
    """Single message in AI conversation"""
    role: str  # 'user' or 'assistant'
    content: str
    timestamp: datetime
    tokens_used: Optional[int] = None

class AIConversation(BaseModel):
    """Chat history with AI assistant"""
    id: Optional[UUID] = None
    company_id: UUID
    tender_id: Optional[UUID] = None
    
    # Conversation details
    title: Optional[str] = None
    context_type: Optional[str] = None  # 'tender_analysis', 'capability_extraction', 'search_help'
    
    # Messages
    messages: List[AIMessage] = Field(default_factory=list)
    
    # Metadata
    total_tokens: int = 0
    cost_usd: float = 0.0
    model_used: Optional[str] = None
    
    # Status
    status: ConversationStatus = ConversationStatus.ACTIVE
    
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None

class NotificationQueue(BaseModel):
    """Email/in-app notifications"""
    id: Optional[UUID] = None
    company_id: UUID
    
    # Notification details
    type: NotificationType
    title: str
    message: str
    data: Optional[Dict[str, Any]] = None
    
    # Delivery
    channels: List[str] = Field(default=["email"])  # 'email', 'push', 'in_app'
    email: Optional[str] = None
    
    # Status
    status: NotificationStatus = NotificationStatus.PENDING
    sent_at: Optional[datetime] = None
    read_at: Optional[datetime] = None
    attempts: int = 0
    last_error: Optional[str] = None
    
    created_at: Optional[datetime] = None


# =============================================================================
# LEGACY MODELS (from scraper - backward compatibility)
# =============================================================================

class Authority(BaseModel):
    """Legacy authority model for backward compatibility"""
    id: Optional[UUID] = None
    name: str
    authority_type: Optional[str] = "Federal"
    organization_code: Optional[str] = None
    parent_path_code: Optional[str] = None
    parent_path_name: Optional[str] = None
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None


# =============================================================================
# API RESPONSE MODELS
# =============================================================================

class SamGovOpportunity(BaseModel):
    """SAM.gov API response validation model"""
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
    solicitationNumber: Optional[str] = None
    type: Optional[str] = None
    baseType: Optional[str] = None
    active: Optional[str] = None
    
    class Config:
        extra = "allow"  # Allow additional fields for raw_data


# =============================================================================
# HELPER MODELS
# =============================================================================

class MatchingResult(BaseModel):
    """Result of matching algorithm"""
    tender: Tender
    matches: List[TenderMatch]
    total_matches: int
    processing_time_ms: float

class SearchResult(BaseModel):
    """Search result with pagination"""
    tenders: List[Tender]
    total_count: int
    page: int
    per_page: int
    has_more: bool

class APIResponse(BaseModel):
    """Standard API response format"""
    success: bool
    data: Optional[Any] = None
    error: Optional[Dict[str, str]] = None
    meta: Optional[Dict[str, Any]] = None
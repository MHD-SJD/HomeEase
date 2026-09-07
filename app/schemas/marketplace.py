from typing import Optional, List
from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.models.marketplace import QuoteStatus


class MarketplaceRequestCreate(BaseModel):
    title: str
    description: str
    who_need: str  # e.g., Plumber, Carpenter, Cleaner
    location: str
    target_date: datetime
    target_time: str
    latitude: Optional[float] = 6.9271
    longitude: Optional[float] = 79.8612


class QuoteSubmit(BaseModel):
    proposed_price: float
    estimated_hours: int = 2
    proposal_terms: Optional[str] = None
    response_time_minutes: int = 15


class QuoteOut(BaseModel):
    id: str
    request_id: str
    provider_id: str
    provider_name: str
    proposed_price: float
    estimated_hours: int
    proposal_terms: Optional[str] = None
    response_time_minutes: int
    rating: float
    experience_years: int
    distance_km: float
    status: QuoteStatus
    created_at: datetime
    rank_score: Optional[float] = None

    model_config = ConfigDict(from_attributes=True)


class RankQuotesRequest(BaseModel):
    quotes: List[QuoteOut]
    weight_rating: float = 0.35
    weight_proximity: float = 0.25
    weight_price: float = 0.20
    weight_experience: float = 0.10
    weight_response_time: float = 0.10


class MarketplaceRequestOut(BaseModel):
    id: str
    customer_id: str
    title: str
    description: str
    who_need: str
    location: str
    target_date: datetime
    target_time: str
    status: str
    created_at: datetime
    quotes: List[QuoteOut] = []

    model_config = ConfigDict(from_attributes=True)

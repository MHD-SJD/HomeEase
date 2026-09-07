from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from app.core.database import get_db
from app.api.v1.endpoints.auth import get_current_user
from app.models.user import User
from app.models.marketplace import MarketplaceRequest, MarketplaceQuote, QuoteStatus
from app.schemas.marketplace import (
    MarketplaceRequestCreate,
    MarketplaceRequestOut,
    QuoteSubmit,
    QuoteOut,
    RankQuotesRequest,
)
from app.services.ai_ranking import rank_marketplace_quotes

router = APIRouter(prefix="/marketplace", tags=["Reverse Marketplace & AI Quote Ranker"])


@router.post("/requests", response_model=MarketplaceRequestOut)
async def create_marketplace_request(
    req_in: MarketplaceRequestCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Innovation 1: Customers post a service request with description, category, and target date.
    """
    req = MarketplaceRequest(
        customer_id=current_user.id,
        title=req_in.title,
        description=req_in.description,
        who_need=req_in.who_need,
        location=req_in.location,
        target_date=req_in.target_date,
        target_time=req_in.target_time,
        latitude=req_in.latitude or current_user.latitude,
        longitude=req_in.longitude or current_user.longitude,
    )
    db.add(req)
    await db.commit()
    await db.refresh(req)
    return req


@router.get("/requests", response_model=List[MarketplaceRequestOut])
async def list_marketplace_requests(
    db: AsyncSession = Depends(get_db),
):
    """
    Lists all open service requests for providers to review and submit quotes.
    """
    stmt = select(MarketplaceRequest).where(MarketplaceRequest.status == "OPEN").order_by(MarketplaceRequest.created_at.desc())
    res = await db.execute(stmt)
    return res.scalars().all()


@router.post("/requests/{request_id}/quote", response_model=QuoteOut)
async def submit_quote_for_request(
    request_id: str,
    quote_in: QuoteSubmit,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Eligible providers submit a private proposal/quote for a service request.
    """
    res = await db.execute(select(MarketplaceRequest).where(MarketplaceRequest.id == request_id))
    req = res.scalar_one_or_none()
    if not req:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Service request not found")

    quote = MarketplaceQuote(
        request_id=request_id,
        provider_id=current_user.id,
        provider_name=current_user.full_name,
        proposed_price=quote_in.proposed_price,
        estimated_hours=quote_in.estimated_hours,
        proposal_terms=quote_in.proposal_terms,
        response_time_minutes=quote_in.response_time_minutes,
        rating=5.0,  # From provider profile
        experience_years=3,
        distance_km=2.5,
        status=QuoteStatus.PENDING,
    )
    db.add(quote)
    await db.commit()
    await db.refresh(quote)
    return quote


@router.post("/rank-quotes", response_model=List[QuoteOut])
async def rank_submitted_quotes(rank_req: RankQuotesRequest):
    """
    Innovation 1 — AI/Heuristic Quote Ranking Algorithm Endpoint:
    Ranks quotes using formula:
    Rank Score = w1(Rating) + w2(Proximity) - w3(Price) + w4(Experience) - w5(Response Time)
    """
    ranked = rank_marketplace_quotes(
        quotes=rank_req.quotes,
        w1_rating=rank_req.weight_rating,
        w2_proximity=rank_req.weight_proximity,
        w3_price=rank_req.weight_price,
        w4_experience=rank_req.weight_experience,
        w5_response_time=rank_req.weight_response_time,
    )
    return ranked

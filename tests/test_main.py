import pytest
from httpx import AsyncClient, ASGITransport
from app.main import app


@pytest.mark.asyncio
async def test_root_endpoint():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        response = await ac.get("/")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "online"
    assert "HomeEase" in data["project"]


@pytest.mark.asyncio
async def test_health_endpoint():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        response = await ac.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "healthy"


@pytest.mark.asyncio
async def test_ai_quote_ranking_endpoint():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        quotes_payload = {
            "quotes": [
                {
                    "id": "q1",
                    "request_id": "r1",
                    "provider_id": "p1",
                    "provider_name": "Sanduni",
                    "proposed_price": 5000.0,
                    "estimated_hours": 2,
                    "response_time_minutes": 10,
                    "rating": 4.9,
                    "experience_years": 7,
                    "distance_km": 1.5,
                    "status": "PENDING",
                    "created_at": "2026-09-07T12:00:00Z"
                },
                {
                    "id": "q2",
                    "request_id": "r1",
                    "provider_id": "p2",
                    "provider_name": "Kamal",
                    "proposed_price": 3500.0,
                    "estimated_hours": 3,
                    "response_time_minutes": 30,
                    "rating": 4.5,
                    "experience_years": 3,
                    "distance_km": 5.0,
                    "status": "PENDING",
                    "created_at": "2026-09-07T12:00:00Z"
                }
            ],
            "weight_rating": 0.35,
            "weight_proximity": 0.25,
            "weight_price": 0.20,
            "weight_experience": 0.10,
            "weight_response_time": 0.10
        }
        response = await ac.post("/api/v1/marketplace/rank-quotes", json=quotes_payload)
    assert response.status_code == 200
    ranked = response.json()
    assert len(ranked) == 2
    assert "rank_score" in ranked[0]
    assert ranked[0]["rank_score"] >= ranked[1]["rank_score"]

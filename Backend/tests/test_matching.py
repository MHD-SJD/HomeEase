"""
Matching engine tests.
"""

import pytest
from unittest.mock import AsyncMock, Mock
from app.services.matching_engine import MatchingEngine


class TestMatchingEngine:
    """Test matching engine."""

    @pytest.mark.asyncio
    async def test_calculate_rating_score(self):
        """Test rating score calculation."""
        engine = MatchingEngine(None)

        # No ratings
        provider = Mock(rating_avg=0, rating_count=0)
        score = engine._calculate_rating_score(provider)
        assert score == 50.0

        # Perfect rating
        provider = Mock(rating_avg=5.0, rating_count=10)
        score = engine._calculate_rating_score(provider)
        assert score == 100.0

        # Average rating
        provider = Mock(rating_avg=3.5, rating_count=10)
        score = engine._calculate_rating_score(provider)
        assert score == 70.0

    def test_calculate_experience_score(self):
        """Test experience score calculation."""
        engine = MatchingEngine(None)

        # No experience
        provider = Mock(experience_years=0, jobs_completed=0)
        score = engine._calculate_experience_score(provider)
        assert score == 0.0

        # 5 years experience
        provider = Mock(experience_years=5, jobs_completed=30)
        score = engine._calculate_experience_score(provider)
        assert 20 < score < 30

        # 20+ years experience
        provider = Mock(experience_years=20, jobs_completed=100)
        score = engine._calculate_experience_score(provider)
        assert score >= 100.0

    def test_calculate_response_time_score(self):
        """Test response time score calculation."""
        engine = MatchingEngine(None)

        # No response time data
        provider = Mock(response_time_avg=None)
        score = engine._calculate_response_time_score(provider)
        assert score == 50.0

        # Fast response
        provider = Mock(response_time_avg=2)
        score = engine._calculate_response_time_score(provider)
        assert score == 100.0

        # Slow response
        provider = Mock(response_time_avg=30)
        score = engine._calculate_response_time_score(provider)
        assert 40 < score < 60

        # Very slow response
        provider = Mock(response_time_avg=60)
        score = engine._calculate_response_time_score(provider)
        assert score == 0.0

    def test_weights_sum(self):
        """Test weights sum to 1.0."""
        total = sum(MatchingEngine.WEIGHTS.values())
        assert total == 1.0
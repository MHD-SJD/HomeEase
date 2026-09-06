"""
Location service tests.
"""

import pytest
from app.services.location_service import LocationService


class TestLocationService:
    """Test location service."""

    def test_calculate_distance(self):
        """Test distance calculation."""
        # Colombo to Kandy (approx 115km)
        distance = LocationService.calculate_distance(
            6.9271, 79.8612,  # Colombo
            7.2906, 80.6337   # Kandy
        )
        assert 110 < distance < 120

        # Same point should be 0
        distance = LocationService.calculate_distance(
            6.9271, 79.8612,
            6.9271, 79.8612
        )
        assert distance == 0

    def test_is_within_radius(self):
        """Test radius check."""
        # Point within radius
        within = LocationService.is_within_radius(
            6.9271, 79.8612,  # Colombo
            6.9350, 79.8500,  # Near Colombo
            5  # 5km
        )
        assert within is True

        # Point outside radius
        outside = LocationService.is_within_radius(
            6.9271, 79.8612,  # Colombo
            7.2906, 80.6337,  # Kandy
            5  # 5km
        )
        assert outside is False

    def test_calculate_bounding_box(self):
        """Test bounding box calculation."""
        box = LocationService.calculate_bounding_box(6.9271, 79.8612, 10)
        assert box["lat_min"] < 6.9271 < box["lat_max"]
        assert box["lng_min"] < 79.8612 < box["lng_max"]

    def test_format_distance(self):
        """Test distance formatting."""
        assert LocationService.format_distance(0.5) == "500m"
        assert LocationService.format_distance(3.2) == "3.2km"
        assert LocationService.format_distance(15.7) == "16km"
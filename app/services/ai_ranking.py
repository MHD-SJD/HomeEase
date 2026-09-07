import math
from typing import List
from app.schemas.marketplace import QuoteOut


def calculate_haversine_distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """
    Calculate the great circle distance between two points in km using Haversine formula.
    """
    R = 6371.0  # Earth radius in kilometers
    dlat = math.radians(lat2 - lat1)
    dlon = math.radians(lon2 - lon1)
    a = (math.sin(dlat / 2) ** 2 +
         math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) * math.sin(dlon / 2) ** 2)
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    return R * c


def rank_marketplace_quotes(
    quotes: List[QuoteOut],
    w1_rating: float = 0.35,
    w2_proximity: float = 0.25,
    w3_price: float = 0.20,
    w4_experience: float = 0.10,
    w5_response_time: float = 0.10,
) -> List[QuoteOut]:
    """
    Ranks quotes using normalized min-max heuristic formula:
    Rank Score = w1(Rating) + w2(Proximity Score) - w3(Price Score) + w4(Experience Score) - w5(Response Time Score)
    """
    if not quotes:
        return []

    # Find min/max for normalization
    prices = [q.proposed_price for q in quotes]
    min_price, max_price = min(prices), max(prices)

    distances = [q.distance_km for q in quotes]
    min_dist, max_dist = min(distances), max(distances)

    exps = [q.experience_years for q in quotes]
    min_exp, max_exp = min(exps), max(exps)

    r_times = [q.response_time_minutes for q in quotes]
    min_rtime, max_rtime = min(r_times), max(r_times)

    ranked_quotes = []

    for quote in quotes:
        # Rating score (1-5 normalized to 0-1)
        score_rating = quote.rating / 5.0

        # Proximity score (closer = higher score)
        if max_dist == min_dist:
            score_proximity = 1.0
        else:
            score_proximity = 1.0 - ((quote.distance_km - min_dist) / (max_dist - min_dist))

        # Price score (lower price = lower penalty)
        if max_price == min_price:
            score_price = 0.5
        else:
            score_price = (quote.proposed_price - min_price) / (max_price - min_price)

        # Experience score (higher exp = higher score)
        if max_exp == min_exp:
            score_exp = 1.0
        else:
            score_exp = (quote.experience_years - min_exp) / (max_exp - min_exp)

        # Response time score (lower time = lower penalty)
        if max_rtime == min_rtime:
            score_rtime = 0.5
        else:
            score_rtime = (quote.response_time_minutes - min_rtime) / (max_rtime - min_rtime)

        # Formula:
        # Rank Score = w1*Rating + w2*Proximity - w3*Price + w4*Exp - w5*ResponseTime
        rank_score = (
            (w1_rating * score_rating) +
            (w2_proximity * score_proximity) -
            (w3_price * score_price) +
            (w4_experience * score_exp) -
            (w5_response_time * score_rtime)
        )

        quote_dict = quote.model_dump()
        quote_dict["rank_score"] = round(rank_score, 4)
        ranked_quotes.append(QuoteOut(**quote_dict))

    # Sort descending by rank score
    ranked_quotes.sort(key=lambda x: x.rank_score or 0.0, reverse=True)
    return ranked_quotes

import base64
from datetime import date

import pytest

from ai.estimate import (
    MAX_IMAGE_BYTES,
    Estimate,
    InvalidRequest,
    Nutrients,
    QuotaExceeded,
    estimate_nutrition,
    next_usage,
    parse_request,
)

PNG = base64.b64encode(b"\x89PNG fake image bytes").decode()


def fake_generate(req):
    assert req.image or req.text
    return Estimate(
        name="  Greek Yogurt ",
        serving_size="1 cup",
        calories=150,
        nutrients=Nutrients(protein_g=20, sodium_mg=-5, carbs_g=None, sugars_g=9999),
        source="label",
        confidence="high",
    )


def test_end_to_end_with_fake_model():
    out = estimate_nutrition({"image": PNG, "mime_type": "image/png", "text": "yogurt"}, fake_generate)
    assert out == {
        "name": "Greek Yogurt",
        "serving_size": "1 cup",
        "calories": 150,
        "nutrients": {"protein_g": 20, "sodium_mg": 0, "sugars_g": 2000},
        "source": "label",
        "confidence": "high",
    }


def test_text_only():
    req = parse_request({"text": "  two slices of pepperoni pizza  "})
    assert req.image is None and req.text == "two slices of pepperoni pizza"


@pytest.mark.parametrize(
    "data",
    [
        None,
        {},
        {"text": "   "},
        {"text": 5},
        {"image": "not base64!!"},
        {"image": PNG, "mime_type": "application/pdf"},
        {"image": base64.b64encode(b"x" * (MAX_IMAGE_BYTES + 1)).decode()},
    ],
)
def test_rejects_bad_requests(data):
    with pytest.raises(InvalidRequest):
        parse_request(data)


def test_quota():
    today = date(2026, 12, 5)
    usage = None
    for _ in range(3):
        usage = next_usage(usage, today, limit=3)
    assert usage == {"date": "2026-12-05", "count": 3}
    with pytest.raises(QuotaExceeded):
        next_usage(usage, today, limit=3)
    assert next_usage(usage, date(2026, 12, 6), limit=3)["count"] == 1  # resets daily

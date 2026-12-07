import base64
from datetime import date

import pytest

from ai.estimate import (
    MAX_IMAGE_BYTES,
    MAX_ITEMS,
    Estimate,
    InvalidRequest,
    Item,
    Nutrients,
    QuotaExceeded,
    Unreadable,
    estimate_nutrition,
    fake_generator,
    next_usage,
    parse_request,
    refunded_usage,
)

PNG = base64.b64encode(b"\x89PNG fake image bytes").decode()


def fake_generate(req):
    assert req.image or req.text
    return Estimate(
        name="  Greek Yogurt ",
        items=[
            Item(
                name=" Greek Yogurt",
                portion="1 cup ",
                calories=150,
                nutrients=Nutrients(protein_g=20, sodium_mg=-5, carbs_g=None, sugars_g=9999),
                note="  ",
            )
        ],
        source="label",
        confidence="high",
    )


def test_end_to_end_with_fake_model():
    out = estimate_nutrition({"image": PNG, "mime_type": "image/png", "text": "yogurt"}, fake_generate)
    assert out == {
        "name": "Greek Yogurt",
        "items": [
            {
                "name": "Greek Yogurt",
                "portion": "1 cup",
                "calories": 150,
                "nutrients": {"protein_g": 20, "sodium_mg": 0, "sugars_g": 2000},
            }
        ],
        "source": "label",
        "confidence": "high",
    }


def test_a_plate_keeps_each_food_and_its_note():
    out = estimate_nutrition({"image": PNG, "text": "ate about half the rice"}, fake_generator())
    assert [i["name"] for i in out["items"]] == ["Grilled chicken breast", "White rice", "Steamed broccoli"]
    rice = out["items"][1]
    assert rice["portion"] == "about 1/2 cup" and rice["note"] == "Halved, from your note"
    assert "note" not in out["items"][0]


def test_no_food_is_unreadable():
    with pytest.raises(Unreadable):
        estimate_nutrition({"image": PNG, "text": "unreadable"}, fake_generator())


def test_items_are_capped():
    many = Estimate(
        name="Buffet",
        items=[Item(name=f"Food {i}", calories=10, nutrients=Nutrients()) for i in range(MAX_ITEMS + 5)],
        source="estimate",
        confidence="low",
    )
    out = estimate_nutrition({"text": "buffet"}, lambda _: many)
    assert len(out["items"]) == MAX_ITEMS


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
    assert usage == {"date": "2026-12-05", "count": 3, "limit": 3}
    with pytest.raises(QuotaExceeded):
        next_usage(usage, today, limit=3)
    assert next_usage(usage, date(2026, 12, 6), limit=3)["count"] == 1  # resets daily


def test_refund_gives_back_one_scan_today_only():
    today = date(2026, 12, 5)
    usage = next_usage(next_usage(None, today, limit=3), today, limit=3)
    assert refunded_usage(usage, today) == {"date": "2026-12-05", "count": 1, "limit": 3}
    # A scan from yesterday is not refunded into today.
    assert refunded_usage(usage, date(2026, 12, 6)) is None
    assert refunded_usage(None, today) is None

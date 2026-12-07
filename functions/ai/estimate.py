"""Nutrition estimation with Gemini, called by the app via a callable function.

The Gemini key lives only in Secret Manager. The app sends a photo (a nutrition
label or a plate of food) and/or a text description; we return the same
canonical nutrient keys the dining data uses.

Request:  {"image": <base64>, "mime_type": "image/jpeg", "text": "optional hint"}
Response: {"name", "items": [{"name", "portion", "calories", "nutrients": {...}, "note"?}],
           "source", "confidence"}

A plate comes back as one item per food so the person can fix or drop each
portion; a nutrition label comes back as a single item for one serving.
"""

from __future__ import annotations

import base64
import binascii
from dataclasses import dataclass
from datetime import date
from typing import Any, Callable, Literal

from pydantic import BaseModel, Field

from dining.models import NUTRIENTS

MAX_IMAGE_BYTES = 5 * 1024 * 1024
MAX_TEXT_CHARS = 500
ALLOWED_MIME = {"image/jpeg", "image/png", "image/webp", "image/heic", "image/heif"}
MAX_CALORIES = 5000
MAX_ITEMS = 12

PROMPT = """You are a nutrition assistant for a college dining app.
If the image shows a nutrition facts label, transcribe it exactly for ONE serving
as a single item, with the label's serving size as its portion, and set
source="label". Otherwise list each distinct food shown or described as its own
item, estimate the portion visible (or a typical single portion) in everyday
units such as "about 5 oz" or "about 1/2 cup", give nutrition for that portion,
and set source="estimate". If the user's description changes a portion (for
example "ate half the rice"), apply it and say so briefly in that item's note.
If there is no food you can identify, return no items. Use 0 only when a
nutrient is truly absent; omit nutrients you cannot determine. Units: grams for
fat, carbs, fiber, sugars, protein; milligrams for cholesterol, sodium, calcium,
iron, potassium; micrograms for vitamin D. Set confidence to how sure you are."""


class Nutrients(BaseModel):
    fat_g: float | None = None
    saturated_fat_g: float | None = None
    trans_fat_g: float | None = None
    cholesterol_mg: float | None = None
    sodium_mg: float | None = None
    carbs_g: float | None = None
    fiber_g: float | None = None
    sugars_g: float | None = None
    added_sugars_g: float | None = None
    protein_g: float | None = None
    calcium_mg: float | None = None
    iron_mg: float | None = None
    potassium_mg: float | None = None
    vitamin_d_mcg: float | None = None


class Item(BaseModel):
    name: str = Field(description="Short food name, e.g. 'Grilled chicken breast'")
    portion: str | None = Field(default=None, description="e.g. 'about 5 oz' or '1 cup (227g)'")
    calories: float
    nutrients: Nutrients
    note: str | None = Field(default=None, description="Why the portion differs from the photo, if it does")


class Estimate(BaseModel):
    name: str = Field(description="Short name for the whole meal, e.g. 'Chicken, rice and broccoli'")
    items: list[Item]
    source: Literal["label", "estimate"]
    confidence: Literal["high", "medium", "low"]


assert set(Nutrients.model_fields) == set(NUTRIENTS), "Nutrients schema must match dining.models.NUTRIENTS"


class InvalidRequest(ValueError):
    pass


class QuotaExceeded(Exception):
    pass


class Unreadable(Exception):
    """The model found no food to estimate. The scan is given back."""


@dataclass
class EstimateRequest:
    image: bytes | None
    mime_type: str | None
    text: str | None


def parse_request(data: Any) -> EstimateRequest:
    if not isinstance(data, dict):
        raise InvalidRequest("expected an object")
    text = data.get("text")
    if text is not None:
        if not isinstance(text, str):
            raise InvalidRequest("text must be a string")
        text = text.strip()[:MAX_TEXT_CHARS] or None

    image = None
    mime = None
    if data.get("image") is not None:
        mime = data.get("mime_type", "image/jpeg")
        if mime not in ALLOWED_MIME:
            raise InvalidRequest(f"unsupported image type {mime!r}")
        try:
            image = base64.b64decode(data["image"], validate=True)
        except (binascii.Error, TypeError) as e:
            raise InvalidRequest("image must be base64") from e
        if not image:
            raise InvalidRequest("image is empty")
        if len(image) > MAX_IMAGE_BYTES:
            raise InvalidRequest("image is larger than 5 MB")

    if image is None and text is None:
        raise InvalidRequest("send an image, a text description, or both")
    return EstimateRequest(image=image, mime_type=mime, text=text)


def _count_today(current: dict[str, Any] | None, today: date) -> int:
    return current.get("count", 0) if current and current.get("date") == today.isoformat() else 0


def next_usage(current: dict[str, Any] | None, today: date, limit: int) -> dict[str, Any]:
    """Quota bookkeeping: returns the updated usage doc or raises QuotaExceeded.

    The limit is stored too, so the app can say how many scans are left."""
    count = _count_today(current, today)
    if count >= limit:
        raise QuotaExceeded(f"daily limit of {limit} estimates reached")
    return {"date": today.isoformat(), "count": count + 1, "limit": limit}


def refunded_usage(current: dict[str, Any] | None, today: date) -> dict[str, Any] | None:
    """Gives back one scan that produced nothing; None when there's nothing to give back
    (a new day started in between)."""
    count = _count_today(current, today)
    if count <= 0:
        return None
    return {**(current or {}), "count": count - 1}


def normalize(estimate: Estimate) -> dict[str, Any]:
    def clean(v: float | None, cap: float) -> float | None:
        if v is None:
            return None
        return round(min(max(float(v), 0.0), cap), 2)

    def text(v: str | None, cap: int) -> str | None:
        return (v or "").strip()[:cap] or None

    items = []
    for item in estimate.items[:MAX_ITEMS]:
        nutrients = {k: clean(v, 2000) for k, v in item.nutrients.model_dump().items()}
        item_out: dict[str, Any] = {
            "name": text(item.name, 100) or "Food",
            "portion": text(item.portion, 60),
            "calories": clean(item.calories, MAX_CALORIES),
            "nutrients": {k: v for k, v in nutrients.items() if v is not None},
        }
        if note := text(item.note, 120):
            item_out["note"] = note
        items.append(item_out)
    if not items:
        raise Unreadable("no food found")
    return {
        "name": text(estimate.name, 100) or items[0]["name"],
        "items": items,
        "source": estimate.source,
        "confidence": estimate.confidence,
    }


GenerateFn = Callable[[EstimateRequest], Estimate]


def gemini_generator(api_key: str, model: str) -> GenerateFn:
    from google import genai
    from google.genai import types

    client = genai.Client(api_key=api_key)

    def generate(req: EstimateRequest) -> Estimate:
        parts: list[Any] = []
        if req.image is not None:
            parts.append(types.Part.from_bytes(data=req.image, mime_type=req.mime_type))
        parts.append(PROMPT + (f"\n\nUser's description: {req.text}" if req.text else ""))
        resp = client.models.generate_content(
            model=model,
            contents=parts,
            config=types.GenerateContentConfig(
                response_mime_type="application/json",
                response_schema=Estimate,
                temperature=0,
                max_output_tokens=1024,
            ),
        )
        if resp.parsed is None:
            raise RuntimeError("model returned no structured output")
        return resp.parsed

    return generate


def fake_generator() -> GenerateFn:
    """A canned plate for the local emulator, so the app can be exercised without
    calling Gemini. A description containing "unreadable" finds no food, and
    "fail" makes the model call fail."""

    def generate(req: EstimateRequest) -> Estimate:
        hint = (req.text or "").lower()
        if "fail" in hint:
            raise RuntimeError("fake model failure")
        if "unreadable" in hint:
            return Estimate(name="Nothing", items=[], source="estimate", confidence="low")
        half = "half" in hint and "rice" in hint
        return Estimate(
            name="Chicken, rice and broccoli",
            items=[
                Item(name="Grilled chicken breast", portion="about 5 oz", calories=230,
                     nutrients=Nutrients(protein_g=43, carbs_g=0, fat_g=5, sodium_mg=110)),
                Item(name="White rice", portion="about 1/2 cup" if half else "about 1 cup",
                     calories=110 if half else 220,
                     nutrients=Nutrients(protein_g=2, carbs_g=24 if half else 48, fat_g=0.5 if half else 1),
                     note="Halved, from your note" if half else None),
                Item(name="Steamed broccoli", portion="about 1 cup", calories=30,
                     nutrients=Nutrients(protein_g=3, carbs_g=5, fat_g=0.5, fiber_g=2.5)),
            ],
            source="estimate",
            confidence="medium",
        )

    return generate


def estimate_nutrition(data: Any, generate: GenerateFn) -> dict[str, Any]:
    return normalize(generate(parse_request(data)))

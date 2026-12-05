"""Nutrition estimation with Gemini, called by the app via a callable function.

The Gemini key lives only in Secret Manager. The app sends a photo (a nutrition
label or a plate of food) and/or a text description; we return the same
canonical nutrient keys the dining data uses.

Request:  {"image": <base64>, "mime_type": "image/jpeg", "text": "optional hint"}
Response: {"name", "serving_size", "calories", "nutrients": {...}, "source", "confidence"}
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

PROMPT = """You are a nutrition assistant for a college dining app.
If the image shows a nutrition facts label, transcribe it exactly for ONE serving
and set source="label". Otherwise estimate nutrition for the food shown or
described, for the portion visible (or a typical single portion), and set
source="estimate". Use 0 only when a nutrient is truly absent; omit nutrients
you cannot determine. Units: grams for fat, carbs, fiber, sugars, protein;
milligrams for cholesterol, sodium, calcium, iron, potassium; micrograms for
vitamin D. Set confidence to how sure you are."""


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


class Estimate(BaseModel):
    name: str = Field(description="Short food name, e.g. 'Greek yogurt'")
    serving_size: str | None = Field(default=None, description="e.g. '1 cup (227g)'")
    calories: float
    nutrients: Nutrients
    source: Literal["label", "estimate"]
    confidence: Literal["high", "medium", "low"]


assert set(Nutrients.model_fields) == set(NUTRIENTS), "Nutrients schema must match dining.models.NUTRIENTS"


class InvalidRequest(ValueError):
    pass


class QuotaExceeded(Exception):
    pass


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


def next_usage(current: dict[str, Any] | None, today: date, limit: int) -> dict[str, Any]:
    """Quota bookkeeping: returns the updated usage doc or raises QuotaExceeded."""
    count = current.get("count", 0) if current and current.get("date") == today.isoformat() else 0
    if count >= limit:
        raise QuotaExceeded(f"daily limit of {limit} estimates reached")
    return {"date": today.isoformat(), "count": count + 1}


def normalize(estimate: Estimate) -> dict[str, Any]:
    def clean(v: float | None, cap: float) -> float | None:
        if v is None:
            return None
        return round(min(max(float(v), 0.0), cap), 2)

    nutrients = {k: clean(v, 2000) for k, v in estimate.nutrients.model_dump().items()}
    return {
        "name": estimate.name.strip()[:100] or "Food",
        "serving_size": (estimate.serving_size or "").strip()[:60] or None,
        "calories": clean(estimate.calories, MAX_CALORIES),
        "nutrients": {k: v for k, v in nutrients.items() if v is not None},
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


def estimate_nutrition(data: Any, generate: GenerateFn) -> dict[str, Any]:
    return normalize(generate(parse_request(data)))

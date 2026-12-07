"""Typed data models for scraped dining data."""

from __future__ import annotations

import hashlib
import json
from dataclasses import asdict, dataclass, field
from datetime import date, datetime


@dataclass(frozen=True)
class Location:
    slug: str
    name: str
    venue: str
    url: str
    # "menu": has a dining.unc.edu menu page. "external": links off-site (e.g. a chain).
    kind: str = "menu"


@dataclass
class MenuItem:
    recipe_id: str
    name: str
    allergens: list[str] = field(default_factory=list)
    tags: list[str] = field(default_factory=list)


@dataclass
class Station:
    name: str
    items: list[MenuItem] = field(default_factory=list)


@dataclass
class Meal:
    name: str
    starts_at: datetime | None
    ends_at: datetime | None
    stations: list[Station] = field(default_factory=list)


@dataclass
class MenuPage:
    slug: str
    date: date
    name: str
    venue: str
    meals: list[Meal] = field(default_factory=list)

    @property
    def closed(self) -> bool:
        return not self.meals

    @property
    def recipe_ids(self) -> set[str]:
        return {i.recipe_id for m in self.meals for s in m.stations for i in s.items}

    @property
    def content_hash(self) -> str:
        """Fingerprint of everything we store, so unchanged pages can be skipped."""
        payload = {
            "name": self.name,
            "venue": self.venue,
            "meals": [
                {
                    "name": m.name,
                    "starts_at": m.starts_at.isoformat() if m.starts_at else None,
                    "ends_at": m.ends_at.isoformat() if m.ends_at else None,
                    "stations": [
                        {"name": s.name, "items": [asdict(i) for i in s.items]}
                        for s in m.stations
                    ],
                }
                for m in self.meals
            ],
        }
        blob = json.dumps(payload, sort_keys=True, separators=(",", ":"))
        return hashlib.sha256(blob.encode()).hexdigest()


# Canonical nutrient keys and units. Every nutrition map uses exactly these keys.
NUTRIENTS: dict[str, tuple[str, str]] = {
    # key: (label on the UNC nutrition table, canonical unit)
    "fat_g": ("total fat", "g"),
    "saturated_fat_g": ("saturated fat", "g"),
    "trans_fat_g": ("trans fat", "g"),
    "cholesterol_mg": ("cholesterol", "mg"),
    "sodium_mg": ("sodium", "mg"),
    "carbs_g": ("total carbohydrate", "g"),
    "fiber_g": ("dietary fiber", "g"),
    "sugars_g": ("sugars", "g"),
    "added_sugars_g": ("added sugar", "g"),
    "protein_g": ("protein", "g"),
    "calcium_mg": ("calcium", "mg"),
    "iron_mg": ("iron", "mg"),
    "potassium_mg": ("potassium", "mg"),
    "vitamin_d_mcg": ("vitamin d", "mcg"),
}


@dataclass
class Recipe:
    recipe_id: str
    name: str
    serving_size: str | None
    calories: float | None
    nutrients: dict[str, float] = field(default_factory=dict)
    ingredients: str | None = None


@dataclass
class HoursPeriod:
    name: str
    starts_at: datetime
    ends_at: datetime


@dataclass
class HoursEntry:
    venue: str
    name: str
    slug: str | None
    url: str
    periods: list[HoursPeriod] = field(default_factory=list)

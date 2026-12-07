"""In-memory Store, used by tests and `python -m dining.cli sync --dry-run`."""

from __future__ import annotations

from datetime import date, datetime
from typing import Any, Iterable

from .models import HoursEntry, Location
from .store import hours_doc


class MemoryStore:
    def __init__(self) -> None:
        self.locations: dict[str, dict[str, Any]] = {}
        self.hours: dict[str, dict[str, Any]] = {}
        self.menus: dict[tuple[str, date], dict[str, Any]] = {}
        self.recipes: dict[str, dict[str, Any]] = {}
        self.static_menus: dict[str, dict[str, Any]] = {}
        self.runs: list[dict[str, Any]] = []
        self.writes = 0

    def upsert_locations(self, locations: list[Location], now: datetime) -> None:
        current = {loc.slug for loc in locations}
        for slug, doc in self.locations.items():
            if slug not in current:
                doc["active"] = False
        for loc in locations:
            self.locations[loc.slug] = {"name": loc.name, "venue": loc.venue, "url": loc.url, "kind": loc.kind, "active": True}

    def load_locations(self) -> list[Location]:
        return [
            Location(slug=s, name=d["name"], venue=d["venue"], url=d["url"], kind=d["kind"])
            for s, d in self.locations.items()
            if d.get("active")
        ]

    def put_hours(self, day: date, entries: list[HoursEntry], now: datetime) -> None:
        self.hours[day.isoformat()] = hours_doc(day, entries, now)

    def menu_hashes(self, keys: Iterable[tuple[str, date]]) -> dict[tuple[str, date], str]:
        return {k: self.menus[k]["content_hash"] for k in keys if k in self.menus}

    def put_menus(self, docs: dict[tuple[str, date], dict[str, Any]]) -> None:
        self.menus.update(docs)
        self.writes += len(docs)

    def fresh_recipe_ids(self, ids: Iterable[str], fetched_after: datetime) -> set[str]:
        return {i for i in ids if (self.recipes.get(i) or {}).get("fetched_at") and self.recipes[i]["fetched_at"] >= fetched_after}

    def get_recipes(self, ids: Iterable[str]) -> dict[str, dict[str, Any]]:
        return {i: dict(self.recipes[i]) for i in ids if i in self.recipes}

    def put_recipes(self, docs: dict[str, dict[str, Any]]) -> None:
        for rid, doc in docs.items():
            self.recipes[rid] = {**self.recipes.get(rid, {}), **doc}
        self.writes += len(docs)

    def static_menu_hashes(self) -> dict[str, str]:
        return {s: d["content_hash"] for s, d in self.static_menus.items()}

    def put_static_menu(self, slug: str, doc: dict[str, Any]) -> None:
        self.static_menus[slug] = doc

    def put_run(self, report: dict[str, Any]) -> None:
        self.runs.append(report)

    def delete_before(self, day: date) -> int:
        old = [k for k in self.menus if k[1] < day]
        for k in old:
            del self.menus[k]
        old_hours = [k for k in self.hours if k < day.isoformat()]
        for k in old_hours:
            del self.hours[k]
        return len(old) + len(old_hours)

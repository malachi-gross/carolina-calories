"""Persistence for dining data.

`Store` is the interface the sync depends on; `FirestoreStore` is the real
implementation. Tests use an in-memory implementation of the same protocol.

Firestore layout (all public collections are read-only to clients):

    locations/{slug}            registry of dining locations
    hours/{yyyy-mm-dd}          open periods for every location that day
    menus/{slug}_{yyyy-mm-dd}   one location's menu for one day, items summarized
    recipes/{recipe_id}         full nutrition, allergens, tags, ingredients
    static_menus/{slug}         hand-maintained chain menus (Chick-fil-A, ...)
    sync_runs/{auto-id}         one report per sync run, for monitoring
"""

from __future__ import annotations

import re
from datetime import date, datetime, time, timedelta
from typing import Any, Iterable, Protocol

from google.cloud.firestore_v1.base_query import FieldFilter

from .config import TZ
from .models import HoursEntry, Location, MenuItem, MenuPage, Recipe


def menu_doc_id(slug: str, day: date) -> str:
    return f"{slug}_{day.isoformat()}"


def search_terms(name: str) -> list[str]:
    """Word prefixes for type-ahead search via `array-contains`."""
    terms: set[str] = set()
    for word in re.findall(r"[a-z0-9]+", name.lower()):
        for end in range(2, min(len(word), 15) + 1):
            terms.add(word[:end])
    return sorted(terms)


def recipe_doc(recipe: Recipe | None, item: MenuItem, source: str, now: datetime) -> dict[str, Any]:
    doc: dict[str, Any] = {
        "name": item.name,
        "source": source,
        "allergens": item.allergens,
        "tags": item.tags,
        "search": search_terms(item.name),
        "seen_at": now,
    }
    if recipe is not None:
        doc.update(
            serving_size=recipe.serving_size,
            calories=recipe.calories,
            nutrients=recipe.nutrients,
            ingredients=recipe.ingredients,
            fetched_at=now,
        )
    return doc


def item_summary(item: MenuItem, recipe: dict[str, Any] | None) -> dict[str, Any]:
    nutrients = (recipe or {}).get("nutrients") or {}
    return {
        "id": item.recipe_id,
        "name": item.name,
        "allergens": item.allergens,
        "tags": item.tags,
        "serving_size": (recipe or {}).get("serving_size"),
        "calories": (recipe or {}).get("calories"),
        "protein_g": nutrients.get("protein_g"),
        "carbs_g": nutrients.get("carbs_g"),
        "fat_g": nutrients.get("fat_g"),
    }


def menu_doc(page: MenuPage, recipes: dict[str, dict[str, Any]], now: datetime) -> dict[str, Any]:
    return {
        "location": page.slug,
        "location_name": page.name,
        "venue": page.venue,
        "date": page.date.isoformat(),
        "closed": page.closed,
        "meals": [
            {
                "name": m.name,
                "starts_at": m.starts_at,
                "ends_at": m.ends_at,
                "stations": [
                    {"name": s.name, "items": [item_summary(i, recipes.get(i.recipe_id)) for i in s.items]}
                    for s in m.stations
                ],
            }
            for m in page.meals
        ],
        "content_hash": page.content_hash,
        "synced_at": now,
    }


def hours_doc(day: date, entries: list[HoursEntry], now: datetime) -> dict[str, Any]:
    return {
        "date": day.isoformat(),
        "locations": [
            {
                "slug": e.slug,
                "name": e.name,
                "venue": e.venue,
                "url": e.url,
                "periods": [{"name": p.name, "starts_at": p.starts_at, "ends_at": p.ends_at} for p in e.periods],
            }
            for e in entries
        ],
        "synced_at": now,
    }


class Store(Protocol):
    def upsert_locations(self, locations: list[Location], now: datetime) -> None: ...
    def load_locations(self) -> list[Location]: ...
    def put_hours(self, day: date, entries: list[HoursEntry], now: datetime) -> None: ...
    def menu_hashes(self, keys: Iterable[tuple[str, date]]) -> dict[tuple[str, date], str]: ...
    def put_menus(self, docs: dict[tuple[str, date], dict[str, Any]]) -> None: ...
    def fresh_recipe_ids(self, ids: Iterable[str], fetched_after: datetime) -> set[str]: ...
    def get_recipes(self, ids: Iterable[str]) -> dict[str, dict[str, Any]]: ...
    def put_recipes(self, docs: dict[str, dict[str, Any]]) -> None: ...
    def static_menu_hashes(self) -> dict[str, str]: ...
    def put_static_menu(self, slug: str, doc: dict[str, Any]) -> None: ...
    def put_run(self, report: dict[str, Any]) -> None: ...
    def delete_before(self, day: date) -> int: ...


class FirestoreStore:
    _BATCH = 400

    def __init__(self, db):
        self.db = db

    # -- helpers --------------------------------------------------------------

    def _write_all(self, collection: str, docs: dict[str, dict[str, Any]], merge: bool = False) -> None:
        items = list(docs.items())
        for start in range(0, len(items), self._BATCH):
            batch = self.db.batch()
            for doc_id, data in items[start : start + self._BATCH]:
                batch.set(self.db.collection(collection).document(doc_id), data, merge=merge)
            batch.commit()

    def _get_all(self, collection: str, ids: Iterable[str], fields: list[str] | None = None):
        refs = [self.db.collection(collection).document(i) for i in dict.fromkeys(ids)]
        for start in range(0, len(refs), 300):
            yield from self.db.get_all(refs[start : start + 300], field_paths=fields)

    # -- Store ----------------------------------------------------------------

    def upsert_locations(self, locations: list[Location], now: datetime) -> None:
        current = {loc.slug for loc in locations}
        docs = {
            loc.slug: {"name": loc.name, "venue": loc.venue, "url": loc.url, "kind": loc.kind, "active": True, "updated_at": now}
            for loc in locations
        }
        for snap in self.db.collection("locations").where(filter=FieldFilter("active", "==", True)).stream():
            if snap.id not in current:
                docs[snap.id] = {"active": False, "updated_at": now}
        self._write_all("locations", docs, merge=True)

    def load_locations(self) -> list[Location]:
        out = []
        for snap in self.db.collection("locations").where(filter=FieldFilter("active", "==", True)).stream():
            d = snap.to_dict()
            out.append(Location(slug=snap.id, name=d["name"], venue=d.get("venue", ""), url=d.get("url", ""), kind=d.get("kind", "menu")))
        return out

    def put_hours(self, day: date, entries: list[HoursEntry], now: datetime) -> None:
        self.db.collection("hours").document(day.isoformat()).set(hours_doc(day, entries, now))

    def menu_hashes(self, keys: Iterable[tuple[str, date]]) -> dict[tuple[str, date], str]:
        keys = list(keys)
        by_id = {menu_doc_id(s, d): (s, d) for s, d in keys}
        out = {}
        for snap in self._get_all("menus", by_id, ["content_hash"]):
            if snap.exists:
                out[by_id[snap.id]] = snap.get("content_hash")
        return out

    def put_menus(self, docs: dict[tuple[str, date], dict[str, Any]]) -> None:
        self._write_all("menus", {menu_doc_id(s, d): doc for (s, d), doc in docs.items()})

    def fresh_recipe_ids(self, ids: Iterable[str], fetched_after: datetime) -> set[str]:
        fresh = set()
        for snap in self._get_all("recipes", ids, ["fetched_at"]):
            if snap.exists:
                fetched = (snap.to_dict() or {}).get("fetched_at")
                if fetched and fetched >= fetched_after:
                    fresh.add(snap.id)
        return fresh

    def get_recipes(self, ids: Iterable[str]) -> dict[str, dict[str, Any]]:
        return {s.id: s.to_dict() for s in self._get_all("recipes", ids) if s.exists}

    def put_recipes(self, docs: dict[str, dict[str, Any]]) -> None:
        # merge=True so a failed nutrition fetch never erases previously stored nutrition.
        self._write_all("recipes", docs, merge=True)

    def static_menu_hashes(self) -> dict[str, str]:
        return {s.id: s.get("content_hash") for s in self.db.collection("static_menus").select(["content_hash"]).stream()}

    def put_static_menu(self, slug: str, doc: dict[str, Any]) -> None:
        self.db.collection("static_menus").document(slug).set(doc)

    def put_run(self, report: dict[str, Any]) -> None:
        self.db.collection("sync_runs").add(report)

    def delete_before(self, day: date) -> int:
        cutoff = day.isoformat()
        deleted = 0
        for collection, field in (("menus", "date"), ("hours", "date")):
            while True:
                snaps = list(self.db.collection(collection).where(filter=FieldFilter(field, "<", cutoff)).limit(self._BATCH).stream())
                if not snaps:
                    break
                batch = self.db.batch()
                for s in snaps:
                    batch.delete(s.reference)
                batch.commit()
                deleted += len(snaps)
        old_runs = datetime.combine(day, time.min, TZ) - timedelta(days=30)
        for s in self.db.collection("sync_runs").where(filter=FieldFilter("started_at", "<", old_runs)).limit(self._BATCH).stream():
            s.reference.delete()
        return deleted

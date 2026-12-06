"""Sync orchestration: dining.unc.edu -> Store.

One run, strictly sequential and rate-limited (see client.py):

  1. Refresh the location registry from /locations/.
  2. For each day, today first:
       a. fetch hours, which say which locations are open;
       b. fetch menu pages for open locations only;
       c. for pages whose content changed, fetch nutrition for recipes we have
          never seen (or that are older than RECIPE_TTL_DAYS);
       d. write that day's changed menus.
  3. Publish static chain menus and write a run report.

If the site rate-limits us or the time budget runs out, the run stops, keeps
everything written so far, and marks menus that are missing nutrition as
partial. Partial menus are always reprocessed by the next run, so the recipe
cache fills in over a few runs and steady-state runs fetch very little.
"""

from __future__ import annotations

import logging
import time
from dataclasses import asdict, dataclass, field
from datetime import date, datetime, timedelta
from typing import Any

from . import config
from .client import DiningClient, Halt
from .models import HoursEntry, Location, MenuItem, MenuPage
from .parse import ParseError, parse_hours, parse_locations_index, parse_menu_page, parse_recipe, slugify
from .static_menus import sync_static_menus
from .store import Store, menu_doc, recipe_doc

log = logging.getLogger(__name__)

PARTIAL_SUFFIX = ":partial"


@dataclass
class SyncReport:
    started_at: datetime
    dates: list[str]
    locations: int = 0
    pages_fetched: int = 0
    pages_closed: int = 0
    menus_written: int = 0
    menus_partial: int = 0
    recipes_fetched: int = 0
    static_menus_written: int = 0
    requests: int = 0
    halted: str | None = None
    duration_s: float = 0.0
    warnings: list[str] = field(default_factory=list)
    errors: list[str] = field(default_factory=list)

    @property
    def ok(self) -> bool:
        return not self.errors

    def to_dict(self) -> dict[str, Any]:
        d = asdict(self)
        d["warnings"] = self.warnings[:50]
        d["errors"] = self.errors[:50]
        d["warning_count"] = len(self.warnings)
        d["ok"] = self.ok
        return d


def run_sync(
    client: DiningClient,
    store: Store,
    *,
    today: date,
    lookahead_days: int,
    now: datetime | None = None,
    force: bool = False,
) -> SyncReport:
    now = now or datetime.now(config.TZ)
    t0 = time.monotonic()
    days = [today + timedelta(days=i) for i in range(lookahead_days + 1)]
    report = SyncReport(started_at=now, dates=[d.isoformat() for d in days])

    try:
        locations = _sync_locations(client, store, now, report)
        report.locations = sum(1 for loc in locations if loc.kind == "menu")
        for day in days:
            _sync_day(client, store, day, today, locations, now, force, report)
    except Halt as h:
        report.halted = str(h)
        report.warnings.append(f"stopped early: {h}")

    try:
        report.static_menus_written = sync_static_menus(store, now)
    except Exception as e:  # noqa: BLE001 - static menus must never block the sync
        report.errors.append(f"static menus: {e}")

    report.requests = client.request_count
    report.duration_s = round(time.monotonic() - t0, 1)
    store.put_run(report.to_dict())
    (log.info if report.ok else log.error)("sync finished", extra={"json_fields": report.to_dict()})
    return report


def _sync_locations(client: DiningClient, store: Store, now: datetime, report: SyncReport) -> list[Location]:
    try:
        locations = parse_locations_index(client.locations_index())
    except Halt:
        raise
    except Exception as e:  # noqa: BLE001
        report.errors.append(f"locations index: {e}; using stored registry")
        return store.load_locations()
    store.upsert_locations(locations, now)
    return locations


def resolve_hours_slugs(entries: list[HoursEntry], locations: list[Location]) -> list[str]:
    """A slug for every hours row. Rows for chains have no menu link, so they
    are matched to the locations index by building and name; several names
    repeat across buildings (Mediterranean Deli, Bandido's, Grab & Go), so
    the name alone is only a fallback."""
    def key(venue: str, name: str) -> tuple[str, str]:
        return venue.strip().lower(), name.strip().lower()

    by_place = {key(loc.venue, loc.name): loc.slug for loc in locations}
    by_name: dict[str, str] = {}
    for loc in locations:
        by_name.setdefault(loc.name.strip().lower(), loc.slug)
    return [
        e.slug or by_place.get(key(e.venue, e.name)) or by_name.get(e.name.strip().lower()) or slugify(e.name)
        for e in entries
    ]


def _open_slugs(
    client: DiningClient, store: Store, day: date, locations: list[Location], now: datetime, report: SyncReport
) -> set[str] | None:
    """Slugs with open periods on `day`, or None if hours are unavailable (fetch all)."""
    try:
        entries = parse_hours(client.hours(day))
    except Halt:
        raise
    except Exception as e:  # noqa: BLE001
        report.warnings.append(f"hours {day}: {e}")
        return None
    for e, slug in zip(entries, resolve_hours_slugs(entries, locations), strict=True):
        e.slug = slug
    store.put_hours(day, entries, now)
    return {e.slug for e in entries if e.periods}


def _sync_day(
    client: DiningClient,
    store: Store,
    day: date,
    today: date,
    locations: list[Location],
    now: datetime,
    force: bool,
    report: SyncReport,
) -> None:
    menu_locations = [loc for loc in locations if loc.kind == "menu"]
    pages: dict[tuple[str, date], MenuPage] = {}
    halt: Halt | None = None

    try:
        open_slugs = _open_slugs(client, store, day, locations, now, report)
        for loc in menu_locations:
            key = (loc.slug, day)
            if open_slugs is not None and loc.slug not in open_slugs:
                # No hours that day: record it as closed without a request.
                pages[key] = MenuPage(slug=loc.slug, date=day, name=loc.name, venue=loc.venue)
                report.pages_closed += 1
                continue
            try:
                pages[key] = parse_menu_page(client.location_page(loc.slug, day, today), loc.slug, day)
                report.pages_fetched += 1
            except Halt:
                raise
            except ParseError as e:
                report.errors.append(f"parse {loc.slug} {day}: {e}")
            except Exception as e:  # noqa: BLE001
                report.warnings.append(f"fetch {loc.slug} {day}: {e}")
    except Halt as h:
        halt = h

    stored = store.menu_hashes(pages.keys())
    changed = {k: p for k, p in pages.items() if force or stored.get(k) != p.content_hash}

    items: dict[str, MenuItem] = {}
    for page in changed.values():
        for meal in page.meals:
            for station in meal.stations:
                for item in station.items:
                    items.setdefault(item.recipe_id, item)

    recipes, recipe_halt = _sync_recipes(client, store, items, now, force, report)
    halt = halt or recipe_halt

    docs = {}
    for key, page in changed.items():
        doc = menu_doc(page, recipes, now)
        if not all("fetched_at" in recipes.get(rid, {}) for rid in page.recipe_ids):
            doc["content_hash"] += PARTIAL_SUFFIX
            doc["complete"] = False
            report.menus_partial += 1
        else:
            doc["complete"] = True
        docs[key] = doc
    store.put_menus(docs)
    report.menus_written += len(docs)

    open_pages = [p for p in pages.values() if p.meals]
    if len(open_pages) >= 3 and not any(p.recipe_ids for p in open_pages):
        report.errors.append(f"{day}: {len(open_pages)} open pages had no items; dining.unc.edu markup may have changed")

    if halt:
        raise halt


def _sync_recipes(
    client: DiningClient,
    store: Store,
    items: dict[str, MenuItem],
    now: datetime,
    force: bool,
    report: SyncReport,
) -> tuple[dict[str, dict[str, Any]], Halt | None]:
    """Fetches nutrition for stale recipes. Returns all known recipe docs for `items`."""
    if not items:
        return {}, None
    cutoff = now - timedelta(days=config.RECIPE_TTL_DAYS)
    fresh = set() if force else store.fresh_recipe_ids(items, cutoff)

    new_docs: dict[str, dict[str, Any]] = {}
    halt: Halt | None = None
    for rid, item in items.items():
        if rid in fresh:
            continue
        try:
            recipe = parse_recipe(client.recipe(rid), rid)
            new_docs[rid] = recipe_doc(recipe, item, "unc", now)
            report.recipes_fetched += 1
        except Halt as h:
            halt = h
            break
        except ParseError as e:
            # The site has no nutrition for this item. Remember that so we don't
            # retry until the TTL expires.
            report.warnings.append(f"recipe {rid}: {e}")
            new_docs[rid] = {**recipe_doc(None, item, "unc", now), "fetched_at": now, "nutrition_unavailable": True}
        except Exception as e:  # noqa: BLE001
            report.warnings.append(f"recipe {rid}: {e}")
    store.put_recipes(new_docs)

    docs = store.get_recipes([rid for rid in items if rid not in new_docs])
    docs.update(new_docs)
    return docs, halt

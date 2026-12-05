"""Pure HTML parsers for dining.unc.edu. No network or Firestore access here.

Each parser takes raw text from the site and returns typed models. They raise
ParseError when the page is structurally unrecognizable (a site redesign),
which is distinct from a legitimately closed location.
"""

from __future__ import annotations

import json
import re
import unicodedata
from datetime import date, datetime, time, timedelta
from urllib.parse import urlparse

from bs4 import BeautifulSoup, Tag

from .config import TZ
from .models import (
    NUTRIENTS,
    HoursEntry,
    HoursPeriod,
    Location,
    Meal,
    MenuItem,
    MenuPage,
    Recipe,
    Station,
)


class ParseError(ValueError):
    """The page did not have the structure we expect."""


# Inline SVG icons are ~75% of every menu page and carry no data. Dropping them
# before parsing cuts parse time roughly 4x.
_SVG_RE = re.compile(r"<svg\b.*?</svg>", re.DOTALL | re.IGNORECASE)
_WS_RE = re.compile(r"\s+")
_MEAL_LABEL_RE = re.compile(
    r"^(?P<name>.+?)\s*\(\s*(?P<start>\d{1,2}(?::\d{2})?\s*[ap]m)\s*-\s*"
    r"(?P<end>\d{1,2}(?::\d{2})?\s*[ap]m)\s*\)\s*$",
    re.IGNORECASE,
)
_CLOCK_RE = re.compile(r"^(\d{1,2})(?::(\d{2}))?\s*([ap]m)$", re.IGNORECASE)
_AMOUNT_RE = re.compile(
    r"^(?P<label>[A-Za-z][A-Za-z ]*?)\s+<?\s*(?P<amount>\d+(?:\.\d+)?)\s*(?P<unit>mcg|mg|g)\b",
    re.IGNORECASE,
)
_UNIT_FACTOR = {"g": 1.0, "mg": 1e-3, "mcg": 1e-6}


def _soup(html: str) -> BeautifulSoup:
    return BeautifulSoup(_SVG_RE.sub("", html), "lxml")


def _text(el: Tag | None) -> str:
    return _WS_RE.sub(" ", el.get_text(" ", strip=True)).strip() if el else ""


def _slug_from_url(url: str) -> str | None:
    parts = [p for p in urlparse(url).path.split("/") if p]
    if len(parts) == 2 and parts[0] == "locations":
        return parts[1]
    return None


def slugify(name: str) -> str:
    ascii_name = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode()
    ascii_name = re.sub(r"['\u2019]", "", ascii_name)
    return re.sub(r"[^a-z0-9]+", "-", ascii_name.lower()).strip("-")


def _class_values(el: Tag, prefix: str) -> list[str]:
    out: list[str] = []
    for cls in el.get("class") or []:
        if cls.startswith(prefix):
            value = cls[len(prefix):].replace("_", "-").strip("-")
            if value and value not in out:
                out.append(value)
    return out


# ---------------------------------------------------------------------------
# Times
# ---------------------------------------------------------------------------

def parse_clock(value: str) -> time:
    m = _CLOCK_RE.match(value.strip())
    if not m:
        raise ParseError(f"unrecognized time {value!r}")
    hour, minute, meridiem = int(m.group(1)), int(m.group(2) or 0), m.group(3).lower()
    if not (1 <= hour <= 12 and 0 <= minute < 60):
        raise ParseError(f"unrecognized time {value!r}")
    hour = hour % 12 + (12 if meridiem == "pm" else 0)
    return time(hour, minute)


def parse_meal_label(label: str, day: date) -> tuple[str, datetime | None, datetime | None]:
    """'Brunch (11am-3pm)' -> ('Brunch', 11:00 ET, 15:00 ET). Handles past-midnight ends."""
    m = _MEAL_LABEL_RE.match(label)
    if not m:
        return label.strip(), None, None
    start = datetime.combine(day, parse_clock(m.group("start")), TZ)
    end = datetime.combine(day, parse_clock(m.group("end")), TZ)
    if end <= start:
        end += timedelta(days=1)
    return m.group("name").strip(), start, end


# ---------------------------------------------------------------------------
# Location menu page
# ---------------------------------------------------------------------------

def parse_menu_page(html: str, slug: str, day: date) -> MenuPage:
    soup = _soup(html)
    wrap = soup.select_one("#single-location-wrap")
    if wrap is None:
        raise ParseError(f"{slug}: no #single-location-wrap; page layout changed?")

    name = _text(soup.select_one("h1")) or slug.replace("-", " ").title()
    venue = _text(soup.select_one("h2.location-header-venue"))
    page = MenuPage(slug=slug, date=day, name=name, venue=venue)

    tabs = soup.select("#menu-tabs [role='tab']")
    if not tabs:
        # "X has no scheduled hours for <date>." The location is closed.
        if wrap.select_one(".null-data") is None:
            raise ParseError(f"{slug}: no meal tabs and no closed notice")
        return page

    for tab in tabs:
        label = _text(tab.select_one(".c-tabs-nav__link-inner") or tab)
        meal_name, starts_at, ends_at = parse_meal_label(label, day)
        panel_id = tab.get("aria-controls")
        panel = soup.find(id=panel_id) if panel_id else None
        if panel is None:
            raise ParseError(f"{slug}: tab {label!r} has no panel")
        page.meals.append(
            Meal(name=meal_name, starts_at=starts_at, ends_at=ends_at, stations=_parse_stations(panel))
        )
    return page


def _parse_stations(panel: Tag) -> list[Station]:
    stations: list[Station] = []
    for station_el in panel.select(".menu-station"):
        station = Station(name=_text(station_el.select_one(".toggle-menu-station-data")) or "Menu")
        seen: set[str] = set()
        for link in station_el.select("a[data-recipe]"):
            rid = (link.get("data-recipe") or "").strip()
            name = _text(link)
            if not rid or not name or rid in seen:
                continue
            seen.add(rid)
            station.items.append(
                MenuItem(
                    recipe_id=rid,
                    name=name,
                    allergens=_class_values(link, "allergen-has_"),
                    tags=_class_values(link, "prop-"),
                )
            )
        if station.items:
            stations.append(station)
    return stations


# ---------------------------------------------------------------------------
# Recipe nutrition (recipe.php)
# ---------------------------------------------------------------------------

_LABEL_TO_KEY = {label: (key, unit) for key, (label, unit) in NUTRIENTS.items()}


def parse_recipe(payload: str, recipe_id: str) -> Recipe:
    try:
        data = json.loads(payload)
    except json.JSONDecodeError as e:
        raise ParseError(f"recipe {recipe_id}: response is not JSON") from e
    if not data.get("success") or not data.get("html"):
        raise ParseError(f"recipe {recipe_id}: unsuccessful response")

    soup = _soup(data["html"])
    table = soup.select_one("table.nutrition-facts-table")
    if table is None:
        raise ParseError(f"recipe {recipe_id}: no nutrition table")

    serving = None
    head = table.select_one("thead th")
    if head:
        serving = re.sub(r"(?i)^amount per serving", "", _text(head)).strip() or None

    calories: float | None = None
    nutrients: dict[str, float] = {}
    for th in table.select("tbody th, tr th"):
        text = _text(th)
        if text.lower().startswith("calories"):
            m = re.search(r"(\d+(?:\.\d+)?)", text)
            calories = float(m.group(1)) if m else None
            continue
        m = _AMOUNT_RE.match(text)
        if not m:
            continue
        mapped = _LABEL_TO_KEY.get(m.group("label").strip().lower())
        if not mapped:
            continue
        key, unit = mapped
        amount = float(m.group("amount")) * _UNIT_FACTOR[m.group("unit").lower()] / _UNIT_FACTOR[unit]
        nutrients[key] = round(amount, 3)

    ingredients = None
    for p in soup.find_all("p"):
        text = _text(p)
        if text.lower().startswith("ingredients:"):
            ingredients = text.split(":", 1)[1].strip() or None
            break

    return Recipe(
        recipe_id=recipe_id,
        name=_text(soup.select_one("h2")),
        serving_size=serving,
        calories=calories,
        nutrients=nutrients,
        ingredients=ingredients,
    )


# ---------------------------------------------------------------------------
# Locations index (/locations/)
# ---------------------------------------------------------------------------

def parse_locations_index(html: str) -> list[Location]:
    soup = _soup(html)
    groups = soup.select("#location-list .venue-location-listing")
    if not groups:
        raise ParseError("locations index: no venue listings")

    found: dict[str, Location] = {}
    for group in groups:
        venue = _text(group.select_one(".venue-name"))
        for link in group.select(".location-list-location h3 a[href]"):
            name, url = _text(link), link["href"]
            slug = _slug_from_url(url)
            kind = "menu" if slug else "external"
            slug = slug or slugify(name)
            if slug and slug not in found:
                found[slug] = Location(slug=slug, name=name, venue=venue, url=url, kind=kind)
    return list(found.values())


# ---------------------------------------------------------------------------
# Hours (admin-ajax "what's open")
# ---------------------------------------------------------------------------

def parse_hours(html: str) -> list[HoursEntry]:
    soup = _soup(html)
    entries: list[HoursEntry] = []
    for group in soup.select(".location-group-wrap"):
        venue = _text(group.select_one(".location-venue-name"))
        for row in group.select("tr.location"):
            link = row.select_one("a.open-now-location-link")
            if link is None:
                continue
            url = link.get("href", "")
            entry = HoursEntry(
                venue=venue,
                name=_text(link),
                slug=_slug_from_url(url),
                url=url.split("?")[0],
            )
            for h in row.select(".hours-row[data-open][data-close]"):
                try:
                    start = datetime.fromtimestamp(int(h["data-open"]), TZ)
                    end = datetime.fromtimestamp(int(h["data-close"]), TZ)
                except (TypeError, ValueError):
                    continue
                entry.periods.append(HoursPeriod(name=h.get("data-name") or "Open", starts_at=start, ends_at=end))
            entries.append(entry)
    return entries

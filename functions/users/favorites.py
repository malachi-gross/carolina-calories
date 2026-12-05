"""Favorite alerts: "Your favorite waffles are at Chase tomorrow."

Favorites (users/{uid}/favorites/{id}) hold `name` and, for dining items,
`recipe_id`. A favorite matches a menu item by recipe id, or by normalized
name, since the same dish can carry different ids at different halls.
"""

from __future__ import annotations

import logging
import re
import unicodedata
from collections.abc import Callable, Iterable, Mapping
from dataclasses import dataclass, field
from typing import Any

from google.cloud.firestore_v1.base_query import FieldFilter

log = logging.getLogger(__name__)

# send(tokens, title, body, data) -> tokens that are no longer valid
Sender = Callable[[list[str], str, str, dict[str, str]], list[str]]


def name_key(name: str) -> str:
    text = re.sub(r"[™®©'’]", "", name)
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower()
    return " ".join(re.findall(r"[a-z0-9]+", text))


@dataclass
class Match:
    name: str
    places: list[tuple[str, str]] = field(default_factory=list)  # (location name, meal)

    @property
    def locations(self) -> list[str]:
        return list(dict.fromkeys(loc for loc, _ in self.places))


def find_matches(favorites: Iterable[Mapping[str, Any]], menus: Iterable[Mapping[str, Any]]) -> list[Match]:
    by_id: dict[str, Match] = {}
    by_key: dict[str, Match] = {}
    matches: list[Match] = []
    for fav in favorites:
        name = fav.get("name")
        if not isinstance(name, str) or not name.strip():
            continue
        m = Match(name=name.strip())
        matches.append(m)
        if fav.get("recipe_id"):
            by_id[str(fav["recipe_id"])] = m
        by_key.setdefault(name_key(name), m)

    for menu in menus:
        if menu.get("closed"):
            continue
        location = menu.get("location_name") or menu.get("location") or ""
        for meal in menu.get("meals") or []:
            for station in meal.get("stations") or []:
                for item in station.get("items") or []:
                    m = by_id.get(str(item.get("id"))) or by_key.get(name_key(item.get("name") or ""))
                    place = (location, meal.get("name") or "")
                    if m is not None and place not in m.places:
                        m.places.append(place)
    return [m for m in matches if m.places]


def _join(parts: list[str]) -> str:
    if len(parts) <= 1:
        return "".join(parts)
    return ", ".join(parts[:-1]) + " and " + parts[-1]


def compose(matches: list[Match]) -> tuple[str, str] | None:
    if not matches:
        return None
    if len(matches) == 1:
        m = matches[0]
        if len(m.locations) == 1:
            meals = _join(list(dict.fromkeys(meal for _, meal in m.places if meal)))
            return f"{m.name} is on tomorrow", f"{m.locations[0]}" + (f" · {meals}" if meals else "")
        return f"{m.name} is on tomorrow", f"At {_join(m.locations)}"
    shown = [f"{m.name} at {m.locations[0]}" for m in matches[:2]]
    more = len(matches) - len(shown)
    body = _join(shown + ([f"{more} more"] if more else []))
    return f"{len(matches)} of your favorites are on tomorrow", body


def notify_all(db, day: str, send: Sender) -> dict[str, int]:
    """Send tomorrow's favorite alerts. Returns counts for logging."""
    stats = {"users": 0, "notified": 0, "bad_tokens": 0}
    menus = [s.to_dict() for s in db.collection("menus").where(filter=FieldFilter("date", "==", day)).stream()]
    if not menus:
        log.warning("no menus for %s; skipping favorite alerts", day)
        return stats
    users = db.collection("users").where(filter=FieldFilter("prefs.notify_favorites", "==", True)).stream()
    for user in users:
        stats["users"] += 1
        favorites = [s.to_dict() for s in user.reference.collection("favorites").stream()]
        message = compose(find_matches(favorites, menus))
        if message is None:
            continue
        devices = list(user.reference.collection("devices").stream())
        tokens = [d.id for d in devices]
        if not tokens:
            continue
        bad = send(tokens, message[0], message[1], {"route": "/dining", "date": day})
        for d in devices:
            if d.id in bad:
                d.reference.delete()
        stats["bad_tokens"] += len(bad)
        stats["notified"] += 1
    return stats

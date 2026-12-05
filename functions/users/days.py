"""Per-day totals of a user's eaten entries, kept in users/{uid}/days/{date}.

Totals are recomputed from the day's entries on every write (not incremented),
so retries and out-of-order events always converge on the right answer.
Entries store nutrition per serving; totals multiply by servings. A nutrient
an entry doesn't report is unknown, not zero: it is listed in `partial` so the
app can show "at least" instead of a false total.
"""

from __future__ import annotations

from collections.abc import Iterable, Mapping
from typing import Any

from google.cloud.firestore_v1 import SERVER_TIMESTAMP
from google.cloud.firestore_v1.base_query import FieldFilter



def _num(v: Any) -> float | None:
    if isinstance(v, bool) or not isinstance(v, (int, float)):
        return None
    return float(v)


def day_totals(entries: Iterable[Mapping[str, Any]]) -> dict[str, Any] | None:
    """Totals for one day's entries, or None when the day has no entries at all."""
    entries = list(entries)
    if not entries:
        return None
    eaten = [e for e in entries if not e.get("planned")]

    calories = 0.0
    meals: dict[str, float] = {}
    sums: dict[str, float] = {}
    seen_in: dict[str, int] = {}
    for e in eaten:
        servings = _num(e.get("servings")) or 0.0
        kcal = (_num(e.get("calories")) or 0.0) * servings
        calories += kcal
        meal = e.get("meal") or "Other"
        meals[meal] = meals.get(meal, 0.0) + kcal
        for key, value in (e.get("nutrients") or {}).items():
            n = _num(value)
            if n is None:
                continue
            sums[key] = sums.get(key, 0.0) + n * servings
            seen_in[key] = seen_in.get(key, 0) + 1

    return {
        "calories": round(calories, 1),
        "nutrients": {k: round(v, 2) for k, v in sorted(sums.items())},
        "partial": sorted(k for k, n in seen_in.items() if n < len(eaten)),
        "meals": {k: round(v, 1) for k, v in meals.items()},
        "entries": len(eaten),
        "planned": len(entries) - len(eaten),
    }


def dates_affected(before: Mapping[str, Any] | None, after: Mapping[str, Any] | None) -> set[str]:
    """Days whose totals an entry write can change (both, if the entry moved days)."""
    return {d for d in ((before or {}).get("date"), (after or {}).get("date")) if isinstance(d, str)}


def recompute_day(db, uid: str, day: str) -> dict[str, Any] | None:
    user = db.collection("users").document(uid)
    snaps = user.collection("entries").where(filter=FieldFilter("date", "==", day)).stream()
    totals = day_totals(s.to_dict() for s in snaps)
    ref = user.collection("days").document(day)
    if totals is None:
        ref.delete()
    else:
        ref.set({"date": day, **totals, "updated_at": SERVER_TIMESTAMP})
    return totals

import gzip
import sys
from datetime import date
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from dining.client import RateLimited  # noqa: E402

FIXTURES = Path(__file__).parent / "fixtures"
TODAY = date(2026, 12, 5)


def fixture(name: str) -> str:
    return gzip.open(FIXTURES / f"{name}.gz", "rt", encoding="utf-8").read()


class FakeClient:
    """Serves saved dining.unc.edu responses. Mirrors DiningClient's interface."""

    PAGES = {
        "chase": "location_chase.html",
        "first-draft-deli": "location_first-draft-deli.html",
        "rams-market": "location_rams-market.html",
    }

    def __init__(self, *, rate_limit_after: int | None = None, hours_fail: bool = False, recipe_payload: str | None = None):
        self.request_count = 0
        self.calls: list[tuple[str, str]] = []
        self.rate_limit_after = rate_limit_after
        self.hours_fail = hours_fail
        self.recipe_payload = recipe_payload
        self.halted = None

    def _hit(self, kind: str, arg: str = "") -> None:
        if self.halted:
            raise self.halted
        if self.rate_limit_after is not None and self.request_count >= self.rate_limit_after:
            self.halted = RateLimited("HTTP 403 (fake)")
            raise self.halted
        self.request_count += 1
        self.calls.append((kind, arg))

    def locations_index(self) -> str:
        self._hit("index")
        return fixture("locations_index.html")

    def hours(self, day: date) -> str:
        self._hit("hours", day.isoformat())
        if self.hours_fail:
            raise ConnectionError("boom")
        # The saved hours are for TODAY; reuse them for any day.
        return fixture("hours_2026-12-05.html")

    def location_page(self, slug: str, day: date, today: date) -> str:
        self._hit("page", f"{slug}@{day.isoformat()}")
        return fixture(self.PAGES.get(slug, "location_the-scoop.html"))

    def recipe(self, recipe_id: str) -> str:
        self._hit("recipe", recipe_id)
        if self.recipe_payload is not None:
            return self.recipe_payload
        return fixture("recipe_8260.json")

    def count(self, kind: str) -> int:
        return sum(1 for k, _ in self.calls if k == kind)


@pytest.fixture
def fake_client():
    return FakeClient

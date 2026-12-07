from datetime import datetime, timedelta

from conftest import TODAY, FakeClient
from dining.config import TZ
from dining.memory_store import MemoryStore
from dining.sync import PARTIAL_SUFFIX, run_sync

NOW = datetime(2026, 12, 5, 5, 30, tzinfo=TZ)
OPEN_MENU_SLUGS = {"chase", "first-draft-deli", "top-of-lenoir", "cafe-1789", "rams-market", "stone-leaf-cafe"}


def sync(client, store, days=0, now=NOW, **kw):
    return run_sync(client, store, today=TODAY, lookahead_days=days, now=now, **kw)


def test_first_run_builds_everything():
    client, store = FakeClient(), MemoryStore()
    report = sync(client, store)

    assert report.ok and report.halted is None
    assert report.locations == 29
    # Only locations with hours get a request; the rest are recorded closed.
    assert {a.split("@")[0] for k, a in client.calls if k == "page"} == OPEN_MENU_SLUGS
    assert report.pages_closed == 29 - len(OPEN_MENU_SLUGS)
    assert len(store.menus) == 29

    chase = store.menus[("chase", TODAY)]
    assert chase["complete"] and not chase["closed"]
    assert chase["meals"][1]["starts_at"] == datetime(2026, 12, 5, 11, tzinfo=TZ)
    item = chase["meals"][0]["stations"][0]["items"][0]
    assert item == {
        "id": "8260", "name": "Waffle", "allergens": ["wheat", "milk", "gluten"], "tags": ["vegetarian", "halal"],
        "serving_size": "1 each", "calories": 90, "protein_g": 3, "carbs_g": 20, "fat_g": 0.5,
    }
    assert store.menus[("the-scoop", TODAY)]["closed"]

    # One nutrition fetch per unique recipe, never per appearance.
    assert client.count("recipe") == len({r for r, d in store.recipes.items() if d["source"] == "unc"})
    waffle = store.recipes["8260"]
    assert waffle["nutrients"]["sodium_mg"] == 270 and "waf" in waffle["search"]

    assert len(store.static_menus) == 4
    assert store.hours[TODAY.isoformat()]["locations"]
    bojangles = next(e for e in store.hours[TODAY.isoformat()]["locations"] if e["name"] == "Bojangles")
    assert bojangles["slug"] == "bojangles"  # external resolved by name


def test_second_run_is_nearly_free():
    store = MemoryStore()
    sync(FakeClient(), store)
    writes_before = store.writes

    client = FakeClient()
    report = sync(client, store, now=NOW + timedelta(hours=5))
    assert report.menus_written == 0 and report.recipes_fetched == 0
    assert client.count("recipe") == 0
    assert client.request_count == 1 + 1 + len(OPEN_MENU_SLUGS)  # index + hours + pages
    assert store.writes == writes_before


def test_recipes_refetched_after_ttl():
    store = MemoryStore()
    sync(FakeClient(), store)
    client = FakeClient()
    sync(client, store, now=NOW + timedelta(days=31), force=False)
    # Menus are unchanged, so nothing triggers a recipe fetch...
    assert client.count("recipe") == 0
    # ...but a forced run refreshes them all.
    client = FakeClient()
    sync(client, store, now=NOW + timedelta(days=31), force=True)
    assert client.count("recipe") > 0


def test_rate_limit_saves_partial_progress_and_next_run_completes():
    store = MemoryStore()
    limited = FakeClient(rate_limit_after=20)
    report = sync(limited, store)
    assert report.halted and "403" in report.halted
    assert report.ok  # being throttled is a warning, not an error
    assert report.menus_partial > 0
    partial = [d for d in store.menus.values() if not d["complete"]]
    assert partial and all(d["content_hash"].endswith(PARTIAL_SUFFIX) for d in partial)
    assert len(store.static_menus) == 4  # static menus need no requests

    client = FakeClient()
    report = sync(client, store, now=NOW + timedelta(hours=1))
    assert report.halted is None and report.menus_partial == 0
    assert all(d["complete"] for d in store.menus.values())
    # Already-fetched recipes were not fetched again.
    assert client.count("recipe") < len(store.recipes)


def test_rate_limited_before_any_page():
    store = MemoryStore()
    report = sync(FakeClient(rate_limit_after=0), store)
    assert report.halted and not store.menus
    assert store.runs[-1]["halted"]


def test_missing_nutrition_is_remembered_not_retried():
    store = MemoryStore()
    client = FakeClient(recipe_payload='{"success": false}')
    report = sync(client, store)
    assert report.ok
    assert store.menus[("chase", TODAY)]["complete"]
    assert store.recipes["8260"]["nutrition_unavailable"]

    client2 = FakeClient()
    sync(client2, store, now=NOW + timedelta(hours=1))
    assert client2.count("recipe") == 0


def test_hours_failure_falls_back_to_fetching_every_location():
    client = FakeClient(hours_fail=True)
    report = sync(client, MemoryStore())
    assert client.count("page") == 29
    assert any("hours" in w for w in report.warnings)


def test_lookahead_fetches_each_day_today_first():
    client, store = FakeClient(), MemoryStore()
    report = sync(client, store, days=2)
    assert report.dates == ["2026-12-05", "2026-12-06", "2026-12-07"]
    days_in_order = [a.split("@")[1] for k, a in client.calls if k == "page"]
    assert days_in_order == sorted(days_in_order)
    assert len(store.menus) == 29 * 3
    # Recipes are shared across days: each is fetched once for the whole run.
    unc_recipes = [r for r, d in store.recipes.items() if d["source"] == "unc"]
    assert client.count("recipe") == len(unc_recipes)


def test_layout_change_is_an_error(monkeypatch):
    import dining.sync as s
    from dining.models import Meal

    def empty_page(html, slug, day):
        from dining.models import MenuPage

        return MenuPage(slug=slug, date=day, name=slug, venue="", meals=[Meal("Lunch", None, None, [])])

    monkeypatch.setattr(s, "parse_menu_page", empty_page)
    report = sync(FakeClient(), MemoryStore())
    assert not report.ok and "markup may have changed" in report.errors[0]


def test_static_menus_only_written_when_changed():
    store = MemoryStore()
    sync(FakeClient(), store)
    report = sync(FakeClient(), store, now=NOW + timedelta(hours=1))
    assert report.static_menus_written == 0
    cfa = store.static_menus["chick-fil-a"]
    assert cfa["sections"][0]["items"][0]["calories"] is not None
    assert store.recipes[cfa["sections"][0]["items"][0]["id"]]["source"] == "static"


def test_hours_rows_without_menu_links_match_by_building_then_name():
    from dining.models import HoursEntry, Location
    from dining.sync import resolve_hours_slugs

    locations = [
        Location(slug="chick-fil-a", name="Chick-fil-A", venue="Lenoir Hall", url="", kind="external"),
        Location(slug="bandidos-3", name="Bandido's", venue="Lenoir Hall", url="", kind="menu"),
        Location(slug="bandidos", name="Bandido's", venue="Off-Campus", url="", kind="external"),
        Location(slug="subway", name="Subway", venue="Chase Hall", url="", kind="external"),
    ]
    rows = [
        HoursEntry(venue="Lenoir Hall", name="Chick-fil-A", slug=None, url=""),
        HoursEntry(venue="Off-Campus", name="Bandido's", slug=None, url=""),
        HoursEntry(venue="Chase Hall ", name="subway", slug=None, url=""),
        HoursEntry(venue="Somewhere", name="Subway", slug=None, url=""),
        HoursEntry(venue="Lenoir Hall", name="Top of Lenoir", slug="top-of-lenoir", url=""),
        HoursEntry(venue="New", name="Brand New Café", slug=None, url=""),
    ]
    assert resolve_hours_slugs(rows, locations) == [
        "chick-fil-a",
        "bandidos",  # not Lenoir's, though the names match
        "subway",
        "subway",  # unknown building: the name decides
        "top-of-lenoir",
        "brand-new-cafe",
    ]


def test_chain_hours_keep_their_building_in_the_hours_doc():
    import gzip
    from pathlib import Path

    from dining.parse import parse_hours, parse_locations_index
    from dining.sync import resolve_hours_slugs

    fx = Path(__file__).parent / "fixtures"
    rows = parse_hours(gzip.open(fx / "hours_2026-12-05.html.gz", "rt").read())
    locs = parse_locations_index(gzip.open(fx / "locations_index.html.gz", "rt").read())
    by = {r.name: (s, r.venue) for r, s in zip(rows, resolve_hours_slugs(rows, locs), strict=True)}
    assert by["Chick-fil-A"] == ("chick-fil-a", "Lenoir Hall")
    assert by["Bojangles"] == ("bojangles", "Carolina Union")

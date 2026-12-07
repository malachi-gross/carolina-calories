from datetime import date, datetime, time

import pytest

from conftest import TODAY, fixture
from dining.config import TZ
from dining.models import NUTRIENTS
from dining.parse import (
    ParseError,
    parse_clock,
    parse_hours,
    parse_locations_index,
    parse_meal_label,
    parse_menu_page,
    parse_recipe,
    slugify,
)


class TestMenuPage:
    def test_dining_hall(self):
        page = parse_menu_page(fixture("location_chase.html"), "chase", TODAY)
        assert (page.name, page.venue, page.closed) == ("Chase", "Chase Hall", False)
        assert [m.name for m in page.meals] == ["Continental", "Brunch", "Late Lunch", "Dinner"]
        brunch = page.meals[1]
        assert brunch.starts_at == datetime(2026, 12, 5, 11, 0, tzinfo=TZ)
        assert brunch.ends_at == datetime(2026, 12, 5, 15, 0, tzinfo=TZ)
        assert len(page.recipe_ids) == 261

        waffle_bar = page.meals[0].stations[0]
        assert waffle_bar.name == "Waffle Bar"
        waffle = waffle_bar.items[0]
        assert (waffle.recipe_id, waffle.name) == ("8260", "Waffle")
        assert waffle.allergens == ["wheat", "milk", "gluten"]
        assert waffle.tags == ["vegetarian", "halal"]

    def test_no_duplicate_items_within_a_station(self):
        page = parse_menu_page(fixture("location_chase.html"), "chase", TODAY)
        for meal in page.meals:
            for station in meal.stations:
                ids = [i.recipe_id for i in station.items]
                assert len(ids) == len(set(ids))
                assert station.items, "empty stations are dropped"

    def test_future_date_page(self):
        day = date(2026, 12, 8)
        page = parse_menu_page(fixture("location_top-of-lenoir_2026-12-08.html"), "top-of-lenoir", day)
        assert [m.name for m in page.meals] == ["Breakfast", "Lunch", "Late Lunch", "Dinner"]
        assert page.meals[0].starts_at.date() == day
        assert len(page.recipe_ids) == 288

    def test_closed_location(self):
        page = parse_menu_page(fixture("location_the-scoop.html"), "the-scoop", TODAY)
        assert page.closed and page.name == "The Scoop" and page.venue == "Lenoir Hall"

    def test_open_location_without_items(self):
        page = parse_menu_page(fixture("location_rams-market.html"), "rams-market", TODAY)
        assert [m.name for m in page.meals] == ["Open"]
        assert page.recipe_ids == set()

    def test_unrecognized_layout_raises(self):
        with pytest.raises(ParseError):
            parse_menu_page("<html><body><h1>Redesigned!</h1></body></html>", "chase", TODAY)

    def test_content_hash_is_stable_and_sensitive(self):
        html = fixture("location_first-draft-deli.html")
        a = parse_menu_page(html, "first-draft-deli", TODAY)
        b = parse_menu_page(html, "first-draft-deli", TODAY)
        assert a.content_hash == b.content_hash
        b.meals[0].stations[0].items.pop()
        assert a.content_hash != b.content_hash


class TestTimes:
    @pytest.mark.parametrize(
        "raw,expected",
        [("7am", time(7)), ("12pm", time(12)), ("12am", time(0)), ("11:30am", time(11, 30)), ("9:15 PM", time(21, 15))],
    )
    def test_clock(self, raw, expected):
        assert parse_clock(raw) == expected

    @pytest.mark.parametrize("raw", ["13pm", "noon", "7"])
    def test_bad_clock(self, raw):
        with pytest.raises(ParseError):
            parse_clock(raw)

    def test_label_past_midnight(self):
        name, start, end = parse_meal_label("Late Night (9pm-2am)", TODAY)
        assert name == "Late Night"
        assert start == datetime(2026, 12, 5, 21, tzinfo=TZ)
        assert end == datetime(2026, 12, 6, 2, tzinfo=TZ)

    def test_label_without_times(self):
        assert parse_meal_label("All Day", TODAY) == ("All Day", None, None)


class TestRecipe:
    def test_full_nutrition(self):
        r = parse_recipe(fixture("recipe_10093.json"), "10093")
        assert (r.name, r.serving_size, r.calories) == ("Sliced Salami", "3 slices", 180)
        assert r.nutrients == {
            "fat_g": 15, "saturated_fat_g": 5, "trans_fat_g": 0, "cholesterol_mg": 40,
            "sodium_mg": 690, "carbs_g": 2, "fiber_g": 0, "sugars_g": 1, "added_sugars_g": 0.91,
            "protein_g": 8, "calcium_mg": 8, "iron_mg": 0, "potassium_mg": 138, "vitamin_d_mcg": 0,
        }
        assert r.ingredients.startswith("DELI SALAMI GENOA")

    def test_keys_are_canonical(self):
        r = parse_recipe(fixture("recipe_8260.json"), "8260")
        assert set(r.nutrients) <= set(NUTRIENTS)

    def test_unit_conversion(self):
        html = (
            '<table class="nutrition-facts-table"><thead><tr><th>Amount Per Serving 1 cup</th></tr></thead>'
            "<tbody><tr><th>Calories 100</th></tr><tr><th>Sodium 1.2 g</th></tr>"
            "<tr><th>Protein 500 mg</th></tr><tr><th>Vitamin D 0.002 mg</th></tr></tbody></table>"
        )
        import json

        r = parse_recipe(json.dumps({"success": True, "html": html}), "x")
        assert r.nutrients == {"sodium_mg": 1200, "protein_g": 0.5, "vitamin_d_mcg": 2}

    @pytest.mark.parametrize("payload", ["not json", '{"success": false}', '{"success": true, "html": "<p>no table</p>"}'])
    def test_bad_payloads(self, payload):
        with pytest.raises(ParseError):
            parse_recipe(payload, "1")


class TestLocationsIndex:
    def test_registry(self):
        locs = {loc.slug: loc for loc in parse_locations_index(fixture("locations_index.html"))}
        assert locs["chase"].kind == "menu" and locs["chase"].venue == "Chase Hall"
        assert locs["chick-fil-a"].kind == "external"
        assert locs["the-mad-hatters-cafe"].kind == "external"
        assert sum(1 for loc in locs.values() if loc.kind == "menu") == 29

    def test_unrecognized_layout_raises(self):
        with pytest.raises(ParseError):
            parse_locations_index("<html></html>")


class TestHours:
    def test_hours(self):
        entries = {e.name: e for e in parse_hours(fixture("hours_2026-12-05.html"))}
        chase = entries["Chase"]
        assert chase.slug == "chase" and chase.venue == "Chase Hall"
        assert [p.name for p in chase.periods] == ["Continental", "Brunch", "Late Lunch", "Dinner"]
        assert chase.periods[0].starts_at == datetime(2026, 12, 5, 7, tzinfo=TZ)
        assert entries["Bojangles"].slug is None  # external; resolved by name during sync


def test_slugify():
    assert slugify("The Mad Hatter’s Café") == "the-mad-hatters-cafe"
    assert slugify("Hibachi & Co.") == "hibachi-co"

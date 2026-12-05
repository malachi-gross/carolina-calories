from users.account import is_recent_login
from users.days import dates_affected, day_totals
from users.favorites import compose, find_matches, name_key


def entry(**kw):
    base = {"date": "2026-12-05", "meal": "Lunch", "name": "Waffle", "servings": 1, "calories": 200, "nutrients": {"protein_g": 5, "fat_g": 8}}
    base.update(kw)
    return base


class TestDayTotals:
    def test_empty_day_is_none(self):
        assert day_totals([]) is None

    def test_multiplies_servings_and_groups_meals(self):
        t = day_totals([entry(servings=1.5), entry(meal="Dinner", calories=300, nutrients={"protein_g": 30, "fat_g": 10})])
        assert t["calories"] == 600
        assert t["nutrients"] == {"fat_g": 22.0, "protein_g": 37.5}
        assert t["meals"] == {"Lunch": 300, "Dinner": 300}
        assert t["entries"] == 2 and t["planned"] == 0 and t["partial"] == []

    def test_planned_entries_are_counted_but_not_eaten(self):
        t = day_totals([entry(), entry(planned=True, calories=900)])
        assert t["calories"] == 200 and t["entries"] == 1 and t["planned"] == 1

    def test_only_planned_still_has_a_doc(self):
        t = day_totals([entry(planned=True)])
        assert t["calories"] == 0 and t["planned"] == 1

    def test_unknown_nutrients_are_partial_not_zero(self):
        t = day_totals([entry(), entry(nutrients={"protein_g": 2}), entry(nutrients={"protein_g": 1, "fat_g": None})])
        assert t["nutrients"]["fat_g"] == 8
        assert t["partial"] == ["fat_g"]

    def test_ignores_garbage_values(self):
        t = day_totals([entry(calories="lots", nutrients={"protein_g": True, "fat_g": 1})])
        assert t["calories"] == 0 and t["nutrients"] == {"fat_g": 1}

    def test_dates_affected(self):
        assert dates_affected(None, {"date": "2026-12-05"}) == {"2026-12-05"}
        assert dates_affected({"date": "2026-12-05"}, None) == {"2026-12-05"}
        assert dates_affected({"date": "2026-12-05"}, {"date": "2026-12-06"}) == {"2026-12-05", "2026-12-06"}
        assert dates_affected(None, None) == set()


MENUS = [
    {"location": "chase", "location_name": "Chase", "closed": False, "meals": [
        {"name": "Brunch", "stations": [{"name": "Waffle Bar", "items": [{"id": "8260", "name": "Waffle"}]}]},
        {"name": "Dinner", "stations": [{"name": "Waffle Bar", "items": [{"id": "8260", "name": "Waffle"}]},
                                        {"name": "Simply Prepared", "items": [{"id": "1", "name": "Beef Brisket"}]}]},
    ]},
    {"location": "lenoir", "location_name": "Lenoir", "closed": False, "meals": [
        {"name": "Lunch", "stations": [{"name": "Grill", "items": [{"id": "77", "name": "Impossible™ Sausage Patty"}]}]},
    ]},
    {"location": "top", "location_name": "Top of Lenoir", "closed": True, "meals": []},
]


class TestFavorites:
    def test_name_key(self):
        assert name_key("Impossible™ Sausage Patty") == "impossible sausage patty"
        assert name_key("  Bob's Red Mill® GF Oats ") == "bobs red mill gf oats"

    def test_match_by_id_and_name(self):
        ms = find_matches([{"name": "Waffle", "recipe_id": "8260"}, {"name": "impossible sausage patty"}, {"name": "Sushi"}], MENUS)
        assert [m.name for m in ms] == ["Waffle", "impossible sausage patty"]
        assert ms[0].places == [("Chase", "Brunch"), ("Chase", "Dinner")]
        assert ms[1].locations == ["Lenoir"]

    def test_compose_single(self):
        ms = find_matches([{"name": "Waffle", "recipe_id": "8260"}], MENUS)
        assert compose(ms) == ("Waffle is on tomorrow", "Chase · Brunch and Dinner")

    def test_compose_many(self):
        ms = find_matches([{"name": "Waffle"}, {"name": "Beef Brisket"}, {"name": "Impossible Sausage Patty"}], MENUS)
        title, body = compose(ms)
        assert title == "3 of your favorites are on tomorrow"
        assert body == "Waffle at Chase, Beef Brisket at Chase and 1 more"

    def test_nothing_matches(self):
        assert compose(find_matches([{"name": "Sushi"}], MENUS)) is None
        assert compose(find_matches([{"name": ""}, {}], MENUS)) is None


class TestRecentLogin:
    def test_fresh_sign_in_passes(self):
        assert is_recent_login({"auth_time": 1000, "firebase": {"sign_in_provider": "apple.com"}}, 1000 + 60)

    def test_stale_sign_in_fails(self):
        assert not is_recent_login({"auth_time": 1000, "firebase": {"sign_in_provider": "password"}}, 1000 + 3600)
        assert not is_recent_login({}, 1000)

    def test_guests_are_exempt(self):
        assert is_recent_login({"auth_time": 0, "firebase": {"sign_in_provider": "anonymous"}}, 10**9)

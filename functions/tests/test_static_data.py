"""Sanity checks on the hand-maintained chain menus."""

import pytest

from dining.models import NUTRIENTS
from dining.static_menus import load_static_menus

MENUS = load_static_menus()


@pytest.mark.parametrize("slug", sorted(MENUS))
def test_ids_are_unique_and_prefixed(slug):
    ids = [i["id"] for s in MENUS[slug]["sections"] for i in s["items"]]
    assert len(ids) == len(set(ids))
    assert all(i.startswith(f"{slug}-") for i in ids)


@pytest.mark.parametrize("slug", sorted(MENUS))
def test_items_are_well_formed(slug):
    for s in MENUS[slug]["sections"]:
        for i in s["items"]:
            assert i["name"].strip() and isinstance(i["calories"], int) and i["calories"] >= 0, i
            assert set(i.get("nutrients", {})) <= set(NUTRIENTS), i["name"]


def test_subway_matches_its_official_source():
    sub = MENUS["subway"]
    assert sub["source"]["as_of"] == "2026-10"
    items = {i["name"]: i for s in sub["sections"] for i in s["items"]}
    assert items['B.L.T. 6" Sub']["calories"] == 480
    assert items["Tuna Wrap"]["calories"] == 910
    assert items["Baja Chicken Protein Pocket"]["nutrients"]["protein_g"] == 24


def test_bojangles_matches_its_official_source():
    boj = MENUS["bojangles"]
    assert boj["source"]["as_of"] == "2025-04"
    items = {i["name"]: i for s in boj["sections"] for i in s["items"]}
    assert items["Chicken Breast"]["calories"] == 540 and items["Chicken Breast"]["nutrients"]["protein_g"] == 41
    assert items["Plain Biscuit"]["allergens"] == ["milk", "soy", "wheat"]
    assert items["Cheerwine (Large)"]["serving_size"] == "Large (32 oz)"


def test_alpaca_is_marked_as_estimates_with_reasons():
    alp = MENUS["alpaca-peruvian-chicken"]
    # Estimated, so never shown as official nutrition.
    assert alp["source"]["kind"] == "estimate"
    assert alp["source"]["url"] is None and alp["source"]["as_of"] is None
    assert alp["estimate_basis"]["official_pages_checked"]
    items = [i for s in alp["sections"] for i in s["items"]]
    assert all(i["basis"].strip() for i in items)
    # Energy roughly matches the macros (4/4/9), so the guesses are coherent.
    for i in items:
        n = i["nutrients"]
        atwater = 4 * n["protein_g"] + 4 * n["carbs_g"] + 9 * n["fat_g"]
        assert abs(atwater - i["calories"]) <= max(40, 0.12 * i["calories"]), i["name"]


def test_chick_fil_a_matches_its_checked_sources():
    cfa = MENUS["chick-fil-a"]
    assert cfa["source"]["as_of"] == "2026-12"
    items = {i["name"]: i for s in cfa["sections"] for i in s["items"]}
    # Checked against chick-fil-a.com and FatSecret.
    assert items["Chick-fil-A® Grilled Chicken Club Sandwich"]["calories"] == 520
    assert items["Chick-fil-A® Nuggets (8 ct)"]["nutrients"]["protein_g"] == 27
    # Was 4 g fat / 57 g carbs, which can't add up to 470 calories.
    salad = items["Side Salad"]
    assert salad["calories"] == 470 and salad["nutrients"]["fat_g"] == 42
    # Fall 2024 limited-time items are gone.
    assert not any("Pimento" in n or "Banana" in n for n in items)

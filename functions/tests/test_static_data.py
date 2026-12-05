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

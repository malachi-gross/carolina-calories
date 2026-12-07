"""User-data logic against the Firestore emulator (skipped unless it's running)."""

import os

import pytest

pytestmark = pytest.mark.skipif(not os.environ.get("FIRESTORE_EMULATOR_HOST"), reason="Firestore emulator not running")

PROJECT = "demo-carolina-calories"


@pytest.fixture
def db():
    import requests
    from google.auth.credentials import AnonymousCredentials
    from google.cloud import firestore

    host = os.environ["FIRESTORE_EMULATOR_HOST"]
    requests.delete(f"http://{host}/emulator/v1/projects/{PROJECT}/databases/(default)/documents", timeout=10)
    return firestore.Client(project=PROJECT, credentials=AnonymousCredentials())


def _entry(day, kcal, **kw):
    return {"date": day, "meal": "Lunch", "name": "x", "servings": 1, "calories": kcal, "nutrients": {"protein_g": 10}, **kw}


def test_recompute_day(db):
    from users.days import recompute_day

    entries = db.collection("users").document("u1").collection("entries")
    entries.document("a").set(_entry("2026-12-05", 300))
    entries.document("b").set(_entry("2026-12-05", 200, servings=2))
    entries.document("c").set(_entry("2026-12-06", 999))
    recompute_day(db, "u1", "2026-12-05")
    day = db.document("users/u1/days/2026-12-05").get().to_dict()
    assert day["calories"] == 700 and day["nutrients"]["protein_g"] == 30 and day["entries"] == 2

    for ref in ("a", "b"):
        entries.document(ref).delete()
    assert recompute_day(db, "u1", "2026-12-05") is None
    assert not db.document("users/u1/days/2026-12-05").get().exists


def test_delete_user_data(db):
    from users.account import delete_user_data

    db.document("users/u1").set({"display_name": "A"})
    db.document("users/u1/entries/e").set(_entry("2026-12-05", 1))
    db.document("users/u1/weights/2026-12-05").set({"kg": 70})
    db.document("users/u1/favorites/f").set({"name": "Waffle"})
    db.document("ai_usage/u1").set({"count": 2})
    db.document("users/u2").set({"display_name": "B"})
    delete_user_data(db, "u1")
    assert not db.document("users/u1").get().exists
    assert not db.document("users/u1/entries/e").get().exists
    assert not db.document("users/u1/weights/2026-12-05").get().exists
    assert not db.document("ai_usage/u1").get().exists
    assert db.document("users/u2").get().exists


def test_notify_all(db):
    from users.favorites import notify_all

    db.document("menus/chase_2026-12-06").set({"date": "2026-12-06", "location": "chase", "location_name": "Chase", "closed": False,
        "meals": [{"name": "Brunch", "stations": [{"name": "W", "items": [{"id": "8260", "name": "Waffle"}]}]}]})
    db.document("users/u1").set({"prefs": {"notify_favorites": True}})
    db.document("users/u1/favorites/f").set({"name": "Waffle", "recipe_id": "8260"})
    db.document("users/u1/devices/tok-good").set({"platform": "ios"})
    db.document("users/u1/devices/tok-dead").set({"platform": "ios"})
    db.document("users/u2").set({"prefs": {"notify_favorites": False}})
    db.document("users/u2/favorites/f").set({"name": "Waffle"})
    db.document("users/u2/devices/tok2").set({"platform": "ios"})

    sent = []

    def send(tokens, title, body, data):
        sent.append((sorted(tokens), title, body, data))
        return ["tok-dead"]

    stats = notify_all(db, "2026-12-06", send)
    assert sent == [(["tok-dead", "tok-good"], "Waffle is on tomorrow", "Chase · Brunch", {"route": "/dining", "date": "2026-12-06"})]
    assert stats == {"users": 1, "notified": 1, "bad_tokens": 1}
    assert not db.document("users/u1/devices/tok-dead").get().exists
    assert db.document("users/u1/devices/tok-good").get().exists

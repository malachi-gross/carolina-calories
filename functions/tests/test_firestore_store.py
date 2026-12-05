"""FirestoreStore against the Firestore emulator. Skipped unless it's running:

    firebase emulators:exec --only firestore --project demo-carolina-calories \
        "functions/venv/bin/python -m pytest functions/tests"
"""

import os
from datetime import datetime, timedelta

import pytest

from conftest import TODAY, FakeClient
from dining.config import TZ
from dining.sync import run_sync
from google.cloud.firestore_v1.base_query import FieldFilter

pytestmark = pytest.mark.skipif(not os.environ.get("FIRESTORE_EMULATOR_HOST"), reason="Firestore emulator not running")

NOW = datetime(2026, 12, 5, 5, 30, tzinfo=TZ)


@pytest.fixture
def store():
    import requests
    from google.auth.credentials import AnonymousCredentials
    from google.cloud import firestore

    from dining.store import FirestoreStore

    project = "demo-carolina-calories"
    host = os.environ["FIRESTORE_EMULATOR_HOST"]
    requests.delete(f"http://{host}/emulator/v1/projects/{project}/databases/(default)/documents", timeout=10)
    return FirestoreStore(firestore.Client(project=project, credentials=AnonymousCredentials()))


def test_full_sync_round_trip(store):
    report = run_sync(FakeClient(), store, today=TODAY, lookahead_days=1, now=NOW)
    assert report.ok, report.errors
    db = store.db

    chase = db.collection("menus").document("chase_2026-12-05").get().to_dict()
    assert chase["complete"] and chase["meals"][0]["stations"][0]["items"][0]["calories"] == 90
    assert chase["meals"][1]["starts_at"] == datetime(2026, 12, 5, 11, tzinfo=TZ)
    assert db.collection("menus").document("chase_2026-12-06").get().exists
    assert db.collection("recipes").document("8260").get().get("nutrients")["sodium_mg"] == 270
    assert db.collection("locations").document("chick-fil-a").get().get("kind") == "external"
    assert db.collection("static_menus").document("subway").get().exists
    assert db.collection("hours").document("2026-12-05").get().exists
    assert len(list(db.collection("sync_runs").stream())) == 1

    # Hash reads work: the second run writes nothing and fetches no recipes.
    client = FakeClient()
    report = run_sync(client, store, today=TODAY, lookahead_days=1, now=NOW + timedelta(hours=5))
    assert report.menus_written == 0 and client.count("recipe") == 0

    # Search by prefix.
    hits = [s.id for s in db.collection("recipes").where(filter=FieldFilter("search", "array_contains", "waff")).stream()]
    assert "8260" in hits


def test_locations_deactivated_when_removed(store):
    from dining.models import Location

    store.upsert_locations([Location("a", "A", "V", "u"), Location("b", "B", "V", "u")], NOW)
    store.upsert_locations([Location("a", "A", "V", "u")], NOW)
    assert store.db.collection("locations").document("b").get().get("active") is False
    assert [loc.slug for loc in store.load_locations()] == ["a"]


def test_cleanup(store):
    run_sync(FakeClient(), store, today=TODAY, lookahead_days=1, now=NOW)
    deleted = store.delete_before(TODAY + timedelta(days=1))
    assert deleted > 0
    assert not store.db.collection("menus").document("chase_2026-12-05").get().exists
    assert store.db.collection("menus").document("chase_2026-12-06").get().exists
    assert store.db.collection("recipes").document("8260").get().exists  # recipes are kept

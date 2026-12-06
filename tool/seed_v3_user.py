"""Seed the local emulators with a user as the v3 app left them, to check the
v3 -> v4 migration (lib/data/v3_migration.dart) by signing in on Welcome with
"I already have an account".

Emulators only: refuses to run unless both emulator hosts are set. From the
repo root, with the emulators running:

    FIRESTORE_EMULATOR_HOST=localhost:8080 FIREBASE_AUTH_EMULATOR_HOST=localhost:9099 \
        functions/venv/bin/python tool/seed_v3_user.py
"""

import os
import sys
from datetime import datetime, timedelta, timezone

# Test account for the local Auth emulator only.
EMAIL = "v3-upgrader@example.test"
PASSWORD = "v3-emulator-only-9481"
PROJECT = "carolina-calories"

if not (os.environ.get("FIRESTORE_EMULATOR_HOST") and os.environ.get("FIREBASE_AUTH_EMULATOR_HOST")):
    sys.exit("Set FIRESTORE_EMULATOR_HOST and FIREBASE_AUTH_EMULATOR_HOST: this seeds the emulators only.")

import firebase_admin  # noqa: E402
from firebase_admin import auth, credentials  # noqa: E402
from google.auth.credentials import AnonymousCredentials  # noqa: E402
from google.cloud import firestore  # noqa: E402


class _Emulator(credentials.Base):
    def get_credential(self):
        return AnonymousCredentials()


firebase_admin.initialize_app(_Emulator(), options={"projectId": PROJECT})
db = firestore.Client(project=PROJECT, credentials=AnonymousCredentials())

try:
    uid = auth.get_user_by_email(EMAIL).uid
    db.recursive_delete(db.collection("users").document(uid))
except auth.UserNotFoundError:
    uid = auth.create_user(email=EMAIL, password=PASSWORD).uid

now = datetime.now(timezone.utc)
user = db.collection("users").document(uid)
# The shape v3's profile setup and settings wrote (pounds, inches, title case).
user.set({
    "name": "Taylor",
    "age": 20,
    "weight": 172.0,
    "height": 69.0,
    "gender": "Male",
    "activityLevel": "Lightly Active",
    "goal": "Lose Weight",
    "nutritionTargets": {"calories": 2100, "protein": 150, "carbs": 220, "fat": 70},
    "weightGoal": {"startWeight": 180.0, "targetWeight": 165.0, "targetWeeks": 15,
                   "startDate": now - timedelta(days=60), "weeklyWeightLogs": []},
    "setupComplete": True,
    "accountSetup": True,
    "createdAt": now - timedelta(days=90),
    "updatedAt": now - timedelta(days=2),
})
# Eight weekly weigh-ins, 180 -> 172 lb, keyed by date as v3 did.
for i in range(8):
    day = (now - timedelta(days=7 * (7 - i) + 2)).astimezone()
    user.collection("weight_logs").document(day.strftime("%Y-%m-%d")).set(
        {"weight": 180.0 - i - (1 if i == 7 else 0), "date": day.replace(hour=0, minute=0, second=0, microsecond=0)}
    )
# A v3 food log, which v4 leaves alone.
user.collection("logs").document(now.strftime("%Y-%m-%d")).set({"items": [{"name": "Waffle", "calories": 300}]})

print(f"seeded v3 user {uid} ({EMAIL}); sign in with the password in this file")

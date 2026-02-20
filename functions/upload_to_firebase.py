#!/usr/bin/env python3
"""
Upload static menu data to Firebase Firestore.

Requirements:
    pip install firebase-admin

Setup:
    1. Go to Firebase Console → Project Settings → Service Accounts
    2. Click "Generate new private key"
    3. Save as functions/serviceAccountKey.json
    4. DO NOT commit this file (it's in .gitignore)

Usage:
    python upload_to_firebase.py
"""

import json
from pathlib import Path

try:
    import firebase_admin
    from firebase_admin import credentials, firestore
except ImportError:
    print("Error: firebase-admin package not installed.")
    print("Run: pip install firebase-admin")
    exit(1)

# Paths
SCRIPT_DIR = Path(__file__).parent
SERVICE_ACCOUNT_PATH = SCRIPT_DIR / "serviceAccountKey.json"
MENU_EXPORTS_DIR = SCRIPT_DIR / "menu_exports"

# Menu configurations: (location_id, filename)
MENUS = [
    ("chick-fil-a", "chick-fil-a_menu.json"),
    ("subway", "subway_menu.json"),
    ("bojangles", "bojangles_menu.json"),
    ("alpaca-chicken", "alpaca-chicken_menu.json"),
]


def initialize_firebase():
    """Initialize Firebase Admin SDK with service account."""
    if not SERVICE_ACCOUNT_PATH.exists():
        print(f"Error: Service account key not found at {SERVICE_ACCOUNT_PATH}")
        print()
        print("To get a service account key:")
        print("1. Go to Firebase Console → Project Settings → Service Accounts")
        print("2. Click 'Generate new private key'")
        print("3. Save the file as: functions/serviceAccountKey.json")
        print()
        print("IMPORTANT: Never commit this file to git!")
        exit(1)

    cred = credentials.Certificate(str(SERVICE_ACCOUNT_PATH))
    firebase_admin.initialize_app(cred)
    return firestore.client()


def upload_menu(db, location_id: str, filename: str) -> bool:
    """Upload a single menu JSON file to Firestore."""
    file_path = MENU_EXPORTS_DIR / filename

    if not file_path.exists():
        print(f"  ✗ File not found: {file_path}")
        return False

    try:
        with open(file_path, "r") as f:
            data = json.load(f)

        # Upload to locations/{location_id}/static_menu/current
        doc_ref = (
            db.collection("locations")
            .document(location_id)
            .collection("static_menu")
            .document("current")
        )
        doc_ref.set(data)

        item_count = sum(
            len(station.get("items", []))
            for mealtime in data.get("mealtimes", [])
            for station in mealtime.get("stations", [])
        )
        print(f"  ✓ {location_id}: {item_count} items uploaded")
        return True

    except json.JSONDecodeError as e:
        print(f"  ✗ {location_id}: Invalid JSON - {e}")
        return False
    except Exception as e:
        print(f"  ✗ {location_id}: Upload failed - {e}")
        return False


def verify_upload(db, location_id: str) -> bool:
    """Verify that a menu was uploaded correctly."""
    try:
        doc_ref = (
            db.collection("locations")
            .document(location_id)
            .collection("static_menu")
            .document("current")
        )
        doc = doc_ref.get()

        if not doc.exists:
            print(f"  ✗ {location_id}: Document not found")
            return False

        data = doc.to_dict()
        if not data.get("is_static"):
            print(f"  ✗ {location_id}: is_static flag not set")
            return False

        mealtimes = data.get("mealtimes", [])
        if not mealtimes:
            print(f"  ✗ {location_id}: No mealtimes found")
            return False

        item_count = sum(
            len(station.get("items", []))
            for mealtime in mealtimes
            for station in mealtime.get("stations", [])
        )
        print(f"  ✓ {location_id}: Verified ({item_count} items)")
        return True

    except Exception as e:
        print(f"  ✗ {location_id}: Verification failed - {e}")
        return False


def main():
    """Main function to upload all chain menus to Firebase."""
    print("=" * 60)
    print("Firebase Static Menu Upload")
    print("=" * 60)
    print()

    # Check that menu export files exist
    if not MENU_EXPORTS_DIR.exists():
        print(f"Error: Menu exports directory not found: {MENU_EXPORTS_DIR}")
        print("Run migrate_chain_menus.py first to generate menu JSON files.")
        exit(1)

    # Initialize Firebase
    print("Initializing Firebase...")
    db = initialize_firebase()
    print("  ✓ Connected to Firestore")
    print()

    # Upload all menus
    print("Uploading menus...")
    success_count = 0
    for location_id, filename in MENUS:
        if upload_menu(db, location_id, filename):
            success_count += 1
    print()

    # Verify uploads
    print("Verifying uploads...")
    verified_count = 0
    for location_id, _ in MENUS:
        if verify_upload(db, location_id):
            verified_count += 1
    print()

    # Summary
    print("=" * 60)
    print("Summary")
    print("=" * 60)
    print(f"  Uploaded: {success_count}/{len(MENUS)} menus")
    print(f"  Verified: {verified_count}/{len(MENUS)} menus")
    print()

    if success_count == len(MENUS) and verified_count == len(MENUS):
        print("All menus uploaded successfully!")
        print()
        print("Firestore paths:")
        for location_id, _ in MENUS:
            print(f"  locations/{location_id}/static_menu/current")
    else:
        print("Some uploads failed. Check the errors above.")
        exit(1)


if __name__ == "__main__":
    main()

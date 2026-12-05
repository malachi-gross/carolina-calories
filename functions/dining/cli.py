"""Run the sync by hand.

    python -m dining.cli sync --dry-run            # live site, in-memory store
    python -m dining.cli sync --days 0             # writes to Firestore (ADC or emulator)
    FIRESTORE_EMULATOR_HOST=localhost:8080 python -m dining.cli sync

Firestore mode uses Application Default Credentials (`gcloud auth
application-default login`) or the emulator when FIRESTORE_EMULATOR_HOST is set.
"""

from __future__ import annotations

import argparse
import json
import logging
from datetime import datetime

from . import config
from .client import DiningClient
from .memory_store import MemoryStore
from .sync import run_sync


def main() -> None:
    parser = argparse.ArgumentParser(prog="dining")
    sub = parser.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("sync")
    s.add_argument("--days", type=int, default=config.DEFAULT_LOOKAHEAD_DAYS, help="lookahead days (0 = today only)")
    s.add_argument("--dry-run", action="store_true", help="use an in-memory store")
    s.add_argument("--force", action="store_true", help="rewrite unchanged menus and refetch recipes")
    s.add_argument("--project", default=None)
    s.add_argument("--budget", type=float, default=config.TIME_BUDGET_S, help="seconds before stopping requests")
    args = parser.parse_args()

    logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
    if args.dry_run:
        store = MemoryStore()
    else:
        import os

        from .store import FirestoreStore

        if os.environ.get("FIRESTORE_EMULATOR_HOST"):
            # The emulator needs no credentials; skip the ADC lookup.
            from google.auth.credentials import AnonymousCredentials
            from google.cloud import firestore as gcf

            client = gcf.Client(project=args.project or "demo-carolina-calories", credentials=AnonymousCredentials())
        else:
            import firebase_admin
            from firebase_admin import firestore

            firebase_admin.initialize_app(options={"projectId": args.project} if args.project else None)
            client = firestore.client()
        store = FirestoreStore(client)

    today = datetime.now(config.TZ).date()
    report = run_sync(DiningClient(time_budget_s=args.budget), store, today=today, lookahead_days=args.days, force=args.force)
    print(json.dumps(report.to_dict(), indent=2, default=str))
    if isinstance(store, MemoryStore):
        print(f"\nmenus={len(store.menus)} recipes={len(store.recipes)} static_menus={len(store.static_menus)} writes={store.writes}")


if __name__ == "__main__":
    main()

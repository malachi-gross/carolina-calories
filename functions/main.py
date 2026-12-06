"""Cloud Functions entry points. All logic lives in `dining/` and `ai/`.

    sync_menus        daily 5:30am ET: locations, hours, menus for today + lookahead
    refresh_today     10:30am and 3:30pm ET: re-check today's menus only
    cleanup_old_data  daily 3:15am ET: delete menus/hours past retention
    estimate_nutrition  callable (auth + App Check): Gemini nutrition estimate
    on_entry_written  users/{uid}/entries/* trigger: recompute users/{uid}/days/{date}
    notify_favorites  daily 7pm ET: push "your favorite is on tomorrow" alerts
    delete_account    callable (auth + App Check + recent sign-in): delete all user data
"""

from __future__ import annotations

import logging
import os
import time
from datetime import datetime, timedelta

import firebase_admin
from firebase_admin import auth, firestore, messaging
from firebase_functions import firestore_fn, https_fn, options, scheduler_fn
from firebase_functions.params import IntParam, SecretParam, StringParam

from ai import estimate as ai
from dining import config
from dining.client import DiningClient
from dining.store import FirestoreStore
from dining.sync import run_sync
from users import account, days, favorites

firebase_admin.initialize_app()

# The emulator can't mint App Check tokens, so callables enforce it everywhere
# else. The deploy-time manifest is built without this variable, so production
# always enforces.
ENFORCE_APP_CHECK = os.environ.get("FUNCTIONS_EMULATOR") != "true"
logging.getLogger().setLevel(logging.INFO)

LOOKAHEAD_DAYS = IntParam("LOOKAHEAD_DAYS", default=config.DEFAULT_LOOKAHEAD_DAYS)
GEMINI_API_KEY = SecretParam("GEMINI_API_KEY")
GEMINI_MODEL = StringParam("GEMINI_MODEL", default="gemini-2.5-flash")
AI_DAILY_LIMIT = IntParam("AI_DAILY_LIMIT", default=20)

_SYNC_OPTS = dict(
    timezone=scheduler_fn.Timezone("America/New_York"),
    memory=options.MemoryOption.MB_512,
    timeout_sec=1800,
    max_instances=1,
    retry_count=0,
)


def _store() -> FirestoreStore:
    return FirestoreStore(firestore.client())


def _sync(lookahead_days: int) -> None:
    run_sync(
        DiningClient(time_budget_s=config.TIME_BUDGET_S),
        _store(),
        today=datetime.now(config.TZ).date(),
        lookahead_days=lookahead_days,
    )


@scheduler_fn.on_schedule(schedule="30 5 * * *", **_SYNC_OPTS)
def sync_menus(event: scheduler_fn.ScheduledEvent) -> None:
    _sync(LOOKAHEAD_DAYS.value)


@scheduler_fn.on_schedule(schedule="30 10,15 * * *", **_SYNC_OPTS)
def refresh_today(event: scheduler_fn.ScheduledEvent) -> None:
    _sync(0)


@scheduler_fn.on_schedule(
    schedule="15 3 * * *",
    timezone=scheduler_fn.Timezone("America/New_York"),
    memory=options.MemoryOption.MB_256,
    timeout_sec=300,
)
def cleanup_old_data(event: scheduler_fn.ScheduledEvent) -> None:
    cutoff = datetime.now(config.TZ).date() - timedelta(days=config.RETENTION_DAYS)
    deleted = _store().delete_before(cutoff)
    logging.info("cleanup deleted %d docs before %s", deleted, cutoff)


@https_fn.on_call(
    enforce_app_check=ENFORCE_APP_CHECK,
    secrets=[GEMINI_API_KEY],
    memory=options.MemoryOption.MB_512,
    timeout_sec=60,
    max_instances=10,
)
def estimate_nutrition(req: https_fn.CallableRequest) -> dict:
    if req.auth is None:
        raise https_fn.HttpsError(https_fn.FunctionsErrorCode.UNAUTHENTICATED, "Sign in to use this feature.")

    try:
        parsed = ai.parse_request(req.data)
    except ai.InvalidRequest as e:
        raise https_fn.HttpsError(https_fn.FunctionsErrorCode.INVALID_ARGUMENT, str(e))

    db = firestore.client()
    usage_ref = db.collection("ai_usage").document(req.auth.uid)
    today = datetime.now(config.TZ).date()
    limit = AI_DAILY_LIMIT.value

    # The scan is counted before the model runs, so parallel calls can't pass
    # the limit, and given back if the model produces nothing.
    @firestore.transactional
    def consume(txn) -> dict:
        snap = usage_ref.get(transaction=txn)
        usage = ai.next_usage(snap.to_dict() if snap.exists else None, today, limit)
        txn.set(usage_ref, usage)
        return usage

    @firestore.transactional
    def refund(txn) -> None:
        snap = usage_ref.get(transaction=txn)
        usage = ai.refunded_usage(snap.to_dict() if snap.exists else None, today)
        if usage is not None:
            txn.set(usage_ref, usage)

    try:
        usage = consume(db.transaction())
    except ai.QuotaExceeded as e:
        raise https_fn.HttpsError(https_fn.FunctionsErrorCode.RESOURCE_EXHAUSTED, str(e))

    generate = (
        ai.fake_generator()
        if not ENFORCE_APP_CHECK and os.environ.get("AI_FAKE") == "true"
        else ai.gemini_generator(GEMINI_API_KEY.value, GEMINI_MODEL.value)
    )
    try:
        result = ai.normalize(generate(parsed))
    except ai.Unreadable:
        refund(db.transaction())
        raise https_fn.HttpsError(https_fn.FunctionsErrorCode.FAILED_PRECONDITION, "No food found in that photo.")
    except Exception:
        logging.exception("nutrition estimate failed")
        refund(db.transaction())
        raise https_fn.HttpsError(https_fn.FunctionsErrorCode.INTERNAL, "Couldn't analyze that. Try another photo.")
    return {**result, "remaining": max(limit - usage["count"], 0)}


@firestore_fn.on_document_written(document="users/{uid}/entries/{entryId}", memory=options.MemoryOption.MB_256)
def on_entry_written(event: firestore_fn.Event[firestore_fn.Change[firestore_fn.DocumentSnapshot | None]]) -> None:
    before = event.data.before.to_dict() if event.data.before is not None else None
    after = event.data.after.to_dict() if event.data.after is not None else None
    db = firestore.client()
    for day in days.dates_affected(before, after):
        days.recompute_day(db, event.params["uid"], day)


def _send_push(fids: list[str], title: str, body: str, data: dict[str, str]) -> list[str]:
    # Devices register by Firebase Installation ID (firebase_messaging 17+),
    # which replaces the deprecated FCM registration token.
    response = messaging.send_each_for_multicast(
        messaging.MulticastMessage(fids=fids, notification=messaging.Notification(title=title, body=body), data=data)
    )
    bad = []
    for fid, r in zip(fids, response.responses):
        if not r.success and isinstance(r.exception, (messaging.UnregisteredError, messaging.SenderIdMismatchError)):
            bad.append(fid)
    return bad


@scheduler_fn.on_schedule(
    schedule="0 19 * * *",
    timezone=scheduler_fn.Timezone("America/New_York"),
    memory=options.MemoryOption.MB_256,
    timeout_sec=540,
    max_instances=1,
)
def notify_favorites(event: scheduler_fn.ScheduledEvent) -> None:
    tomorrow = (datetime.now(config.TZ).date() + timedelta(days=1)).isoformat()
    stats = favorites.notify_all(firestore.client(), tomorrow, _send_push)
    logging.info("favorite alerts for %s: %s", tomorrow, stats)


@https_fn.on_call(enforce_app_check=ENFORCE_APP_CHECK, memory=options.MemoryOption.MB_256, timeout_sec=120)
def delete_account(req: https_fn.CallableRequest) -> dict:
    if req.auth is None:
        raise https_fn.HttpsError(https_fn.FunctionsErrorCode.UNAUTHENTICATED, "Sign in first.")
    if not account.is_recent_login(req.auth.token, time.time()):
        raise https_fn.HttpsError(https_fn.FunctionsErrorCode.FAILED_PRECONDITION, "requires-recent-login")
    uid = req.auth.uid
    account.delete_user_data(firestore.client(), uid)
    try:
        auth.delete_user(uid)
    except auth.UserNotFoundError:
        pass  # a retry after a partial failure; the data is gone either way
    logging.info("deleted account %s", uid)
    return {"deleted": True}

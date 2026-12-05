"""Account deletion: every document the user owns, then the auth user."""

from __future__ import annotations

from collections.abc import Mapping
from typing import Any

RECENT_LOGIN_S = 10 * 60


def is_recent_login(token: Mapping[str, Any], now_s: float) -> bool:
    """Deleting needs a fresh sign-in, so a stolen session can't wipe an account.

    Guest (anonymous) accounts can't re-authenticate and hold nothing worth
    protecting beyond the device, so they are exempt.
    """
    provider = (token.get("firebase") or {}).get("sign_in_provider")
    if provider == "anonymous":
        return True
    auth_time = token.get("auth_time")
    return isinstance(auth_time, (int, float)) and now_s - auth_time <= RECENT_LOGIN_S


def delete_user_data(db, uid: str) -> None:
    db.recursive_delete(db.collection("users").document(uid))
    db.collection("ai_usage").document(uid).delete()

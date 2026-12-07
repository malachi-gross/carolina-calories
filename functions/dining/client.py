"""Polite HTTP client for dining.unc.edu.

dining.unc.edu sits behind an AWS WAF rate-based rule: bursts of a few hundred
requests get the caller's IP blocked (HTTP 403 for the whole site) for several
minutes. So this client:

  * sends requests strictly one at a time, spaced MIN_REQUEST_INTERVAL_S apart;
  * trips a circuit breaker on the first 403/429 and refuses further requests;
  * stops once a wall-clock deadline passes, so a run never times out mid-write.

Callers catch `Halt` to stop early and save partial progress.
"""

from __future__ import annotations

import time
from datetime import date

import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

from . import config


class Halt(Exception):
    """Stop making requests for this run."""


class RateLimited(Halt):
    pass


class BudgetExhausted(Halt):
    pass


class DiningClient:
    def __init__(
        self,
        session: requests.Session | None = None,
        *,
        min_interval_s: float = config.MIN_REQUEST_INTERVAL_S,
        time_budget_s: float | None = None,
    ):
        self._session = session or self._build_session()
        self._min_interval = min_interval_s
        self._deadline = time.monotonic() + time_budget_s if time_budget_s else None
        self._last_at = 0.0
        self.request_count = 0
        self.halted: Halt | None = None

    @staticmethod
    def _build_session() -> requests.Session:
        # Retry only network errors and 5xx. 403/429 mean "slow down": never retry them.
        retry = Retry(
            total=2,
            backoff_factor=2.0,
            status_forcelist=(500, 502, 503, 504),
            allowed_methods=frozenset({"GET", "POST"}),
        )
        session = requests.Session()
        session.mount("https://", HTTPAdapter(max_retries=retry))
        session.headers.update({"User-Agent": config.USER_AGENT, "Accept-Encoding": "gzip"})
        return session

    def _request(self, method: str, url: str, **kwargs) -> str:
        if self.halted:
            raise self.halted
        if self._deadline and time.monotonic() >= self._deadline:
            self.halted = BudgetExhausted("time budget exhausted")
            raise self.halted

        wait = self._last_at + self._min_interval - time.monotonic()
        if wait > 0:
            time.sleep(wait)
        self._last_at = time.monotonic()
        self.request_count += 1

        resp = self._session.request(
            method, url, timeout=(config.CONNECT_TIMEOUT_S, config.READ_TIMEOUT_S), **kwargs
        )
        if resp.status_code in (403, 429):
            self.halted = RateLimited(f"HTTP {resp.status_code} from {url.split('?')[0]}; backing off")
            raise self.halted
        resp.raise_for_status()
        return resp.text

    # -- endpoints ----------------------------------------------------------

    def locations_index(self) -> str:
        return self._request("GET", config.LOCATIONS_INDEX_URL)

    def location_page(self, slug: str, day: date, today: date) -> str:
        url = config.LOCATION_URL.format(slug=slug)
        # Today's menu is served at the plain URL; only future days need ?date=.
        params = None if day == today else {"date": day.isoformat()}
        return self._request("GET", url, params=params)

    def recipe(self, recipe_id: str) -> str:
        return self._request("GET", config.RECIPE_URL, params={"recipe": recipe_id, "hide_allergens": 0})

    def hours(self, day: date) -> str:
        return self._request("POST", config.HOURS_URL, data={"date": day.isoformat(), "time": ""})

"""Static configuration for the UNC Dining sync."""

from zoneinfo import ZoneInfo

TZ = ZoneInfo("America/New_York")

BASE_URL = "https://dining.unc.edu"
LOCATIONS_INDEX_URL = f"{BASE_URL}/locations/"
LOCATION_URL = f"{BASE_URL}/locations/{{slug}}/"
RECIPE_URL = f"{BASE_URL}/wp-content/themes/nmc_dining/ajax-content/recipe.php"
HOURS_URL = f"{BASE_URL}/wp-admin/admin-ajax.php?action=nmc_dining_whats_open_data"

USER_AGENT = (
    "CarolinaCalories/4.0 (student nutrition app; "
    "+https://github.com/malachi-gross/carolina-calories)"
)

# Politeness. The site's AWS WAF blocks IPs that burst a few hundred requests;
# one request every 3.5s (~85 per 5 minutes) stays well under that.
MIN_REQUEST_INTERVAL_S = 3.5
CONNECT_TIMEOUT_S = 10
READ_TIMEOUT_S = 30

# Recipe nutrition rarely changes; re-fetch after this many days.
RECIPE_TTL_DAYS = 30

# Menus and hours older than this are deleted.
RETENTION_DAYS = 14

# Default days of future menus to fetch on a full sync (0 = today only).
DEFAULT_LOOKAHEAD_DAYS = 7

# Stop issuing requests after this long so the run can save and exit cleanly
# (the scheduled function's timeout is 1800s).
TIME_BUDGET_S = 25 * 60

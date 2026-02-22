import hashlib
import json
import logging
import re
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timedelta, timezone
from time import sleep
from typing import Optional

import requests
from bs4 import BeautifulSoup

# Firebase Functions and Admin imports
from firebase_functions import https_fn, scheduler_fn, options
from firebase_admin import initialize_app

# Initialize Firebase Admin SDK
initialize_app()

# How many days in advance menus are available
MENU_LOOKAHEAD_DAYS = 27

# Configure logging for Cloud Functions
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s"
)
logger = logging.getLogger(__name__)

# Your list of UNC Dining Locations
DINING_LOCATIONS = [
    "chase", "top-of-lenoir", "mediterranean-deli", "la-farm-bakery-2",
    "the-scoop", "bandidos-3", "cholanad", "mediterranean-deli-2",
    "mccoll-grill", "the-corner-cafe", "grab-go", "italian-pizzeria-iii-2",
    "blue-ram", "law-bar", "cafe-1789", "first-draft-deli"
]

class UNCDiningScraper:
    """Scraper for UNC dining menus and nutrition data across all locations."""
    BASE_URL = "https://dining.unc.edu/locations/{}/"
    NUTRITION_API_URL = "https://dining.unc.edu/wp-content/themes/nmc_dining/ajax-content/recipe.php"

    def __init__(self, location_id: str, date: str, db, shared_cache: dict):
        self.location_id = location_id
        self.date = date
        self.db = db                     
        self.shared_cache = shared_cache
        self.session = requests.Session()
        self.page_soup = None

    def scrape(self) -> dict:
        logger.info(f"Starting scrape for {self.location_id} on {self.date}")

        result = {
            "location_id": self.location_id,
            "date": self.date,
            "scraped_at": datetime.now(timezone.utc).isoformat().replace("+00:00", "Z"),
            "mealtimes": []
        }

        # Dynamically inject the location ID into the URL
        url = self.BASE_URL.format(self.location_id) + f"?date={self.date}"
        
        response = self.session.get(url, timeout=30)
        response.raise_for_status()

        self.page_soup = BeautifulSoup(response.text, "html.parser")
        
        # Try to pull the actual formatted name of the dining hall, or default to formatting the ID
        title_el = self.page_soup.select_one("h1.location-title, h1.page-title")
        result["location_name"] = title_el.get_text(strip=True) if title_el else self.location_id.replace("-", " ").title()

        result["mealtimes"] = self._extract_mealtimes()
        return result

    def _extract_mealtimes(self) -> list:
        mealtimes = []
        mealtime_pattern = re.compile(
            r'(.+?)\s*\((\d{1,2}(?::\d{2})?(?:am|pm))\s*-\s*(\d{1,2}(?::\d{2})?(?:am|pm))\)',
            re.IGNORECASE
        )
        tabs = self.page_soup.select("#menu-tabs [id^='tabid-']")

        if not tabs:
            return self._extract_mealtimes_from_structure()

        for tab in tabs:
            try:
                tab_id = tab.get("id")
                tab_num = tab_id.replace("tabid-", "")
                content_panel_id = f"tabinfo-{tab_num}"

                text = tab.get_text(strip=True)
                if not text:
                    continue

                match = mealtime_pattern.match(text)
                if match:
                    meal_name = match.group(1).strip()
                    start_time = self._parse_time(match.group(2))
                    end_time = self._parse_time(match.group(3))
                else:
                    meal_name = text
                    start_time = None
                    end_time = None

                stations = self._extract_stations(content_panel_id)
                mealtimes.append({"name": meal_name, "start_time": start_time, "end_time": end_time, "stations": stations})
            except Exception as e:
                continue
        return mealtimes

    def _extract_mealtimes_from_structure(self) -> list:
        mealtimes = []
        meal_sections = self.page_soup.find_all(class_=re.compile(r'meal|period|menu-section', re.IGNORECASE))
        if not meal_sections:
            stations = self._extract_stations(None)
            if stations:
                mealtimes.append({"name": "Menu", "start_time": None, "end_time": None, "stations": stations})
        return mealtimes

    def _parse_time(self, time_str: str) -> str:
        time_str = time_str.lower().strip()
        if ':' in time_str:
            match = re.match(r'(\d{1,2}):(\d{2})(am|pm)', time_str)
            if match:
                hours, minutes, period = int(match.group(1)), int(match.group(2)), match.group(3)
        else:
            match = re.match(r'(\d{1,2})(am|pm)', time_str)
            if match:
                hours, minutes, period = int(match.group(1)), 0, match.group(2)
            else:
                return time_str

        if period == 'pm' and hours != 12: hours += 12
        elif period == 'am' and hours == 12: hours = 0
        return f"{hours:02d}:{minutes:02d}"

    def _extract_stations(self, content_panel_id: Optional[str]) -> list:
        stations = []
        content_panel = self.page_soup.select_one(f"#{content_panel_id}") if content_panel_id else self.page_soup
        if not content_panel:
            return stations

        station_elements = content_panel.select(".menu-station")
        if station_elements:
            for station_el in station_elements:
                name_el = station_el.select_one("button.toggle-menu-station-data, h3, h4, .station-name, .menu-station-title")
                station_name = name_el.get_text(strip=True) if name_el else "Unknown Station"
                items = self._extract_food_items_from_element(station_el)
                stations.append({"name": station_name, "items": items})
            return stations

        station_selectors = ["h3.menu-station-title", "h3.station-title", ".station-header h3", "h3[class*='station']", ".station-name", "h4.station-title"]
        station_header_elements = next((content_panel.select(sel) for sel in station_selectors if content_panel.select(sel)), [])

        if not station_header_elements:
            items = self._extract_food_items_from_element(content_panel)
            if items: stations.append({"name": "Menu Items", "items": items})
            return stations

        for station_el in station_header_elements:
            station_name = station_el.get_text(strip=True)
            parent = station_el.find_parent(class_=re.compile(r'station|menu-section', re.IGNORECASE)) or station_el.find_parent()
            items = self._extract_food_items_from_element(parent) if parent else []
            if station_name: stations.append({"name": station_name, "items": items})
        return stations

    def _extract_food_items_from_element(self, element) -> list:
        items = []
        for link in element.select("a.show-nutrition[data-recipe], a[data-recipe], [data-recipe]"):
            item = self._parse_food_item(link)
            if item: items.append(item)
        return items

    def _parse_food_item(self, element) -> Optional[dict]:
        recipe_id = element.get("data-recipe")
        if not recipe_id: return None

        name = element.get_text(strip=True) or element.get("title", "Unknown Item")
        classes = element.get("class", [])
        if isinstance(classes, str): classes = classes.split()

        allergens, properties = [], []
        for cls in classes:
            if cls.startswith("allergen-has_"): allergens.append(cls.replace("allergen-has_", "").replace("_", " "))
            elif cls.startswith("prop-"): properties.append(cls.replace("prop-", "").replace("-", " "))

        parent = element.find_parent(class_=re.compile(r'menu-item|food-item', re.IGNORECASE))
        if parent:
            parent_classes = parent.get("class", [])
            if isinstance(parent_classes, str): parent_classes = parent_classes.split()
            for cls in parent_classes:
                if cls.startswith("allergen-has_"):
                    allergen = cls.replace("allergen-has_", "").replace("_", " ")
                    if allergen not in allergens: allergens.append(allergen)
                elif cls.startswith("prop-"):
                    prop = cls.replace("prop-", "").replace("-", " ")
                    if prop not in properties: properties.append(prop)

        return {"name": name, "recipe_id": recipe_id, "allergens": allergens, "properties": properties, "nutrition": None}

    def _fetch_nutrition(self, recipe_id: str, max_retries: int = 3) -> Optional[dict]:
        # LAYER 1: Check shared memory cache (fastest, saves DB reads)
        if recipe_id in self.shared_cache:
            return self.shared_cache[recipe_id]

        # LAYER 2: Check Firestore persistent cache
        cache_ref = self.db.collection("nutrition_cache").document(recipe_id)
        cached_doc = cache_ref.get()
        
        if cached_doc.exists:
            nutrition_data = cached_doc.to_dict()
            self.shared_cache[recipe_id] = nutrition_data # Save to memory for next time
            return nutrition_data

        # LAYER 3: If not cached anywhere, fetch from UNC API
        url = f"{self.NUTRITION_API_URL}?recipe={recipe_id}&hide_allergens=0"
        for attempt in range(max_retries):
            try:
                response = self.session.get(url, timeout=10)
                response.raise_for_status()
                
                # Parse the HTML using your updated parsing function
                nutrition = self._parse_nutrition_html(response.json().get("html", ""))
                
                # Save the new data to both caches
                self.shared_cache[recipe_id] = nutrition
                cache_ref.set(nutrition) # Save to Firestore!
                
                return nutrition
                
            except (requests.exceptions.RequestException, json.JSONDecodeError):
                if attempt < max_retries - 1: sleep(2 ** attempt)
                continue
                
        return None

    def _parse_nutrition_html(self, html: str) -> dict:
        soup = BeautifulSoup(html, "html.parser")
        nutrition = {}

        serving_size_el = soup.find(string=re.compile(r'amount per serving', re.IGNORECASE))
        if serving_size_el and serving_size_el.find_parent():
            match = re.sub(r'amount per serving', '', serving_size_el.find_parent().get_text(strip=True), flags=re.IGNORECASE).strip()
            if match: nutrition["serving_size"] = serving_size_el.find_parent().get_text(strip=True)

        cal_tag = soup.find(lambda tag: tag.name in ['th', 'td'] and 'calories' in tag.get_text(strip=True).lower())
        if cal_tag:
            # separator=" " ensures "Calories35" becomes "Calories 35" so regex can parse it
            cal_text = cal_tag.get_text(separator=" ", strip=True)
            cal_match = re.search(r'calories\s*(\d+)', cal_text, re.IGNORECASE)
            if cal_match: 
                nutrition["calories"] = int(cal_match.group(1))

        nutrients = [
            ("total_fat", r'total\s*fat', "g"), ("saturated_fat", r'saturated\s*fat', "g"),
            ("trans_fat", r'trans\s*fat', "g"), ("cholesterol", r'cholesterol', "mg"),
            ("sodium", r'sodium', "mg"), ("total_carbohydrates", r'total\s*carbohydrate', "g"),
            ("dietary_fiber", r'dietary\s*fiber', "g"), ("sugars", r'sugars?', "g"), ("protein", r'protein', "g"),
        ]

        for n_key, pattern, default_unit in nutrients:
            for row in soup.find_all("tr"):
                if re.compile(pattern, re.IGNORECASE).search(row.get_text(strip=True)):
                    amt_match = re.search(r'(\d+(?:\.\d+)?)\s*(g|mg|%)?', row.get_text(strip=True))
                    if amt_match:
                        nutrition[n_key] = {"amount": float(amt_match.group(1)), "unit": amt_match.group(2) or default_unit}
                        break
        return nutrition

    def fetch_all_nutrition(self, mealtimes: list, max_workers: int = 3) -> None:
        recipe_items = {}
        for mealtime in mealtimes:
            for station in mealtime.get("stations", []):
                for item in station.get("items", []):
                    if item.get("recipe_id"):
                        recipe_items.setdefault(item["recipe_id"], []).append(item)

        with ThreadPoolExecutor(max_workers=max_workers) as executor:
            futures = {executor.submit(self._fetch_nutrition, rid): rid for rid in recipe_items.keys()}
            for future in as_completed(futures):
                try:
                    nutrition = future.result()
                    for item in recipe_items[futures[future]]: item["nutrition"] = nutrition
                except Exception as e:
                    logger.error(f"Error fetching nutrition for {futures[future]}: {e}")


# ==========================================
# FIREBASE CLOUD FUNCTION ENTRY POINT
# Memory bumped to 1024MB, Timeout bumped to 540s (9 minutes)
# ==========================================
@https_fn.on_request(timeout_sec=540, memory=1024)
def scrape_unc_dining(req: https_fn.Request) -> https_fn.Response:
    from firebase_admin import firestore
    db = firestore.client()
    
    # 1. Parse Arguments
    target_date = req.args.get("date", datetime.now().strftime("%Y-%m-%d"))
    skip_nutrition = req.args.get("skip_nutrition", "false").lower() == "true"
    
    # Bonus testing feature: Let you scrape just one location via URL 
    # (e.g. ?location=chase). If omitted, scrapes all of them!
    target_location = req.args.get("location", "all").lower()
    
    try:
        datetime.strptime(target_date, "%Y-%m-%d")
    except ValueError:
        return https_fn.Response("Invalid date format. Use YYYY-MM-DD.", status=400)

    locations_to_scrape = [target_location] if target_location != "all" else DINING_LOCATIONS
    
    # 2. Set up a tracking summary
    results_summary = {"successful": [], "failed": [], "skipped_empty": []}

    # 3. Define the scraper task for a single location
    global_memory_cache = {}

    def process_location(loc_id):
        scraper = UNCDiningScraper(loc_id, target_date, db, global_memory_cache)
        data = scraper.scrape()
        
        if not data.get("mealtimes"):
            return loc_id, "skipped_empty", None
            
        if not skip_nutrition:
            scraper.fetch_all_nutrition(data["mealtimes"], max_workers=3)
            
        return loc_id, "success", data

    # 4. Run the scraper for multiple locations concurrently
    # Uses 5 threads for locations, which then use 3 threads each for nutrition
    with ThreadPoolExecutor(max_workers=5) as executor:
        futures = {executor.submit(process_location, loc): loc for loc in locations_to_scrape}
        
        for future in as_completed(futures):
            loc_id = futures[future]
            try:
                loc_id, status, data = future.result()
                if status == "success":
                    # 🔥 The New Subcollection Firestore Structure! 🔥
                    # Path: locations/{loc_id}/daily_menus/{target_date}
                    doc_ref = db.collection("locations").document(loc_id).collection("daily_menus").document(target_date)
                    doc_ref.set(data)
                    results_summary["successful"].append(loc_id)
                else:
                    results_summary["skipped_empty"].append(loc_id)
            except Exception as e:
                logger.error(f"Failed to process {loc_id}: {e}")
                results_summary["failed"].append({"location": loc_id, "error": str(e)})

    # 5. Return a nice JSON summary of everything that happened
    return https_fn.Response(
        json.dumps({
            "status": "complete",
            "date_scraped": target_date,
            "summary": results_summary
        }),
        status=200,
        mimetype="application/json"
    )


# ==========================================
# MENU FRESHNESS SYSTEM
# ==========================================

def compute_menu_hash(html: str) -> str:
    """
    Extract menu structure (tab names + recipe IDs) and return SHA256 hash.
    This provides a lightweight fingerprint to detect menu changes without
    parsing full nutrition data.
    """
    soup = BeautifulSoup(html, "html.parser")

    # Extract mealtime tab names
    tabs = soup.select("#menu-tabs [id^='tabid-']")
    tab_names = [tab.get_text(strip=True) for tab in tabs]

    # Extract all recipe IDs from the page
    recipe_elements = soup.select("a[data-recipe], [data-recipe]")
    recipe_ids = sorted(set(el.get("data-recipe") for el in recipe_elements if el.get("data-recipe")))

    # Create a canonical representation
    content = {
        "tabs": tab_names,
        "recipe_ids": recipe_ids
    }

    # Compute SHA256 hash
    content_str = json.dumps(content, sort_keys=True)
    return f"sha256:{hashlib.sha256(content_str.encode()).hexdigest()}"


def detect_changes(old_hash_data: dict, new_hash_data: dict, old_tabs: list, new_tabs: list) -> list:
    """
    Compare old and new menu data to detect specific changes.
    Returns a list of change descriptions.
    """
    changes = []

    # Compare tab/mealtime names
    old_tab_set = set(old_tabs)
    new_tab_set = set(new_tabs)

    removed_tabs = old_tab_set - new_tab_set
    added_tabs = new_tab_set - old_tab_set

    for tab in removed_tabs:
        # Extract just the meal name (before the time range)
        meal_name = tab.split("(")[0].strip() if "(" in tab else tab
        changes.append({
            "change_type": "mealtime_removed",
            "details": f"{meal_name} removed"
        })

    for tab in added_tabs:
        meal_name = tab.split("(")[0].strip() if "(" in tab else tab
        changes.append({
            "change_type": "mealtime_added",
            "details": f"{meal_name} added"
        })

    # If no specific changes detected but hash differs, mark as general update
    if not changes and old_hash_data.get("content_hash") != new_hash_data.get("content_hash"):
        changes.append({
            "change_type": "menu_items_changed",
            "details": "Menu items updated"
        })

    return changes


def fetch_menu_html(location_id: str, date: str) -> Optional[str]:
    """
    Lightweight fetch of menu HTML for a specific location and date.
    Does NOT parse nutrition data - just returns raw HTML.
    """
    url = f"https://dining.unc.edu/locations/{location_id}/?date={date}"
    try:
        response = requests.get(url, timeout=15)
        response.raise_for_status()
        return response.text
    except requests.RequestException as e:
        logger.error(f"Failed to fetch HTML for {location_id} on {date}: {e}")
        return None


def extract_tab_names(html: str) -> list:
    """Extract mealtime tab names from HTML for change detection."""
    soup = BeautifulSoup(html, "html.parser")
    tabs = soup.select("#menu-tabs [id^='tabid-']")
    return [tab.get_text(strip=True) for tab in tabs]


# ==========================================
# SCHEDULED FUNCTION: Check Menu Freshness
# Runs on tiered schedule via Cloud Scheduler
# ==========================================
@scheduler_fn.on_schedule(
    schedule="0 */3 * * *",  # Every 3 hours (Cloud Scheduler will override for specific tiers)
    timezone=scheduler_fn.Timezone("America/New_York"),
    memory=options.MemoryOption.MB_512,
    timeout_sec=540
)
def check_menu_freshness(event: scheduler_fn.ScheduledEvent) -> None:
    """
    Lightweight check for menu changes across all locations.
    Compares content hashes and triggers targeted scrapes only when changes detected.

    Tiered schedule (configured via Cloud Scheduler):
    - Today/tomorrow: Every 3 hours
    - Days 2-7: Daily at 6am
    - Days 8-30: Sun/Wed/Fri
    """
    from firebase_admin import firestore
    db = firestore.client()

    today = datetime.now(timezone.utc).date()

    # Determine which dates to check based on day of week and time
    dates_to_check = []
    now_hour = datetime.now(timezone.utc).hour
    day_of_week = today.weekday()  # 0=Monday, 6=Sunday

    # Always check today and tomorrow (critical dates)
    dates_to_check.extend([
        today.strftime("%Y-%m-%d"),
        (today + timedelta(days=1)).strftime("%Y-%m-%d")
    ])

    # At 6am (11 UTC typically), also check days 2-7
    if 10 <= now_hour <= 12:  # Around 6am ET
        for i in range(2, 8):
            dates_to_check.append((today + timedelta(days=i)).strftime("%Y-%m-%d"))

    # On Sun/Wed/Fri, check days 8-27 (menus available ~27 days out)
    if day_of_week in [0, 2, 6]:  # Mon, Wed, Sun
        for i in range(8, MENU_LOOKAHEAD_DAYS + 1):
            dates_to_check.append((today + timedelta(days=i)).strftime("%Y-%m-%d"))

    # Remove duplicates
    dates_to_check = list(set(dates_to_check))

    results = {"checked": 0, "changes_detected": 0, "scrapes_triggered": 0}

    for date in dates_to_check:
        for location_id in DINING_LOCATIONS:
            try:
                # Fetch current HTML
                html = fetch_menu_html(location_id, date)
                if not html:
                    continue

                # Compute new hash
                new_hash = compute_menu_hash(html)
                new_tabs = extract_tab_names(html)

                # Get stored metadata
                metadata_ref = db.collection("menu_metadata").document(f"{location_id}_{date}")
                metadata_doc = metadata_ref.get()

                now_iso = datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")

                if metadata_doc.exists:
                    old_data = metadata_doc.to_dict()
                    old_hash = old_data.get("content_hash", "")
                    old_tabs = old_data.get("tab_names", [])

                    if old_hash != new_hash:
                        # Change detected - trigger targeted scrape
                        results["changes_detected"] += 1

                        # Detect what changed
                        changes = detect_changes(
                            {"content_hash": old_hash},
                            {"content_hash": new_hash},
                            old_tabs,
                            new_tabs
                        )

                        # Update metadata
                        metadata_ref.update({
                            "content_hash": new_hash,
                            "tab_names": new_tabs,
                            "last_checked_at": now_iso,
                            "pending_scrape": True,
                            "detected_changes": changes
                        })

                        # Run targeted scrape directly
                        if _run_targeted_scrape(db, location_id, date, changes):
                            results["scrapes_triggered"] += 1
                    else:
                        # No change - just update last_checked_at
                        metadata_ref.update({"last_checked_at": now_iso})
                else:
                    # First time seeing this date - store metadata and trigger initial scrape
                    metadata_ref.set({
                        "location_id": location_id,
                        "date": date,
                        "content_hash": new_hash,
                        "tab_names": new_tabs,
                        "last_checked_at": now_iso,
                        "last_full_scrape": None,
                        "version": 0,
                        "pending_scrape": True
                    })

                    if _run_targeted_scrape(db, location_id, date, [{"change_type": "initial_scrape", "details": "First scrape"}]):
                        results["scrapes_triggered"] += 1

                results["checked"] += 1

            except Exception as e:
                logger.error(f"Error checking freshness for {location_id} on {date}: {e}")

    logger.info(f"Freshness check complete: {results}")


def _run_targeted_scrape(db, location_id: str, date: str, changes: list) -> bool:
    """
    Performs a full scrape with nutrition data for a single location/date.
    Called directly when changes are detected.
    Returns True on success, False on failure.
    """
    try:
        logger.info(f"Starting targeted scrape for {location_id} on {date}")

        # Use the existing scraper with nutrition fetching
        global_memory_cache = {}
        scraper = UNCDiningScraper(location_id, date, db, global_memory_cache)
        data = scraper.scrape()

        if data.get("mealtimes"):
            # Fetch nutrition for all items
            scraper.fetch_all_nutrition(data["mealtimes"], max_workers=3)

            now_iso = datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")

            # Get current version from metadata
            metadata_ref = db.collection("menu_metadata").document(f"{location_id}_{date}")
            metadata_doc = metadata_ref.get()
            current_version = 0
            existing_change_log = []

            if metadata_doc.exists:
                metadata = metadata_doc.to_dict()
                current_version = metadata.get("version", 0)
                existing_change_log = metadata.get("change_log", [])

            new_version = current_version + 1

            # Add timestamp to changes
            timestamped_changes = [
                {**change, "timestamp": now_iso}
                for change in changes
            ]

            # Update the daily menu with freshness metadata
            data["content_hash"] = compute_menu_hash(fetch_menu_html(location_id, date) or "")
            data["last_checked_at"] = now_iso
            data["version"] = new_version
            data["change_log"] = (existing_change_log + timestamped_changes)[-10:]  # Keep last 10 changes

            # Save to Firestore
            doc_ref = db.collection("locations").document(location_id).collection("daily_menus").document(date)
            doc_ref.set(data)

            # Update metadata
            metadata_ref.set({
                "location_id": location_id,
                "date": date,
                "content_hash": data["content_hash"],
                "tab_names": extract_tab_names(fetch_menu_html(location_id, date) or ""),
                "last_checked_at": now_iso,
                "last_full_scrape": now_iso,
                "version": new_version,
                "pending_scrape": False,
                "change_log": data["change_log"]
            }, merge=True)

            logger.info(f"Completed targeted scrape for {location_id} on {date}, version {new_version}")
        else:
            # No mealtimes - location closed or no menu available
            now_iso = datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")

            # Update metadata to reflect no menu
            metadata_ref = db.collection("menu_metadata").document(f"{location_id}_{date}")
            metadata_ref.set({
                "location_id": location_id,
                "date": date,
                "content_hash": "empty",
                "tab_names": [],
                "last_checked_at": now_iso,
                "last_full_scrape": now_iso,
                "pending_scrape": False,
                "is_closed": True
            }, merge=True)

            logger.info(f"Location {location_id} has no menu for {date}")

        return True

    except Exception as e:
        logger.error(f"Error in targeted scrape for {location_id} on {date}: {e}")
        return False


# ==========================================
# HTTP ENDPOINT: Manual Freshness Check
# For testing and manual triggering
# ==========================================
@https_fn.on_request(timeout_sec=540, memory=512)
def check_menu_freshness_http(req: https_fn.Request) -> https_fn.Response:
    """
    HTTP callable function: checks menu freshness across all locations and relevant dates.
    Returns a JSON summary of the results.
    """
    from firebase_admin import firestore
    db = firestore.client()

    try:
        today = datetime.now(timezone.utc).date()
        now_hour = datetime.now(timezone.utc).hour
        day_of_week = today.weekday()  # 0=Monday, 6=Sunday

        logger.info(f"Starting menu freshness check: today={today}, hour={now_hour}, weekday={day_of_week}")

        # Determine dates to check
        dates_to_check = [
            today.strftime("%Y-%m-%d"),
            (today + timedelta(days=1)).strftime("%Y-%m-%d")
        ]
        if 10 <= now_hour <= 12:
            dates_to_check.extend([(today + timedelta(days=i)).strftime("%Y-%m-%d") for i in range(2, 8)])
        if day_of_week in [0, 2, 6]:
            dates_to_check.extend([(today + timedelta(days=i)).strftime("%Y-%m-%d") for i in range(8, MENU_LOOKAHEAD_DAYS + 1)])

        dates_to_check = list(set(dates_to_check))
        logger.info(f"Dates to check: {dates_to_check}")

        results = {"checked": 0, "changes_detected": 0, "scrapes_triggered": 0, "details": []}

        for date in dates_to_check:
            for location_id in DINING_LOCATIONS:
                entry = {"location_id": location_id, "date": date}
                try:
                    logger.info(f"Checking freshness for {location_id} on {date}")

                    # Fetch HTML
                    html = fetch_menu_html(location_id, date)
                    if not html:
                        logger.warning(f"Skipping {location_id} on {date} - failed to fetch HTML")
                        entry["error"] = "Failed to fetch HTML"
                        results["details"].append(entry)
                        continue
                    logger.debug(f"Fetched HTML for {location_id} ({len(html)} bytes)")

                    # Compute hash and extract tabs
                    new_hash = compute_menu_hash(html)
                    new_tabs = extract_tab_names(html)
                    entry["new_hash"] = new_hash
                    entry["new_tabs"] = new_tabs

                    # Fetch stored metadata
                    metadata_ref = db.collection("menu_metadata").document(f"{location_id}_{date}")
                    metadata_doc = metadata_ref.get()
                    now_iso = datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")

                    if metadata_doc.exists:
                        old_data = metadata_doc.to_dict()
                        old_hash = old_data.get("content_hash", "")
                        old_tabs = old_data.get("tab_names", [])

                        entry["has_existing_metadata"] = True
                        entry["old_hash"] = old_hash
                        entry["old_tabs"] = old_tabs

                        if old_hash != new_hash:
                            logger.info(f"Change detected for {location_id} on {date}")
                            results["changes_detected"] += 1

                            changes = detect_changes(
                                {"content_hash": old_hash},
                                {"content_hash": new_hash},
                                old_tabs,
                                new_tabs
                            )
                            entry["detected_changes"] = changes

                            # Update metadata and mark for pending scrape
                            metadata_ref.update({
                                "content_hash": new_hash,
                                "tab_names": new_tabs,
                                "last_checked_at": now_iso,
                                "pending_scrape": True,
                                "detected_changes": changes
                            })

                            # Run targeted scrape
                            if _run_targeted_scrape(db, location_id, date, changes):
                                results["scrapes_triggered"] += 1
                        else:
                            logger.info(f"No change detected for {location_id} on {date}")
                            metadata_ref.update({"last_checked_at": now_iso})
                            entry["hash_matches"] = True
                    else:
                        # First-time scrape
                        logger.info(f"No metadata found for {location_id} on {date} - initial scrape")
                        metadata_ref.set({
                            "location_id": location_id,
                            "date": date,
                            "content_hash": new_hash,
                            "tab_names": new_tabs,
                            "last_checked_at": now_iso,
                            "last_full_scrape": None,
                            "version": 0,
                            "pending_scrape": True
                        })
                        entry["has_existing_metadata"] = False
                        entry["initial_scrape"] = True

                        if _run_targeted_scrape(db, location_id, date, [{"change_type": "initial_scrape", "details": "First scrape"}]):
                            results["scrapes_triggered"] += 1

                    results["checked"] += 1
                    results["details"].append(entry)

                except Exception as e:
                    logger.error(f"Error during freshness check for {location_id} on {date}: {e}", exc_info=True)
                    entry["error"] = str(e)
                    results["details"].append(entry)

        logger.info(f"Menu freshness check complete: {results}")
        return https_fn.Response(
            json.dumps(results, indent=2),
            status=200,
            mimetype="application/json"
        )

    except Exception as e:
        logger.exception("Fatal error during menu freshness check")
        return https_fn.Response(
            json.dumps({"error": str(e)}),
            status=500,
            mimetype="application/json"
        )


# ==========================================
# INITIAL POPULATION: Bulk scrape all dates
# Run once to populate Firestore, then let
# check_menu_freshness maintain it
# ==========================================
@https_fn.on_request(timeout_sec=540, memory=1024)
def populate_all_menus(req: https_fn.Request) -> https_fn.Response:
    """
    One-time bulk population of all menu data for the next 27 days.

    Usage:
      ?start_day=0&end_day=27           - Scrape days 0-27 (default: all)
      ?start_day=0&end_day=9            - Scrape just days 0-9
      ?start_day=10&end_day=19          - Scrape days 10-19
      ?location=chase                   - Scrape only one location (for testing)
      ?skip_existing=true               - Skip dates that already have metadata

    Recommended: Run in batches of ~10 days to avoid timeout:
      curl ".../populate_all_menus?start_day=0&end_day=9"
      curl ".../populate_all_menus?start_day=10&end_day=19"
      curl ".../populate_all_menus?start_day=20&end_day=27"
    """
    from firebase_admin import firestore
    db = firestore.client()

    # Parse arguments
    start_day = int(req.args.get("start_day", 0))
    end_day = int(req.args.get("end_day", MENU_LOOKAHEAD_DAYS))
    target_location = req.args.get("location", "all").lower()
    skip_existing = req.args.get("skip_existing", "false").lower() == "true"

    # Validate
    if start_day < 0 or end_day > MENU_LOOKAHEAD_DAYS or start_day > end_day:
        return https_fn.Response(
            json.dumps({"error": f"Invalid day range. Must be 0-{MENU_LOOKAHEAD_DAYS}"}),
            status=400,
            mimetype="application/json"
        )

    locations_to_scrape = [target_location] if target_location != "all" else DINING_LOCATIONS

    today = datetime.now(timezone.utc).date()
    dates_to_scrape = [
        (today + timedelta(days=i)).strftime("%Y-%m-%d")
        for i in range(start_day, end_day + 1)
    ]

    results = {
        "scraped": [],
        "skipped_existing": [],
        "skipped_empty": [],
        "failed": []
    }

    global_memory_cache = {}

    for date in dates_to_scrape:
        for location_id in locations_to_scrape:
            try:
                # Check if we should skip existing
                if skip_existing:
                    metadata_ref = db.collection("menu_metadata").document(f"{location_id}_{date}")
                    if metadata_ref.get().exists:
                        results["skipped_existing"].append(f"{location_id}_{date}")
                        continue

                # Fetch HTML first to compute hash
                html = fetch_menu_html(location_id, date)
                if not html:
                    results["failed"].append({"location": location_id, "date": date, "error": "Failed to fetch HTML"})
                    continue

                content_hash = compute_menu_hash(html)
                tab_names = extract_tab_names(html)

                # Run the scraper
                scraper = UNCDiningScraper(location_id, date, db, global_memory_cache)
                data = scraper.scrape()

                now_iso = datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")

                if data.get("mealtimes"):
                    # Fetch nutrition
                    scraper.fetch_all_nutrition(data["mealtimes"], max_workers=3)

                    # Add freshness metadata
                    data["content_hash"] = content_hash
                    data["last_checked_at"] = now_iso
                    data["version"] = 1
                    data["change_log"] = [{"change_type": "initial_population", "details": "Bulk import", "timestamp": now_iso}]

                    # Save to Firestore
                    doc_ref = db.collection("locations").document(location_id).collection("daily_menus").document(date)
                    doc_ref.set(data)

                    # Save metadata
                    metadata_ref = db.collection("menu_metadata").document(f"{location_id}_{date}")
                    metadata_ref.set({
                        "location_id": location_id,
                        "date": date,
                        "content_hash": content_hash,
                        "tab_names": tab_names,
                        "last_checked_at": now_iso,
                        "last_full_scrape": now_iso,
                        "version": 1,
                        "pending_scrape": False,
                        "change_log": data["change_log"]
                    })

                    results["scraped"].append(f"{location_id}_{date}")
                    logger.info(f"Populated {location_id} for {date}")
                else:
                    # No menu - mark as closed
                    metadata_ref = db.collection("menu_metadata").document(f"{location_id}_{date}")
                    metadata_ref.set({
                        "location_id": location_id,
                        "date": date,
                        "content_hash": "empty",
                        "tab_names": [],
                        "last_checked_at": now_iso,
                        "last_full_scrape": now_iso,
                        "pending_scrape": False,
                        "is_closed": True
                    })
                    results["skipped_empty"].append(f"{location_id}_{date}")

            except Exception as e:
                logger.error(f"Failed to populate {location_id} for {date}: {e}")
                results["failed"].append({"location": location_id, "date": date, "error": str(e)})

    return https_fn.Response(
        json.dumps({
            "status": "complete",
            "day_range": f"{start_day}-{end_day}",
            "locations": len(locations_to_scrape),
            "summary": {
                "scraped": len(results["scraped"]),
                "skipped_existing": len(results["skipped_existing"]),
                "skipped_empty": len(results["skipped_empty"]),
                "failed": len(results["failed"])
            },
            "details": results
        }, indent=2),
        status=200,
        mimetype="application/json"
    )


# ==========================================
# SCHEDULED FUNCTION: Cleanup Old Menus
# Deletes non-static menus older than 7 days
# ==========================================
@scheduler_fn.on_schedule(
    schedule="0 3 * * *",  # Daily at 3am ET
    timezone=scheduler_fn.Timezone("America/New_York"),
    memory=options.MemoryOption.MB_256,
    timeout_sec=300
)
def cleanup_old_menus(event: scheduler_fn.ScheduledEvent) -> None:
    """
    Deletes menu data older than 7 days to keep the database clean.
    Removes both daily_menus documents and their corresponding menu_metadata.
    """
    from firebase_admin import firestore
    db = firestore.client()

    cutoff_date = (datetime.now(timezone.utc).date() - timedelta(days=7)).strftime("%Y-%m-%d")

    results = {"deleted_menus": 0, "deleted_metadata": 0, "errors": []}

    logger.info(f"Starting cleanup of menus older than {cutoff_date}")

    # Delete old daily_menus from each location
    for location_id in DINING_LOCATIONS:
        try:
            menus_ref = db.collection("locations").document(location_id).collection("daily_menus")

            # Query for documents where the document ID (date) is less than cutoff
            old_menus = menus_ref.where("date", "<", cutoff_date).stream()

            for menu_doc in old_menus:
                try:
                    menu_date = menu_doc.id

                    # Delete the daily menu document
                    menu_doc.reference.delete()
                    results["deleted_menus"] += 1

                    # Delete corresponding metadata
                    metadata_ref = db.collection("menu_metadata").document(f"{location_id}_{menu_date}")
                    if metadata_ref.get().exists:
                        metadata_ref.delete()
                        results["deleted_metadata"] += 1

                    logger.info(f"Deleted menu for {location_id} on {menu_date}")

                except Exception as e:
                    results["errors"].append(f"{location_id}_{menu_doc.id}: {str(e)}")
                    logger.error(f"Error deleting {location_id}_{menu_doc.id}: {e}")

        except Exception as e:
            results["errors"].append(f"{location_id}: {str(e)}")
            logger.error(f"Error querying menus for {location_id}: {e}")

    logger.info(f"Cleanup complete: {results}")
# Carolina Calories backend

Firebase (Cloud Functions for Python 3.13 + Firestore). It syncs UNC dining menus
and nutrition from dining.unc.edu, and estimates nutrition from photos with Gemini.

## How the data is obtained

dining.unc.edu has no API. Three server-rendered sources are used:

| Source | What it gives |
|---|---|
| `/locations/` | Registry of every location, its venue, and whether it has a menu page or links off-site |
| `admin-ajax.php?action=nmc_dining_whats_open_data` (POST `date`) | Open periods for every location on a day, as exact timestamps |
| `/locations/{slug}/` (`?date=` for future days) | Meals, stations, items with allergen and diet tags |
| `recipe.php?recipe={id}` | Full nutrition label and ingredients for one item |

The site sits behind an AWS WAF rate limit. A few hundred quick requests get the IP
blocked (HTTP 403) for several minutes. The client sends requests one at a time,
3.5s apart, and stops the run at the first 403/429. Robots.txt disallows the
`?date=` URLs. Lookahead is kept to one low-volume pass per day, and setting the
`LOOKAHEAD_DAYS` param to `0` turns it off.

Why it's cheap:

- **Hours decide which pages to fetch.** A location with no hours that day is recorded as closed without a request. On a weekend that's about 6 pages instead of 29.
- **Unchanged pages are skipped.** Each menu stores a content hash, and a page whose hash hasn't changed is never rewritten.
- **Nutrition is fetched once per recipe.** It lives in `recipes/` and is refreshed every 30 days. Menus only hold summaries.

Runs can stop early when rate-limited or out of time. Anything written stays.
Menus missing some nutrition are saved with `complete: false`, and the next run
reprocesses them. The first backfill therefore takes a few runs, and after that
each run makes a few dozen requests.

## Functions

| Function | Trigger | Does |
|---|---|---|
| `sync_menus` | 5:30am ET daily | Locations, hours, and menus for today + `LOOKAHEAD_DAYS` (default 7) |
| `refresh_today` | 10:30am, 3:30pm ET | The same, for today only |
| `cleanup_old_data` | 3:15am ET | Deletes menus and hours older than 14 days (recipes are kept) |
| `estimate_nutrition` | Callable, needs auth + App Check | Photo and/or text → one item per food via Gemini; 20/user/day, a scan that finds no food is given back |
| `on_entry_written` | Write to `users/{uid}/entries/*` | Recomputes `users/{uid}/days/{date}` totals from that day's entries |
| `notify_favorites` | 7pm ET daily | Pushes "your favorite is on tomorrow" to users with `prefs.notify_favorites` |
| `delete_account` | Callable, needs auth + App Check + sign-in in the last 10 min (guests exempt) | Deletes `users/{uid}` recursively, `ai_usage/{uid}`, then the auth user |

Each sync writes a report to `sync_runs/`. An error-level `sync finished` log
means something is wrong, for example "markup may have changed". Alert on it in
Cloud Logging.

## Firestore schema

Public collections can be read by signed-in users and are written only by functions.

```
locations/{slug}            name, venue, url, kind: "menu"|"external", active
hours/{yyyy-mm-dd}          date, locations[{slug, name, venue, url, periods[{name, starts_at, ends_at}]}]
menus/{slug}_{yyyy-mm-dd}   location, location_name, venue, date, closed, complete, content_hash,
                            meals[{name, starts_at, ends_at,
                                   stations[{name, items[{id, name, calories, protein_g, carbs_g,
                                                          fat_g, serving_size, allergens[], tags[]}]}]}]
recipes/{id}                name, source: "unc"|"static", serving_size, calories,
                            nutrients{<canonical keys>}, ingredients, allergens[], tags[],
                            search[] (word prefixes for array-contains), fetched_at
static_menus/{slug}         chain menus (Chick-fil-A, Subway, Bojangles): sections[{name, items[...]}]
```

Canonical nutrient keys (see `dining/models.py`): `fat_g saturated_fat_g trans_fat_g
cholesterol_mg sodium_mg carbs_g fiber_g sugars_g added_sugars_g protein_g calcium_mg
iron_mg potassium_mg vitamin_d_mcg`.

Private user data (rules in `/firestore.rules` validate the shapes):

```
users/{uid}                          display_name, birth_year, height_cm,
                                     sex: male|female|other|unspecified,
                                     activity_level: sedentary|light|moderate|active|very_active,
                                     intent: browse|track|goal, onboarded,
                                     goals{mode: maintain|lose|gain|manual, calories, protein_g, carbs_g,
                                           fat_g, weight_kg (target), rate_kg_per_week (-1..1)},
                                     prefs{units: imperial|metric, hide_calories, hide_weight, hide_goals,
                                           diet[], allergens[], emphasis[]: protein|low_fat|low_carb|high_carb
                                           (not both carbs), notify_favorites, location_hints},
                                     tdee{estimate, source: formula|adaptive, updated_at}
users/{uid}/entries/{id}             date, meal, name, servings, calories, nutrients{} (per serving;
                                     a missing key means unknown, not 0), recipe_id?, location?,
                                     serving_size?, planned?, source?: menu|static|custom|ai|quick, logged_at
users/{uid}/days/{yyyy-mm-dd}        server-written totals of eaten entries: calories, nutrients{},
                                     partial[] (nutrients some entries didn't report), meals{name: kcal},
                                     entries, planned, updated_at
users/{uid}/favorites/{id}           name, recipe_id?, location?, source?, added_at
users/{uid}/custom_foods/{id}        name, calories, ...
users/{uid}/weights/{yyyy-mm-dd}     kg, logged_at
users/{uid}/devices/{fid}            platform: ios|android, updated_at (id: Firebase Installation ID)
```

Planned meals are `entries` with `planned: true`. Server-written collections:
`ai_usage/{uid}` (`date, count, limit`; its owner may read it, to show scans left)
and `sync_runs/` (hidden).

In the emulator, start with `AI_FAKE=true` in the environment to get a canned
plate from `estimate_nutrition` instead of calling Gemini.

## Static chain menus

Edit `dining/data/static_menus/*.json`. The next sync publishes only the files
whose content changed.

## Development

```bash
cd functions
python3.13 -m venv venv && venv/bin/pip install -r requirements-dev.txt
venv/bin/python -m pytest                                    # unit tests (fixtures are real saved pages)
venv/bin/python -m dining.cli sync --dry-run --days 0 --budget 120   # live site, in-memory store
```

Emulator tests: the Firestore store, plus the security rules (needs `npm install` in `firestore-tests/` first):

```bash
firebase emulators:exec --only firestore --project demo-carolina-calories "$PWD/functions/venv/bin/python -m pytest functions/tests"
firebase emulators:exec --only firestore --project demo-carolina-calories "$(which node) --test firestore-tests/rules.test.js"
```

If the site changes its markup, save new pages into `tests/fixtures/` (gzipped),
fix `dining/parse.py`, and the tests show exactly what broke.

## Deploying

v4 deploys into the same project as the live v3 app, so every step below is
written to leave v3 untouched. Run them in this order.

1. **Gemini key.** Create a new key restricted to the Generative Language API,
   then `firebase functions:secrets:set GEMINI_API_KEY` and paste it at the prompt.
2. **Rules.** `firebase deploy --only firestore:rules`. The rules keep v3's paths
   (`users/{uid}/logs` and friends, `locations/*/daily_menus`, its profile fields)
   working; see the "v3 app compatibility" rules tests. Check a v3 install still
   loads its log afterwards.
3. **Indexes.** `firebase deploy --only firestore:indexes`. None were deployed
   before v4, so nothing is offered for deletion.
4. **Functions.** `firebase deploy --only functions:v4`. v4 is its own codebase,
   so the deploy never touches (or offers to delete) v3's functions in the
   `default` codebase. The upload skips `serviceAccountKey.json`; keep any other
   credential out of `functions/` or add it to `ignore` in `firebase.json`.
5. **App Check.** Register the iOS app with App Attest (and DeviceCheck) and
   Android with Play Integrity, and add debug tokens for test devices.
   v4's callables enforce App Check in code. **Do not turn on Firestore
   enforcement while v3 is live:** v3 has no App Check and would be locked out.
6. **APNs.** Upload an APNs auth key under Cloud Messaging so favorite alerts
   reach iOS.

Retiring v3 later means dropping `legacyProfileKeys()` and the v3 block in
`firestore.rules`, deleting v3's functions, and only then turning on Firestore
App Check enforcement.

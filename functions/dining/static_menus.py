"""Hand-maintained menus for chains whose nutrition isn't on dining.unc.edu.

Source of truth: dining/data/static_menus/*.json. Edit a file and the next
sync publishes it (only files whose content changed are written). Items also
go into `recipes/` with source="static" so search and favorites treat them
like any other food.
"""

from __future__ import annotations

import hashlib
import json
from datetime import datetime
from pathlib import Path
from typing import Any

from .models import MenuItem, Recipe
from .store import Store, item_summary, recipe_doc

DATA_DIR = Path(__file__).parent / "data" / "static_menus"


def load_static_menus(data_dir: Path = DATA_DIR) -> dict[str, dict[str, Any]]:
    return {p.stem: json.loads(p.read_text()) for p in sorted(data_dir.glob("*.json"))}


def _hash(menu: dict[str, Any]) -> str:
    return hashlib.sha256(json.dumps(menu, sort_keys=True).encode()).hexdigest()


def sync_static_menus(store: Store, now: datetime, data_dir: Path = DATA_DIR) -> int:
    stored = store.static_menu_hashes()
    written = 0
    for slug, menu in load_static_menus(data_dir).items():
        digest = _hash(menu)
        if stored.get(slug) == digest:
            continue
        recipes: dict[str, dict[str, Any]] = {}
        sections = []
        for section in menu["sections"]:
            summaries = []
            for raw in section["items"]:
                item = MenuItem(recipe_id=raw["id"], name=raw["name"], allergens=raw.get("allergens", []), tags=raw.get("tags", []))
                recipe = Recipe(
                    recipe_id=raw["id"],
                    name=raw["name"],
                    serving_size=raw.get("serving_size"),
                    calories=raw.get("calories"),
                    nutrients=raw.get("nutrients", {}),
                )
                recipes[item.recipe_id] = recipe_doc(recipe, item, "static", now)
                summaries.append(item_summary(item, recipes[item.recipe_id]))
            sections.append({"name": section["name"], "items": summaries})
        store.put_recipes(recipes)
        store.put_static_menu(
            slug,
            {
                "location": slug,
                "location_name": menu["name"],
                "venue": menu.get("venue", ""),
                "sections": sections,
                "source": menu.get("source"),
                "notes": menu.get("notes"),
                "content_hash": digest,
                "updated_at": now,
            },
        )
        written += 1
    return written

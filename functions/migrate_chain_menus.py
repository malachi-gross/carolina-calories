#!/usr/bin/env python3
"""
Migration script to convert chain restaurant menus from Dart to Firebase format.

This script generates JSON files that can be imported to Firestore.
Run with: python migrate_chain_menus.py

After generating, upload to Firebase using:
  firebase firestore:import or through Firebase Console
"""

import json
import re
from datetime import datetime
from pathlib import Path

# Base directory for output
OUTPUT_DIR = Path(__file__).parent / "menu_exports"


def generate_recipe_id(location_id: str, item_name: str) -> str:
    """Generate a unique recipe ID for a food item."""
    # Convert to lowercase, replace spaces and special chars with hyphens
    clean_name = re.sub(r"[^a-z0-9]+", "-", item_name.lower()).strip("-")
    return f"{location_id}-{clean_name}"


def create_static_menu_document(
    location_id: str,
    location_name: str,
    mealtimes: list,
) -> dict:
    """Create a Firestore document structure for a static menu."""
    return {
        "location_id": location_id,
        "location_name": location_name,
        "is_static": True,
        "last_updated": datetime.now().isoformat(),
        "mealtimes": mealtimes,
    }


def convert_food_entry_to_item(location_id: str, entry: dict) -> dict:
    """Convert a FoodEntry-like dict to Firebase FoodItem format."""
    nutrition = {}

    if entry.get("calories"):
        nutrition["calories"] = entry["calories"]
    if entry.get("protein"):
        nutrition["protein"] = {"amount": entry["protein"], "unit": "g"}
    if entry.get("carbs"):
        nutrition["total_carbohydrates"] = {"amount": entry["carbs"], "unit": "g"}
    if entry.get("fat"):
        nutrition["total_fat"] = {"amount": entry["fat"], "unit": "g"}
    if entry.get("saturatedFat"):
        nutrition["saturated_fat"] = {"amount": entry["saturatedFat"], "unit": "g"}
    if entry.get("transFat"):
        nutrition["trans_fat"] = {"amount": entry["transFat"], "unit": "g"}
    if entry.get("cholesterol"):
        nutrition["cholesterol"] = {"amount": entry["cholesterol"], "unit": "mg"}
    if entry.get("sodium"):
        nutrition["sodium"] = {"amount": entry["sodium"], "unit": "mg"}
    if entry.get("fiber"):
        nutrition["dietary_fiber"] = {"amount": entry["fiber"], "unit": "g"}
    if entry.get("sugar"):
        nutrition["sugars"] = {"amount": entry["sugar"], "unit": "g"}

    return {
        "name": entry["foodItem"],
        "recipe_id": generate_recipe_id(location_id, entry["foodItem"]),
        "allergens": entry["allergens"],  # To be populated manually later
        "properties": entry["properties"],  # To be populated manually later
        "nutrition": nutrition,
    }


# ============================================================
# CHICK-FIL-A MENU DATA
# ============================================================

CHICK_FIL_A_MENU = {
    "Breakfast": {
        "Biscuits": [
            {"foodItem": "Chick-fil-A® Chicken Biscuit", "calories": 460, "protein": 19, "carbs": 45, "fat": 23, "cholesterol": 45, "fiber": 2, "sugar": 6, "sodium": 1510, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Spicy Chicken Biscuit", "servingSize": "153g", "calories": 450, "protein": 19, "carbs": 44, "fat": 22, "cholesterol": 40, "fiber": 2, "sugar": 5, "sodium": 1570, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Chicken, Egg & Cheese Biscuit", "calories": 550, "protein": 27, "carbs": 48, "fat": 28, "cholesterol": 215, "fiber": 3, "sugar": 7, "sodium": 1870, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Bacon, Egg & Cheese Biscuit", "calories": 420, "protein": 16, "carbs": 38, "fat": 23, "cholesterol": 180, "fiber": 2, "sugar": 5, "sodium": 1290, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Sausage, Egg & Cheese Biscuit", "servingSize": "153g", "calories": 620, "protein": 22, "carbs": 38, "fat": 42, "cholesterol": 205, "fiber": 2, "sugar": 4, "sodium": 1510, "allergens": ["Wheat", "Milk", "Egg", "Soy"]}
        ],
        "Minis & Muffins": [
            {"foodItem": "Chick-fil-A Chick-n-Minis® (4 ct)", "calories": 360, "protein": 20, "carbs": 41, "fat": 13, "cholesterol": 60, "fiber": 2, "sugar": 8, "sodium": 1060, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Chick-fil-A Chick-n-Minis® (10 ct)", "calories": 910, "protein": 49, "carbs": 103, "fat": 34, "cholesterol": 150, "fiber": 6, "sugar": 19, "sodium": 2640, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Chicken, Egg & Cheese Muffin", "calories": 410, "protein": 27, "carbs": 36, "fat": 18, "cholesterol": 215, "fiber": 1, "sugar": 4, "sodium": 1320, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Bacon, Egg & Cheese Muffin", "calories": 300, "protein": 16, "carbs": 28, "fat": 13, "cholesterol": 180, "fiber": 1, "sugar": 2, "sodium": 780, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Sausage, Egg & Cheese Muffin", "calories": 490, "protein": 23, "carbs": 29, "fat": 32, "cholesterol": 205, "fiber": 1, "sugar": 1, "sodium": 1000, "allergens": ["Wheat", "Milk", "Egg", "Soy"]}
        ],
        "Bowls & Burritos": [
            {"foodItem": "Hash Brown Scramble Bowl w Nuggets", "calories": 470, "protein": 29, "carbs": 19, "fat": 30, "cholesterol": 415, "fiber": 2, "sugar": 2, "sodium": 1350, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Hash Brown Scramble Burrito w Nuggets", "calories": 700, "protein": 34, "carbs": 51, "fat": 40, "cholesterol": 415, "fiber": 3, "sugar": 2, "sodium": 1770, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Egg White Grill", "calories": 300, "protein": 27, "carbs": 29, "fat": 8, "cholesterol": 65, "fiber": 1, "sugar": 2, "sodium": 990, "allergens": ["Wheat", "Milk", "Egg", "Soy"]}
        ],
        "Sides": [
            {"foodItem": "Hash Browns", "calories": 270, "protein": 3, "carbs": 23, "fat": 18, "cholesterol": 0, "fiber": 3, "sugar": 0, "sodium": 440, "allergens": []},
            {"foodItem": "Berry Parfait", "calories": 270, "protein": 13, "carbs": 35, "fat": 9, "cholesterol": 20, "fiber": 1, "sugar": 26, "sodium": 85, "allergens": ["Milk"]},
            {"foodItem": "Fruit Cup", "calories": 70, "protein": 1, "carbs": 16, "fat": 0, "cholesterol": 0, "fiber": 2, "sugar": 12, "sodium": 0, "allergens": []}
        ]
    },
    "Entrées": {
        "Signature Sandwiches": [
            {"foodItem": "Honey Pepper Pimento Sandwich w Chick-fil-A® Filet", "calories": 600, "protein": 34, "carbs": 53, "fat": 30, "cholesterol": 100, "fiber": 1, "sugar": 6, "sodium": 1680, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Honey Pepper Pimento Sandwich w Spicy Filet", "calories": 620, "protein": 33, "carbs": 56, "fat": 31, "cholesterol": 95, "fiber": 2, "sugar": 6, "sodium": 1950, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Honey Pepper Pimento Sandwich w Grilled Filet", "calories": 450, "protein": 30, "carbs": 42, "fat": 20, "cholesterol": 100, "fiber": 1, "sugar": 5, "sodium": 940, "allergens": ["Wheat", "Milk", "Egg", "Soy"]}
        ],
        "Classic Sandwiches": [
            {"foodItem": "Chick-fil-A® Chicken Sandwich", "calories": 420, "protein": 29, "carbs": 41, "fat": 18, "cholesterol": 70, "fiber": 1, "sugar": 6, "sodium": 1460, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Chick-fil-A® Deluxe Sandwich", "calories": 490, "protein": 32, "carbs": 43, "fat": 22, "cholesterol": 85, "fiber": 1, "sugar": 7, "sodium": 1700, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Spicy Chicken Sandwich", "calories": 450, "protein": 28, "carbs": 45, "fat": 19, "cholesterol": 65, "fiber": 1, "sugar": 6, "sodium": 1730, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Spicy Deluxe Sandwich", "calories": 540, "protein": 34, "carbs": 47, "fat": 26, "cholesterol": 85, "fiber": 2, "sugar": 7, "sodium": 1880, "allergens": ["Wheat", "Milk", "Egg", "Soy"]}
        ],
        "Grilled Sandwiches": [
            {"foodItem": "Grilled Chicken Sandwich", "calories": 390, "protein": 28, "carbs": 43, "fat": 12, "cholesterol": 75, "fiber": 1, "sugar": 2, "sodium": 770, "allergens": ["Wheat", "Milk", "Soy"]},
            {"foodItem": "Chick-fil-A® Grilled Chicken Club Sandwich", "calories": 520, "protein": 38, "carbs": 45, "fat": 22, "cholesterol": 105, "fiber": 3, "sugar": 2, "sodium": 1130, "allergens": ["Wheat", "Milk", "Egg", "Soy"]}
        ],
        "Nuggets & Strips": [
            {"foodItem": "Chick-fil-A® Nuggets (8 ct)", "calories": 250, "protein": 27, "carbs": 11, "fat": 11, "cholesterol": 85, "fiber": 0, "sugar": 1, "sodium": 1210, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Chick-fil-A® Nuggets (12 ct)", "calories": 380, "protein": 40, "carbs": 16, "fat": 17, "cholesterol": 125, "fiber": 0, "sugar": 1, "sodium": 1820, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Grilled Nuggets (8 ct)", "calories": 130, "protein": 25, "carbs": 1, "fat": 3, "cholesterol": 85, "fiber": 0, "sugar": 0, "sodium": 440, "allergens": ["Milk", "Soy"]},
            {"foodItem": "Grilled Nuggets (12 ct)", "calories": 200, "protein": 38, "carbs": 2, "fat": 4.5, "cholesterol": 130, "fiber": 0, "sugar": 0, "sodium": 660, "allergens": ["Milk", "Soy"]},
            {"foodItem": "Chick-n-Strips® (3 ct)", "calories": 310, "protein": 29, "carbs": 16, "fat": 14, "cholesterol": 75, "fiber": 0, "sugar": 2, "sodium": 870, "allergens": ["Wheat", "Milk", "Egg", "Soy"]}
        ],
        "Wraps": [
            {"foodItem": "Chick-fil-A Cool Wrap®", "calories": 660, "protein": 43, "carbs": 32, "fat": 45, "cholesterol": 110, "fiber": 14, "sugar": 5, "sodium": 1420, "allergens": ["Wheat", "Milk", "Egg", "Soy"]}
        ]
    },
    "Salads": {
        "Cobb Salads": [
            {"foodItem": "Cobb Salad w Nuggets", "calories": 830, "protein": 42, "carbs": 31, "fat": 60, "cholesterol": 230, "fiber": 5, "sugar": 8, "sodium": 2220, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Cobb Salad w Grilled Filet (Cold)", "calories": 690, "protein": 36, "carbs": 22, "fat": 50, "cholesterol": 220, "fiber": 5, "sugar": 8, "sodium": 1390, "allergens": ["Milk", "Egg", "Soy"]},
            {"foodItem": "Cobb Salad w Spicy Grilled Filet (Cold)", "calories": 690, "protein": 34, "carbs": 23, "fat": 51, "cholesterol": 210, "fiber": 6, "sugar": 8, "sodium": 1740, "allergens": ["Milk", "Egg", "Soy"]},
            {"foodItem": "Cobb Salad w Grilled Nuggets", "calories": 710, "protein": 40, "carbs": 22, "fat": 52, "cholesterol": 230, "fiber": 6, "sugar": 8, "sodium": 1450, "allergens": ["Milk", "Egg", "Soy"]},
            {"foodItem": "Cobb Salad w No Chicken", "calories": 580, "protein": 15, "carbs": 21, "fat": 49, "cholesterol": 145, "fiber": 5, "sugar": 7, "sodium": 1010, "allergens": ["Milk", "Egg"]}
        ],
        "Spicy Southwest Salads": [
            {"foodItem": "Spicy Southwest Salad w Spicy Grilled Filet (Cold)", "calories": 680, "protein": 33, "carbs": 27, "fat": 49, "cholesterol": 100, "fiber": 7, "sugar": 7, "sodium": 1570, "allergens": ["Milk", "Soy"]},
            {"foodItem": "Spicy Southwest Salad w Grilled Filet (Cold)", "calories": 680, "protein": 35, "carbs": 26, "fat": 48, "cholesterol": 110, "fiber": 7, "sugar": 7, "sodium": 1220, "allergens": ["Milk", "Soy"]},
            {"foodItem": "Spicy Southwest Salad w Nuggets", "calories": 830, "protein": 40, "carbs": 36, "fat": 58, "cholesterol": 120, "fiber": 7, "sugar": 7, "sodium": 2060, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Spicy Southwest Salad w Grilled Nuggets", "calories": 700, "protein": 39, "carbs": 26, "fat": 49, "cholesterol": 125, "fiber": 7, "sugar": 7, "sodium": 1290, "allergens": ["Milk", "Soy"]},
            {"foodItem": "Spicy Southwest Salad w No Chicken", "calories": 570, "protein": 14, "carbs": 25, "fat": 47, "cholesterol": 35, "fiber": 6, "sugar": 7, "sodium": 850, "allergens": ["Milk"]}
        ],
        "Market Salads": [
            {"foodItem": "Market Salad w Grilled Filet (Cold)", "calories": 550, "protein": 28, "carbs": 42, "fat": 31, "cholesterol": 80, "fiber": 5, "sugar": 26, "sodium": 1010, "allergens": ["Milk", "Soy"]},
            {"foodItem": "Market Salad w Spicy Grilled Filet (Cold)", "calories": 540, "protein": 26, "carbs": 42, "fat": 31, "cholesterol": 70, "fiber": 6, "sugar": 27, "sodium": 1360, "allergens": ["Milk", "Soy"]},
            {"foodItem": "Market Salad w Nuggets", "calories": 690, "protein": 34, "carbs": 51, "fat": 40, "cholesterol": 90, "fiber": 5, "sugar": 27, "sodium": 1850, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Market Salad w Grilled Nuggets", "calories": 570, "protein": 32, "carbs": 41, "fat": 32, "cholesterol": 95, "fiber": 6, "sugar": 27, "sodium": 1080, "allergens": ["Milk", "Soy"]},
            {"foodItem": "Market Salad w No Chicken", "calories": 440, "protein": 7, "carbs": 40, "fat": 29, "cholesterol": 10, "fiber": 5, "sugar": 26, "sodium": 640, "allergens": ["Milk"]}
        ]
    },
    "Sides": {
        "Regular Sides": [
            {"foodItem": "Pimento Cheese Side", "calories": 600, "protein": 19, "carbs": 16, "fat": 50, "cholesterol": 115, "fiber": 1, "sugar": 3, "sodium": 1120, "allergens": ["Milk"]},
            {"foodItem": "Chick-fil-A Waffle Potato Fries®", "calories": 420, "protein": 5, "carbs": 45, "fat": 24, "cholesterol": 0, "fiber": 4, "sugar": 0, "sodium": 240, "allergens": []},
            {"foodItem": "Mac & Cheese", "calories": 450, "protein": 20, "carbs": 28, "fat": 29, "cholesterol": 70, "fiber": 3, "sugar": 3, "sodium": 1190, "allergens": ["Wheat", "Milk", "Egg"]},
            {"foodItem": "Waffle Potato Chips", "calories": 220, "protein": 3, "carbs": 25, "fat": 13, "cholesterol": 0, "fiber": 2, "sugar": 0, "sodium": 250, "allergens": []},
            {"foodItem": "Side Salad", "calories": 470, "protein": 6, "carbs": 57, "fat": 4, "cholesterol": 28, "fiber": 4, "sugar": 45, "sodium": 0, "allergens": ["Milk"]},
            {"foodItem": "Kale Crunch Side", "calories": 170, "protein": 4, "carbs": 13, "fat": 12, "cholesterol": 0, "fiber": 4, "sugar": 8, "sodium": 250, "allergens": []}
        ],
        "Soups": [
            {"foodItem": "Chicken Noodle Soup", "calories": 170, "protein": 10, "carbs": 25, "fat": 4, "cholesterol": 30, "fiber": 1, "sugar": 1, "sodium": 1220, "allergens": ["Wheat", "Egg"]},
            {"foodItem": "Chicken Tortilla Soup", "calories": 340, "protein": 24, "carbs": 38, "fat": 11, "cholesterol": 50, "fiber": 4, "sugar": 17, "sodium": 1070, "allergens": ["Milk", "Soy"]}
        ],
        "Healthy Options": [
            {"foodItem": "Fruit Cup", "calories": 70, "protein": 1, "carbs": 16, "fat": 0, "cholesterol": 0, "fiber": 2, "sugar": 12, "sodium": 0, "allergens": []},
            {"foodItem": "Berry Parfait", "calories": 270, "protein": 13, "carbs": 35, "fat": 9, "cholesterol": 20, "fiber": 1, "sugar": 26, "sodium": 85, "allergens": ["Milk"]},
            {"foodItem": "Buddy Fruits® Apple Sauce", "calories": 45, "protein": 0, "carbs": 12, "fat": 0, "cholesterol": 0, "fiber": 1, "sugar": 8, "sodium": 0, "allergens": []}
        ]
    },
    "Kids Meals": {
        "Entrées": [
            {"foodItem": "5 Ct Nuggets Kid's Meal", "calories": 160, "protein": 17, "carbs": 7, "fat": 7, "cholesterol": 50, "fiber": 0, "sugar": 1, "sodium": 760, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "2 Ct Chick-n-Strips™ Kid's Meal", "calories": 200, "protein": 19, "carbs": 11, "fat": 9, "cholesterol": 50, "fiber": 0, "sugar": 1, "sodium": 580, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "5 Ct Grilled Nuggets Kid's Meal", "calories": 80, "protein": 16, "carbs": 1, "fat": 2, "cholesterol": 55, "fiber": 0, "sugar": 0, "sodium": 270, "allergens": ["Milk", "Soy"]}
        ]
    },
    "Treats": {
        "Frosted Beverages": [
            {"foodItem": "Frosted Lemonade", "calories": 320, "protein": 6, "carbs": 65, "fat": 6, "cholesterol": 25, "fiber": 0, "sugar": 63, "sodium": 120, "allergens": ["Milk"]},
            {"foodItem": "Frosted Lemonade w Diet Lemonade", "calories": 250, "protein": 6, "carbs": 46, "fat": 6, "cholesterol": 25, "fiber": 0, "sugar": 43, "sodium": 125, "allergens": ["Milk"]},
            {"foodItem": "Banana Frosted Coffee", "calories": 480, "protein": 8, "carbs": 94, "fat": 9, "cholesterol": 25, "fiber": 1, "sugar": 74, "sodium": 180, "allergens": ["Milk"]},
            {"foodItem": "Frosted Coffee", "calories": 230, "protein": 6, "carbs": 39, "fat": 6, "cholesterol": 25, "fiber": 0, "sugar": 39, "sodium": 125, "allergens": ["Milk"]}
        ],
        "Baked Treats": [
            {"foodItem": "Chocolate Chunk Cookie", "calories": 370, "protein": 5, "carbs": 49, "fat": 17, "cholesterol": 15, "fiber": 2, "sugar": 32, "sodium": 230, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Chocolate Fudge Brownie", "calories": 370, "protein": 4, "carbs": 47, "fat": 21, "cholesterol": 65, "fiber": 2, "sugar": 35, "sodium": 140, "allergens": ["Wheat", "Milk", "Egg", "Soy"]}
        ],
        "Milkshakes": [
            {"foodItem": "Banana Pudding Milkshake", "calories": 700, "protein": 12, "carbs": 117, "fat": 22, "cholesterol": 80, "fiber": 1, "sugar": 97, "sodium": 370, "allergens": ["Wheat", "Milk", "Egg", "Soy"]},
            {"foodItem": "Cookies & Cream Milkshake", "calories": 630, "protein": 13, "carbs": 90, "fat": 26, "cholesterol": 90, "fiber": 1, "sugar": 84, "sodium": 440, "allergens": ["Wheat", "Milk", "Soy"]},
            {"foodItem": "Chocolate Milkshake", "calories": 590, "protein": 12, "carbs": 90, "fat": 22, "cholesterol": 85, "fiber": 1, "sugar": 87, "sodium": 360, "allergens": ["Milk"]},
            {"foodItem": "Strawberry Milkshake", "calories": 590, "protein": 11, "carbs": 93, "fat": 20, "cholesterol": 80, "fiber": 1, "sugar": 88, "sodium": 410, "allergens": ["Milk"]},
            {"foodItem": "Vanilla Milkshake", "calories": 580, "protein": 13, "carbs": 82, "fat": 23, "cholesterol": 90, "fiber": 1, "sugar": 80, "sodium": 390, "allergens": ["Milk"]}
        ],
        "Ice Cream": [
            {"foodItem": "Chick-fil-A® Icedream® Cone", "calories": 180, "protein": 4, "carbs": 32, "fat": 4, "cholesterol": 15, "fiber": 0, "sugar": 25, "sodium": 90, "allergens": ["Wheat", "Milk", "Soy"]},
            {"foodItem": "Chick-fil-A® Icedream® Cup", "calories": 140, "protein": 4, "carbs": 24, "fat": 4, "cholesterol": 15, "fiber": 0, "sugar": 24, "sodium": 75, "allergens": ["Milk"]}
        ]
    },
    "Dipping Sauces": {
        "Sauces": [
            {"foodItem": "Barbeque Sauce", "calories": 45, "protein": 0, "carbs": 11, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 9, "sodium": 200, "allergens": []},
            {"foodItem": "Chick-fil-A® Sauce", "calories": 140, "protein": 0, "carbs": 6, "fat": 13, "cholesterol": 10, "fiber": 0, "sugar": 6, "sodium": 170, "allergens": ["Egg", "Soy"]},
            {"foodItem": "Garden Herb Ranch Sauce", "calories": 140, "protein": 1, "carbs": 1, "fat": 15, "cholesterol": 10, "fiber": 0, "sugar": 1, "sodium": 220, "allergens": ["Milk", "Egg"]},
            {"foodItem": "Honey Mustard Sauce", "calories": 50, "protein": 0, "carbs": 11, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 10, "sodium": 160, "allergens": []},
            {"foodItem": "Polynesian Sauce", "calories": 110, "protein": 0, "carbs": 14, "fat": 6, "cholesterol": 0, "fiber": 0, "sugar": 13, "sodium": 210, "allergens": ["Soy"]},
            {"foodItem": "Sweet & Spicy Sriracha Sauce", "calories": 45, "protein": 0, "carbs": 11, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 10, "sodium": 380, "allergens": ["Wheat", "Soy"]},
            {"foodItem": "Zesty Buffalo Sauce", "calories": 25, "protein": 0, "carbs": 1, "fat": 2.5, "cholesterol": 5, "fiber": 0, "sugar": 0, "sodium": 570, "allergens": []},
            {"foodItem": "Honey Roasted BBQ Sauce", "calories": 60, "protein": 0, "carbs": 3, "fat": 5, "cholesterol": 5, "fiber": 0, "sugar": 2, "sodium": 75, "allergens": ["Egg", "Soy"]}
        ]
    }
}

# ============================================================
# SUBWAY MENU DATA (simplified - key items)
# ============================================================

SUBWAY_MENU = {
  "Sandwiches": {
    "Cheesesteaks": [
      {"foodItem": "6\" Steak Philly", "servingSize": "192g", "calories": 510, "protein": 28, "carbs": 43, "fat": 25, "cholesterol": 85, "fiber": 2, "sugar": 5, "sodium": 1320, "allergens": ["Wheat", "Milk"]},
      {"foodItem": "6\" Chipotle Philly", "servingSize": "198g", "calories": 490, "protein": 30, "carbs": 44, "fat": 22, "cholesterol": 90, "fiber": 2, "sugar": 4, "sodium": 1440, "allergens": ["Wheat", "Milk", "Egg"]},
      {"foodItem": "6\" Cheesy Garlic Steak", "servingSize": "199g", "calories": 510, "protein": 26, "carbs": 49, "fat": 23, "cholesterol": 70, "fiber": 3, "sugar": 5, "sodium": 1190, "allergens": ["Wheat", "Milk"]}
    ],
    "Chicken": [
      {"foodItem": "6\" Grilled Chicken", "servingSize": "247g", "calories": 510, "protein": 25, "carbs": 43, "fat": 24, "cholesterol": 85, "fiber": 3, "sugar": 5, "sodium": 830, "allergens": ["Wheat", "Soys"]},
      {"foodItem": "6\" Chicken & Bacon Ranch", "servingSize": "262g", "calories": 580, "protein": 25, "carbs": 44, "fat": 29, "cholesterol": 105, "fiber": 3, "sugar": 5, "sodium": 1230, "allergens": ["Wheat", "Soys", "Milk", "Egg"]},
      {"foodItem": "6\" Spicy Nacho Chicken", "servingSize": "203g", "calories": 440, "protein": 25, "carbs": 49, "fat": 17, "cholesterol": 65, "fiber": 3, "sugar": 4, "sodium": 1280, "allergens": ["Wheat", "Soys", "Milk"]},
      {"foodItem": "6\" Honey Mustard BBQ Chicken", "servingSize": "273g", "calories": 510, "protein": 30, "carbs": 53, "fat": 20, "cholesterol": 85, "fiber": 3, "sugar": 13, "sodium": 1350, "allergens": ["Wheat", "Soys", "Egg"]},
      {"foodItem": "6\" Sweet Onion Teriyaki Chicken", "servingSize": "256g", "calories": 430, "protein": 29, "carbs": 55, "fat": 11, "cholesterol": 70, "fiber": 4, "sugar": 20, "sodium": 1250, "allergens": ["Wheat", "Soys", "Sesame"]}
    ],
    "Italians": [
      {"foodItem": "6\" B.M.T.®", "servingSize": "240g", "calories": 610, "protein": 20, "carbs": 44, "fat": 36, "cholesterol": 80, "fiber": 3, "sugar": 6, "sodium": 1500, "allergens": ["Wheat"]},
      {"foodItem": "6\" Spicy Italian", "servingSize": "239g", "calories": 680, "protein": 20, "carbs": 44, "fat": 44, "cholesterol": 95, "fiber": 3, "sugar": 6, "sodium": 1690, "allergens": ["Wheat"]},
      {"foodItem": "6\" 5 Meat Italian", "servingSize": "303g", "calories": 680, "protein": 20, "carbs": 46, "fat": 37, "cholesterol": 110, "fiber": 3, "sugar": 7, "sodium": 1940, "allergens": ["Wheat"]},
      {"foodItem": "6\" Meatball Marinara", "servingSize": "239g", "calories": 570, "protein": 20, "carbs": 53, "fat": 28, "cholesterol": 60, "fiber": 5, "sugar": 9, "sodium": 1370, "allergens": ["Wheat", "Milk", "Soys"]},
      {"foodItem": "6\" Meatball Pepperoni", "servingSize": "268g", "calories": 690, "protein": 33, "carbs": 56, "fat": 38, "cholesterol": 85, "fiber": 5, "sugar": 9, "sodium": 1860, "allergens": ["Wheat", "Milk", "Soys"]}
    ],
    "Deli Classics": [
      {"foodItem": "6\" Oven-Roasted Turkey", "servingSize": "233g", "calories": 480, "protein": 23, "carbs": 42, "fat": 23, "cholesterol": 55, "fiber": 2, "sugar": 5, "sodium": 1150, "allergens": ["Wheat"]},
      {"foodItem": "6\" Black Forest Ham", "servingSize": "233g", "calories": 490, "protein": 23, "carbs": 44, "fat": 23, "cholesterol": 60, "fiber": 2, "sugar": 6, "sodium": 1190, "allergens": ["Wheat"]},
      {"foodItem": "6\" Roast Beef", "servingSize": "247g", "calories": 500, "protein": 24, "carbs": 44, "fat": 23, "cholesterol": 65, "fiber": 2, "sugar": 6, "sodium": 1120, "allergens": ["Wheat"]},
      {"foodItem": "6\" Cold Cut Combo®", "servingSize": "240g", "calories": 530, "protein": 21, "carbs": 43, "fat": 29, "cholesterol": 75, "fiber": 2, "sugar": 5, "sodium": 1320, "allergens": ["Wheat"]},
      {"foodItem": "6\" Tuna", "servingSize": "236g", "calories": 570, "protein": 20, "carbs": 42, "fat": 33, "cholesterol": 60, "fiber": 2, "sugar": 5, "sodium": 950, "allergens": ["Wheat", "Egg", "Fish", "Soys"]},
      {"foodItem": "6\" Veggie Delite®", "servingSize": "191g", "calories": 320, "protein": 10, "carbs": 41, "fat": 10, "cholesterol": 20, "fiber": 3, "sugar": 5, "sodium": 600, "allergens": ["Wheat"]}
    ],
    "Clubs": [
      {"foodItem": "6\" All American Club®", "servingSize": "242g", "calories": 540, "protein": 27, "carbs": 45, "fat": 28, "cholesterol": 75, "fiber": 3, "sugar": 6, "sodium": 1520, "allergens": ["Wheat"]},
      {"foodItem": "6\" Subway Club®", "servingSize": "263g", "calories": 500, "protein": 31, "carbs": 43, "fat": 24, "cholesterol": 75, "fiber": 4, "sugar": 8, "sodium": 1520, "allergens": ["Wheat"]}
    ],
    "Local Favorites": [
      {"foodItem": "6\" Big Hot Pastrami", "servingSize": "232g", "calories": 550, "protein": 30, "carbs": 44, "fat": 30, "cholesterol": 90, "fiber": 3, "sugar": 6, "sodium": 2070, "allergens": ["Wheat"]},
      {"foodItem": "6\" B.L.T.", "servingSize": "171g", "calories": 480, "protein": 15, "carbs": 42, "fat": 26, "cholesterol": 40, "fiber": 2, "sugar": 5, "sodium": 800, "allergens": ["Wheat"]},
      {"foodItem": "6\" Buffalo Chicken", "servingSize": "288g", "calories": 510, "protein": 25, "carbs": 55, "fat": 19, "cholesterol": 80, "fiber": 3, "sugar": 7, "sodium": 1780, "allergens": ["Wheat", "Soys"]},
      {"foodItem": "6\" Oven-Roasted Turkey & Ham", "servingSize": "233g", "calories": 480, "protein": 22, "carbs": 41, "fat": 23, "cholesterol": 55, "fiber": 2, "sugar": 5, "sodium": 1140, "allergens": ["Wheat"]},
      {"foodItem": "6\" Pizza Sub", "servingSize": "177g", "calories": 490, "protein": 20, "carbs": 45, "fat": 25, "cholesterol": 60, "fiber": 3, "sugar": 7, "sodium": 1340, "allergens": ["Wheat", "Milk"]},
      {"foodItem": "6\" Veggie Patty", "servingSize": "263g", "calories": 470, "protein": 20, "carbs": 58, "fat": 19, "cholesterol": 20, "fiber": 8, "sugar": 6, "sodium": 1100, "allergens": ["Wheat", "Egg", "Milk", "Soys"]}
    ]
  },
  "Wraps": {
    "Cheesesteaks": [
      {"foodItem": "Steak Philly", "servingSize": "295g", "calories": 710, "protein": 30, "carbs": 58, "fat": 32, "cholesterol": 140, "fiber": 4, "sugar": 6, "sodium": 1970, "allergens": ["Wheat", "Milk"]},
      {"foodItem": "Chipotle Philly", "servingSize": "300g", "calories": 700, "protein": 32, "carbs": 57, "fat": 35, "cholesterol": 145, "fiber": 4, "sugar": 6, "sodium": 2090, "allergens": ["Wheat", "Milk", "Egg"]},
      {"foodItem": "Cheesy Garlic Steak", "servingSize": "302g", "calories": 710, "protein": 30, "carbs": 60, "fat": 33, "cholesterol": 125, "fiber": 4, "sugar": 7, "sodium": 1840, "allergens": ["Wheat", "Milk"]}
    ],
    "Chicken": [
      {"foodItem": "Grilled Chicken", "servingSize": "349g", "calories": 680, "protein": 48, "carbs": 57, "fat": 31, "cholesterol": 135, "fiber": 5, "sugar": 7, "sodium": 1240, "allergens": ["Wheat", "Soys"]},
      {"foodItem": "Chicken & Bacon Ranch", "servingSize": "367g", "calories": 830, "protein": 56, "carbs": 56, "fat": 42, "cholesterol": 170, "fiber": 5, "sugar": 7, "sodium": 1850, "allergens": ["Wheat", "Soys", "Milk", "Egg"]},
      {"foodItem": "Spicy Nacho Chicken", "servingSize": "294g", "calories": 610, "protein": 40, "carbs": 58, "fat": 24, "cholesterol": 115, "fiber": 5, "sugar": 6, "sodium": 1730, "allergens": ["Wheat", "Soys", "Milk"]},
      {"foodItem": "Honey Mustard BBQ Chicken", "servingSize": "363g", "calories": 680, "protein": 46, "carbs": 63, "fat": 27, "cholesterol": 135, "fiber": 5, "sugar": 15, "sodium": 1800, "allergens": ["Wheat", "Soys", "Egg"]},
      {"foodItem": "Sweet Onion Teriyaki Chicken", "servingSize": "360g", "calories": 620, "protein": 45, "carbs": 76, "fat": 16, "cholesterol": 120, "fiber": 6, "sugar": 22, "sodium": 1690, "allergens": ["Wheat", "Soys", "Sesame"]}
    ],
    "Italians": [
      {"foodItem": "B.M.T.", "servingSize": "310g", "calories": 810, "protein": 35, "carbs": 58, "fat": 47, "cholesterol": 125, "fiber": 5, "sugar": 7, "sodium": 2110, "allergens": ["Wheat"]},
      {"foodItem": "Spicy Italian", "servingSize": "318g", "calories": 910, "protein": 34, "carbs": 58, "fat": 58, "cholesterol": 145, "fiber": 5, "sugar": 7, "sodium": 2360, "allergens": ["Wheat"]},
      {"foodItem": "5 Meat Italian", "servingSize": "450g", "calories": 1010, "protein": 39, "carbs": 69, "fat": 56, "cholesterol": 195, "fiber": 5, "sugar": 9, "sodium": 2670, "allergens": ["Wheat"]},
      {"foodItem": "Meatball Marinara", "servingSize": "397g", "calories": 890, "protein": 40, "carbs": 78, "fat": 49, "cholesterol": 95, "fiber": 7, "sugar": 13, "sodium": 1950, "allergens": ["Wheat", "Milk", "Soys"]},
      {"foodItem": "Meatball Pepperoni", "servingSize": "433g", "calories": 1060, "protein": 47, "carbs": 83, "fat": 63, "cholesterol": 135, "fiber": 8, "sugar": 14, "sodium": 2730, "allergens": ["Wheat", "Milk", "Soys"]}
    ],
    "Deli Classics": [
      {"foodItem": "Oven-Roasted Turkey", "servingSize": "309g", "calories": 610, "protein": 38, "carbs": 53, "fat": 27, "cholesterol": 85, "fiber": 4, "sugar": 6, "sodium": 1660, "allergens": ["Wheat"]},
      {"foodItem": "Black Forest Ham", "servingSize": "309g", "calories": 630, "protein": 36, "carbs": 55, "fat": 28, "cholesterol": 85, "fiber": 4, "sugar": 7, "sodium": 1740, "allergens": ["Wheat"]},
      {"foodItem": "Roast Beef", "servingSize": "337g", "calories": 660, "protein": 48, "carbs": 55, "fat": 27, "cholesterol": 100, "fiber": 4, "sugar": 7, "sodium": 1600, "allergens": ["Wheat"]},
      {"foodItem": "Cold Cut Combo", "servingSize": "323g", "calories": 720, "protein": 32, "carbs": 55, "fat": 40, "cholesterol": 125, "fiber": 4, "sugar": 6, "sodium": 1990, "allergens": ["Wheat"]},
      {"foodItem": "Tuna", "servingSize": "230g", "calories": 900, "protein": 36, "carbs": 52, "fat": 59, "cholesterol": 100, "fiber": 4, "sugar": 6, "sodium": 1310, "allergens": ["Wheat", "Egg", "Fish", "Soys"]},
      {"foodItem": "Veggie Delite", "servingSize": "210g", "calories": 400, "protein": 15, "carbs": 53, "fat": 13, "cholesterol": 20, "fiber": 4, "sugar": 6, "sodium": 690, "allergens": ["Wheat"]}
    ],
    "Clubs": [
      {"foodItem": "All American Club", "servingSize": "333g", "calories": 760, "protein": 44, "carbs": 57, "fat": 39, "cholesterol": 120, "fiber": 5, "sugar": 7, "sodium": 2220, "allergens": ["Wheat"]},
      {"foodItem": "Subway Club", "servingSize": "374g", "calories": 690, "protein": 48, "carbs": 58, "fat": 30, "cholesterol": 125, "fiber": 6, "sugar": 10, "sodium": 2300, "allergens": ["Wheat"]}
    ],
    "Protein Pockets": [
      {"foodItem": "Baja Chicken", "servingSize": "184g", "calories": 330, "protein": 24, "carbs": 30, "fat": 13, "cholesterol": 70, "fiber": 2, "sugar": 2, "sodium": 750, "allergens": []},
      {"foodItem": "Italian Trio", "servingSize": "192g", "calories": 480, "protein": 22, "carbs": 32, "fat": 29, "cholesterol": 80, "fiber": 2, "sugar": 3, "sodium": 1580, "allergens": []},
      {"foodItem": "Peppercorn Ranch Chicken", "servingSize": "190g", "calories": 330, "protein": 24, "carbs": 30, "fat": 13, "cholesterol": 70, "fiber": 2, "sugar": 2, "sodium": 800, "allergens": []},
      {"foodItem": "Turkey & Ham", "servingSize": "193g", "calories": 320, "protein": 21, "carbs": 32, "fat": 11, "cholesterol": 50, "fiber": 2, "sugar": 3, "sodium": 1260, "allergens": []}
    ]
  },
  "Salads": {
    "Cheesesteaks": [
      {"foodItem": "Steak Philly", "servingSize": "409g", "calories": 450, "protein": 26, "carbs": 16, "fat": 35, "cholesterol": 115, "fiber": 4, "sugar": 6, "sodium": 1080, "allergens": ["Milk"]},
      {"foodItem": "Chipotle Philly", "servingSize": "415g", "calories": 400, "protein": 25, "carbs": 15, "fat": 28, "cholesterol": 95, "fiber": 4, "sugar": 5, "sodium": 1260, "allergens": ["Milk", "Egg"]},
      {"foodItem": "Cheesy Garlic Steak", "servingSize": "434g", "calories": 460, "protein": 23, "carbs": 21, "fat": 32, "cholesterol": 80, "fiber": 5, "sugar": 6, "sodium": 1180, "allergens": ["Milk"]}
    ],
    "Chicken": [
      {"foodItem": "Grilled Chicken", "servingSize": "415g", "calories": 440, "protein": 34, "carbs": 15, "fat": 29, "cholesterol": 110, "fiber": 5, "sugar": 6, "sodium": 1020, "allergens": ["Soys"]},
      {"foodItem": "Chicken & Bacon Ranch", "servingSize": "430g", "calories": 490, "protein": 35, "carbs": 16, "fat": 33, "cholesterol": 125, "fiber": 4, "sugar": 6, "sodium": 1220, "allergens": ["Soys", "Milk", "Egg"]},
      {"foodItem": "Spicy Nacho Chicken", "servingSize": "420g", "calories": 320, "protein": 20, "carbs": 20, "fat": 19, "cholesterol": 65, "fiber": 4, "sugar": 5, "sodium": 1220, "allergens": ["Soys", "Milk"]},
      {"foodItem": "Honey Mustard BBQ Chicken", "servingSize": "454g", "calories": 420, "protein": 25, "carbs": 24, "fat": 24, "cholesterol": 90, "fiber": 4, "sugar": 13, "sodium": 1280, "allergens": ["Soys", "Egg"]},
      {"foodItem": "Sweet Onion Teriyaki Chicken", "servingSize": "423g", "calories": 300, "protein": 22, "carbs": 27, "fat": 10, "cholesterol": 70, "fiber": 4, "sugar": 18, "sodium": 1100, "allergens": ["Soys", "Sesame", "Wheat"]}
    ],
    "Italians": [
      {"foodItem": "B.M.T.", "servingSize": "407g", "calories": 540, "protein": 22, "carbs": 16, "fat": 46, "cholesterol": 90, "fiber": 4, "sugar": 6, "sodium": 1250, "allergens": []},
      {"foodItem": "Spicy Italian", "servingSize": "407g", "calories": 610, "protein": 22, "carbs": 16, "fat": 54, "cholesterol": 100, "fiber": 4, "sugar": 6, "sodium": 1450, "allergens": []},
      {"foodItem": "5 Meat Italian", "servingSize": "471g", "calories": 610, "protein": 35, "carbs": 18, "fat": 47, "cholesterol": 120, "fiber": 4, "sugar": 7, "sodium": 1690, "allergens": []},
      {"foodItem": "Meatball Marinara", "servingSize": "484g", "calories": 530, "protein": 23, "carbs": 28, "fat": 39, "cholesterol": 60, "fiber": 6, "sugar": 11, "sodium": 1360, "allergens": ["Milk", "Soys", "Wheat"]},
      {"foodItem": "Meatball Pepperoni", "servingSize": "502g", "calories": 610, "protein": 20, "carbs": 29, "fat": 47, "cholesterol": 80, "fiber": 6, "sugar": 11, "sodium": 1650, "allergens": ["Milk", "Soys", "Wheat"]}
    ],
    "Deli Classics": [
      {"foodItem": "Oven-Roasted Turkey", "servingSize": "400g", "calories": 410, "protein": 21, "carbs": 14, "fat": 33, "cholesterol": 65, "fiber": 3, "sugar": 6, "sodium": 910, "allergens": []},
      {"foodItem": "Black Forest Ham", "servingSize": "400g", "calories": 420, "protein": 20, "carbs": 16, "fat": 33, "cholesterol": 65, "fiber": 3, "sugar": 7, "sodium": 950, "allergens": []},
      {"foodItem": "Roast Beef", "servingSize": "415g", "calories": 440, "protein": 26, "carbs": 16, "fat": 33, "cholesterol": 80, "fiber": 3, "sugar": 7, "sodium": 880, "allergens": []},
      {"foodItem": "Cold Cut Combo", "servingSize": "408g", "calories": 470, "protein": 20, "carbs": 15, "fat": 39, "cholesterol": 85, "fiber": 3, "sugar": 6, "sodium": 1150, "allergens": []},
      {"foodItem": "Tuna", "servingSize": "390g", "calories": 410, "protein": 20, "carbs": 14, "fat": 33, "cholesterol": 60, "fiber": 3, "sugar": 5, "sodium": 950, "allergens": ["Egg", "Fish", "Soys"]},
      {"foodItem": "Veggie Delite", "servingSize": "316g", "calories": 150, "protein": 10, "carbs": 13, "fat": 5, "cholesterol": 20, "fiber": 3, "sugar": 5, "sodium": 320, "allergens": []}
    ]
  },
  "Desserts & Sides": {
    "Cookies & Sides": [
      {"foodItem": "Chocolate Chip Cookie", "servingSize": "45g", "calories": 210, "protein": 2, "carbs": 30, "fat": 10, "cholesterol": 10, "fiber": 1, "sugar": 18, "sodium": 120, "allergens": ["Wheat", "Egg", "Milk", "Soys"]},
      {"foodItem": "Double Chocolate Cookie", "servingSize": "45g", "calories": 210, "protein": 2, "carbs": 29, "fat": 9, "cholesterol": 15, "fiber": 1, "sugar": 20, "sodium": 125, "allergens": ["Wheat", "Egg", "Milk", "Soys"]},
      {"foodItem": "Oatmeal Raisin Cookie", "servingSize": "45g", "calories": 200, "protein": 2, "carbs": 30, "fat": 8, "cholesterol": 15, "fiber": 1, "sugar": 16, "sodium": 110, "allergens": ["Wheat", "Egg", "Milk", "Soys"]},
      {"foodItem": "Naturally Flavored Raspberry Cheesecake Cookie", "servingSize": "45g", "calories": 210, "protein": 2, "carbs": 29, "fat": 9, "cholesterol": 15, "fiber": 0, "sugar": 16, "sodium": 115, "allergens": ["Wheat", "Egg", "Milk", "Soys"]},
      {"foodItem": "White Chip Macadamia Nut Cookie", "servingSize": "45g", "calories": 210, "protein": 2, "carbs": 28, "fat": 10, "cholesterol": 15, "fiber": 1, "sugar": 17, "sodium": 125, "allergens": ["Wheat", "Egg", "Milk", "Soys", "Tree Nuts"]},
      {"foodItem": "Applesauce", "servingSize": "90g", "calories": 70, "protein": 0, "carbs": 16, "fat": 0, "cholesterol": 0, "fiber": 1, "sugar": 13, "sodium": 0, "allergens": []},
      {"foodItem": "Hash Browns", "servingSize": "108g", "calories": 190, "protein": 3, "carbs": 24, "fat": 9, "cholesterol": 0, "fiber": 3, "sugar": 1, "sodium": 600, "allergens": []},
      {"foodItem": "Cookie, Footlong Chocolate Chip", "servingSize": "181g", "calories": 690, "protein": 14, "carbs": 101, "fat": 28, "cholesterol": 61, "fiber": 4, "sugar": 50, "sodium": 1330, "allergens": ["Wheat", "Egg", "Milk", "Soys"]}
    ],
    "Soups": [
      {"foodItem": "Broccoli Cheddar", "servingSize": "227g", "calories": 200, "protein": 9, "carbs": 16, "fat": 13, "cholesterol": 45, "fiber": 2, "sugar": 5, "sodium": 960, "allergens": ["Milk", "Soys", "Wheat"]},
      {"foodItem": "Chicken Noodle", "servingSize": "227g", "calories": 70, "protein": 7, "carbs": 15, "fat": 3, "cholesterol": 15, "fiber": 1, "sugar": 2, "sodium": 1160, "allergens": ["Egg", "Soys", "Wheat"]},
      {"foodItem": "Loaded Baked Potato with Bacon", "servingSize": "227g", "calories": 200, "protein": 9, "carbs": 14, "fat": 10, "cholesterol": 15, "fiber": 2, "sugar": 3, "sodium": 910, "allergens": ["Milk", "Soys", "Wheat"]}
    ]
  }
}


# ============================================================
# BOJANGLES MENU DATA
# ============================================================

BOJANGLES_MENU = {
"Biscuits": {
    "All Biscuits":[
      {"foodItem":"Plain Biscuit","servingSize":"1","calories":310,"protein":6,"carbs":37,"fat":15,"cholesterol":0,"fiber":1,"sugar":4,"sodium":780,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Bacon, Egg & Cheese Biscuit","servingSize":"1","calories":510,"protein":28,"carbs":40,"fat":27,"cholesterol":215,"fiber":0,"sugar":5,"sodium":1750,"allergens":["Egg","Milk","Soy","Wheat"]},
      {"foodItem":"Sausage Biscuit","servingSize":"1","calories":470,"protein":15,"carbs":38,"fat":28,"cholesterol":40,"fiber":1,"sugar":4,"sodium":1160,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Sausage & Egg Biscuit","servingSize":"1","calories":550,"protein":21,"carbs":38,"fat":34,"cholesterol":215,"fiber":1,"sugar":4,"sodium":1320,"allergens":["Egg","Milk","Soy","Wheat"]},
      {"foodItem":"Country Ham Biscuit","servingSize":"1","calories":380,"protein":14,"carbs":38,"fat":20,"cholesterol":35,"fiber":1,"sugar":4,"sodium":1570,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Country Ham & Egg Biscuit","servingSize":"1","calories":460,"protein":20,"carbs":38,"fat":25,"cholesterol":205,"fiber":1,"sugar":4,"sodium":1730,"allergens":["Egg","Milk","Soy","Wheat"]},
      {"foodItem":"Cajun Filet Biscuit®","servingSize":"1","calories":570,"protein":23,"carbs":57,"fat":27,"cholesterol":50,"fiber":1,"sugar":4,"sodium":1720,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Bo’s Chicken Biscuit","servingSize":"1","calories":570,"protein":23,"carbs":57,"fat":27,"cholesterol":50,"fiber":1,"sugar":4,"sodium":1720,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Steak Biscuit","servingSize":"1","calories":620,"protein":16,"carbs":48,"fat":40,"cholesterol":55,"fiber":1,"sugar":4,"sodium":1400,"allergens":["Milk","Soy","Wheat"]}
    ]
  },
  "Sandwiches": {
    "Chicken Sandwiches": [
      {"foodItem":"Bo’s Chicken Sandwich","servingSize":"1","calories":670,"protein":31,"carbs":95,"fat":36,"cholesterol":95,"fiber":0,"sugar":8,"sodium":1730,"allergens":["Egg","Milk","Soy","Wheat"]},
      {"foodItem":"Grilled Chicken Club Sandwich","servingSize":"1","calories":690,"protein":46,"carbs":39,"fat":39,"cholesterol":125,"fiber":1,"sugar":8,"sodium":2130,"allergens":["Egg","Milk","Soy","Wheat"]},
      {"foodItem":"Grilled Chicken Sandwich","servingSize":"1","calories":570,"protein":29,"carbs":36,"fat":33,"cholesterol":85,"fiber":1,"sugar":6,"sodium":1350,"allergens":["Milk","Soy","Wheat"]}
    ]
  },
  "Salads": {
    "Main Salads": [
      {"foodItem":"Garden Salad","servingSize":"1","calories":170,"protein":14,"carbs":6,"fat":10,"cholesterol":0,"fiber":2,"sugar":2,"sodium":70,"allergens":["Milk"]},
      {"foodItem":"Grilled Chicken Salad","servingSize":"1","calories":360,"protein":40,"carbs":9,"fat":17,"cholesterol":76,"fiber":2,"sugar":2,"sodium":1180,"allergens":["Milk"]},
      {"foodItem":"Chicken Supremes™ Salad","servingSize":"1","calories":420,"protein":29,"carbs":23,"fat":22,"cholesterol":50,"fiber":2,"sugar":2,"sodium":530,"allergens":["Milk"]},
      {"foodItem":"Bo Bites™ Salad","servingSize":"1","calories":430,"protein":33,"carbs":21,"fat":24,"cholesterol":70,"fiber":3,"sugar":3,"sodium":700,"allergens":["Milk"]},
      {"foodItem":"Bo’s House Salad","servingSize":"1","calories":780,"protein":49,"carbs":27,"fat":54,"cholesterol":120,"fiber":1,"sugar":6,"sodium":1790,"allergens":["Egg","Milk","Soy"]},
      {"foodItem":"Garden Salad","servingSize":"1","calories":260,"protein":13,"carbs":11,"fat":19,"cholesterol":0,"fiber":1,"sugar":5,"sodium":430,"allergens":["Egg","Milk","Soy","Tree Nuts","Peanuts","Fish","Shellfish","Wheat"]}
    ]
  },
    "Sweets": {
    "Desserts":[
      {"foodItem":"Bo-Berry Biscuit®","servingSize":"1","calories":370,"protein":5,"carbs":49,"fat":17,"cholesterol":0,"fiber":1,"sugar":18,"sodium":720,"allergens":["Egg","Milk","Soy","Wheat"]},
      {"foodItem":"Cinnamon Biscuit","servingSize":"1","calories":490,"protein":6,"carbs":57,"fat":27,"cholesterol":0,"fiber":1,"sugar":21,"sodium":910,"allergens":["Egg","Milk","Soy","Wheat"]},
      {"foodItem":"Cinnamon Twist","servingSize":"1","calories":380,"protein":3,"carbs":38,"fat":24,"cholesterol":0,"fiber":1,"sugar":15,"sodium":300,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Sweet Potato Pie","servingSize":"1","calories":350,"protein":3,"carbs":41,"fat":20,"cholesterol":10,"fiber":1,"sugar":18,"sodium":100,"allergens":["Egg","Milk","Wheat"]}
    ]
  },
  "Kids Meal": {
    "Kids Items":[
      {"foodItem":"2 Piece Supremes","servingSize":"1","calories":580,"protein":23,"carbs":59,"fat":28,"cholesterol":50,"fiber":2,"sugar":6,"sodium":1740,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Bo’s Chicken Tenders 2 pc","servingSize":"2 pc","calories":720,"protein":36,"carbs":76,"fat":29,"cholesterol":82,"fiber":1,"sugar":7,"sodium":2390,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Chicken Leg","servingSize":"1","calories":520,"protein":16,"carbs":50,"fat":29,"cholesterol":55,"fiber":3,"sugar":6,"sodium":1650,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Mac 'N Cheese","servingSize":"1","calories":610,"protein":15,"carbs":63,"fat":33,"cholesterol":20,"fiber":3,"sugar":9,"sodium":2120,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Bo Bites™ 4 pc","servingSize":"4 pc","calories":550,"protein":23,"carbs":54,"fat":27,"cholesterol":56,"fiber":4,"sugar":7,"sodium":1790,"allergens":["Egg","Milk","Soy","Wheat"]}
    ]
  },
"Chicken": {
    "Bone-In & Tenders":[
      {"foodItem":"Breast","servingSize":"1 pc","calories":540,"protein":41,"carbs":24,"fat":29,"cholesterol":130,"fiber":1,"sugar":0,"sodium":580,"allergens":["Wheat"]},
      {"foodItem":"Leg","servingSize":"1 pc","calories":190,"protein":10,"carbs":8,"fat":13,"cholesterol":55,"fiber":0,"sugar":0,"sodium":370,"allergens":["Wheat"]},
      {"foodItem":"Thigh","servingSize":"1 pc","calories":240,"protein":21,"carbs":14,"fat":10,"cholesterol":100,"fiber":1,"sugar":0,"sodium":600,"allergens":["Wheat"]},
      {"foodItem":"Wing","servingSize":"1 pc","calories":150,"protein":10,"carbs":8,"fat":8,"cholesterol":30,"fiber":0,"sugar":0,"sodium":300,"allergens":["Wheat"]},
      {"foodItem":"Supremes 4 pc","servingSize":"4 pc","calories":500,"protein":32,"carbs":33,"fat":25,"cholesterol":100,"fiber":0,"sugar":0,"sodium":920,"allergens":["Wheat"]},
      {"foodItem":"Bo’s Chicken Tenders 3 pc","servingSize":"3 pc","calories":310,"protein":36,"carbs":17,"fat":10,"cholesterol":105,"fiber":0,"sugar":1,"sodium":1220,"allergens":["Soy","Wheat"]},
      {"foodItem":"Bo’s Chicken Tenders 4 pc","servingSize":"4 pc","calories":410,"protein":48,"carbs":23,"fat":14,"cholesterol":145,"fiber":1,"sugar":2,"sodium":1630,"allergens":["Soy","Wheat"]},
      {"foodItem":"Bo’s Chicken Tenders 5 pc","servingSize":"5 pc","calories":510,"protein":60,"carbs":29,"fat":17,"cholesterol":180,"fiber":1,"sugar":2,"sodium":2040,"allergens":["Soy","Wheat"]},
      {"foodItem":"Bo Bites™ 4pc Ala Carte","servingSize":"4 pc","calories":220,"protein":16,"carbs":12,"fat":12,"cholesterol":56,"fiber":0,"sugar":1,"sodium":510,"allergens":["Milk","Soy","Wheat", "Sesame"]},
      {"foodItem":"Bo Bites™ 6pc Ala Carte","servingSize":"6 pc","calories":320,"protein":24,"carbs":18,"fat":18,"cholesterol":84,"fiber":1,"sugar":1,"sodium":760,"allergens":["Milk","Soy","Wheat", "Sesame"]},
      {"foodItem":"Bo Bites™ 9pc Ala Carte","servingSize":"9 pc","calories":480,"protein":36,"carbs":27,"fat":27,"cholesterol":126,"fiber":1,"sugar":1,"sodium":1140,"allergens":["Milk","Soy","Wheat", "Sesame"]},
      {"foodItem":"Bo Bites™ 12pc Ala Carte","servingSize":"12 pc","calories":640,"protein":48,"carbs":36,"fat":36,"cholesterol":168,"fiber":1,"sugar":2,"sodium":1520,"allergens":["Milk","Soy","Wheat", "Sesame"]},
      {"foodItem":"Bo Bites™ 20pc Ala Carte","servingSize":"20 pc","calories":1060,"protein":80,"carbs":60,"fat":60,"cholesterol":280,"fiber":2,"sugar":2,"sodium":2520,"allergens":["Milk","Soy","Wheat", "Sesame"]}
    ]
  },
  "Fixins": {
    "Sides": [
      {"foodItem":"Bo-Tato Rounds® Small","servingSize":"Small","calories":260,"protein":2,"carbs":27,"fat":16,"cholesterol":10,"fiber":2,"sugar":0,"sodium":590,"allergens":[]},
      {"foodItem":"Bo-Tato Rounds® Medium","servingSize":"Medium","calories":390,"protein":3,"carbs":40,"fat":24,"cholesterol":15,"fiber":3,"sugar":0,"sodium":880,"allergens":[]},
      {"foodItem":"Bo-Tato Rounds® Picnic","servingSize":"Picnic","calories":650,"protein":5,"carbs":67,"fat":40,"cholesterol":25,"fiber":4,"sugar":0,"sodium":1470,"allergens":[]},
      {"foodItem":"Bojangles Cajun Pintos® Individual","servingSize":"Individual","calories":130,"protein":7,"carbs":24,"fat":0.5,"cholesterol":0,"fiber":7,"sugar":5,"sodium":850,"allergens":[]},
      {"foodItem":"Bojangles Cajun Pintos® Picnic","servingSize":"Picnic","calories":420,"protein":22,"carbs":81,"fat":2,"cholesterol":0,"fiber":23,"sugar":16,"sodium":2810,"allergens":[]},
      {"foodItem":"Bojangles’ Dirty Rice® Individual","servingSize":"Individual","calories":170,"protein":5,"carbs":23,"fat":6,"cholesterol":10,"fiber":0,"sugar":1,"sodium":680,"allergens":["Soy","Wheat"]},
      {"foodItem":"Bojangles’ Dirty Rice® Picnic","servingSize":"Picnic","calories":530,"protein":15,"carbs":74,"fat":18,"cholesterol":30,"fiber":0,"sugar":2,"sodium":2130,"allergens":["Soy","Wheat"]},
      {"foodItem":"Cole Slaw Individual","servingSize":"Individual","calories":170,"protein":1,"carbs":20,"fat":11,"cholesterol":5,"fiber":2,"sugar":17,"sodium":240,"allergens":["Egg"]},
      {"foodItem":"Cole Slaw Picnic","servingSize":"Picnic","calories":580,"protein":4,"carbs":65,"fat":35,"cholesterol":15,"fiber":6,"sugar":55,"sodium":810,"allergens":["Egg"]},
      {"foodItem":"Green Beans Individual","servingSize":"Individual","calories":20,"protein":1,"carbs":5,"fat":0,"cholesterol":0,"fiber":2,"sugar":2,"sodium":500,"allergens":["Milk","Soy"]},
      {"foodItem":"Green Beans Picnic","servingSize":"Picnic","calories":70,"protein":4,"carbs":15,"fat":0.5,"cholesterol":0,"fiber":5,"sugar":7,"sodium":1580,"allergens":["Milk","Soy"]},
      {"foodItem":"Macaroni 'N Cheese Individual","servingSize":"Individual","calories":280,"protein":8,"carbs":21,"fat":18,"cholesterol":20,"fiber":1,"sugar":3,"sodium":830,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Macaroni 'N Cheese Picnic","servingSize":"Picnic","calories":870,"protein":24,"carbs":64,"fat":54,"cholesterol":60,"fiber":3,"sugar":9,"sodium":2550,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Baked Macaroni 'N Cheese Individual","servingSize":"Individual","calories":260,"protein":8,"carbs":21,"fat":16,"cholesterol":20,"fiber":1,"sugar":3,"sodium":830,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Baked Macaroni 'N Cheese Picnic","servingSize":"Picnic","calories":790,"protein":24,"carbs":64,"fat":48,"cholesterol":60,"fiber":3,"sugar":9,"sodium":2550,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Mashed Potatoes 'N Gravy Individual","servingSize":"Individual","calories":120,"protein":4,"carbs":18,"fat":3,"cholesterol":5,"fiber":1,"sugar":2,"sodium":630,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Mashed Potatoes 'N Gravy Picnic","servingSize":"Picnic","calories":410,"protein":13,"carbs":69,"fat":9,"cholesterol":15,"fiber":4,"sugar":7,"sodium":2190,"allergens":["Milk","Soy","Wheat"]},
      {"foodItem":"Grits Individual","servingSize":"Individual","calories":90,"protein":2,"carbs":21,"fat":0,"cholesterol":0,"fiber":1,"sugar":0,"sodium":5,"allergens":[]},
      {"foodItem":"Grits Picnic","servingSize":"Picnic","calories":280,"protein":6,"carbs":62,"fat":1,"cholesterol":0,"fiber":4,"sugar":0,"sodium":15,"allergens":[]},
      {"foodItem":"Seasoned Fries Small","servingSize":"Small","calories":360,"protein":3,"carbs":39,"fat":21,"cholesterol":15,"fiber":3,"sugar":0,"sodium":320,"allergens":[]},
      {"foodItem":"Seasoned Fries Medium","servingSize":"Medium","calories":450,"protein":4,"carbs":49,"fat":26,"cholesterol":15,"fiber":4,"sugar":0,"sodium":400,"allergens":[]},
      {"foodItem":"Seasoned Fries Picnic","servingSize":"Picnic","calories":670,"protein":6,"carbs":73,"fat":38,"cholesterol":25,"fiber":5,"sugar":1,"sodium":590,"allergens":[]}
    ]
  },
  "Bowls": {
    "Rice Bowls": [
      {"foodItem":"Chicken Rice Bowl (w/o biscuit)","servingSize":"1 Bowl","calories":780,"protein":48,"carbs":86,"fat":27,"cholesterol":140,"fiber":12,"sugar":11,"sodium":3550,"allergens":["Milk","Soy","Wheat"]}
    ]
  },
  "Dipping Sauces": {
    "Sauces":[
      {"foodItem":"BBQ Sauce","servingSize":"2 oz","calories":100,"protein":0,"carbs":25,"fat":0,"cholesterol":0,"fiber":1,"sugar":21,"sodium":450,"allergens":[]},
      {"foodItem":"Peach Honey Pepper Sauce","servingSize":"2 oz","calories":110,"protein":0,"carbs":27,"fat":0,"cholesterol":0,"fiber":0,"sugar":25,"sodium":480,"allergens":[]},
      {"foodItem":"Creamy Buffalo Sauce","servingSize":"2 oz","calories":170,"protein":0,"carbs":2,"fat":18,"cholesterol":15,"fiber":0,"sugar":0,"sodium":0,"allergens":["Egg"]},
      {"foodItem":"Honey Mustard Sauce","servingSize":"2 oz","calories":280,"protein":1,"carbs":13,"fat":25,"cholesterol":15,"fiber":0,"sugar":12,"sodium":410,"allergens":["Egg"]},
      {"foodItem":"Housemade Ranch Sauce","servingSize":"2 oz","calories":270,"protein":1,"carbs":4,"fat":28,"cholesterol":25,"fiber":0,"sugar":3,"sodium":450,"allergens":["Egg","Milk"]},
      {"foodItem":"Jalapeño Ranch Sauce","servingSize":"2 oz","calories":220,"protein":1,"carbs":3,"fat":23,"cholesterol":20,"fiber":0,"sugar":2,"sodium":0,"allergens":["Egg","Milk"]}
    ]
  },
  "Salad Dressings": {
    "Dressings":[
      {"foodItem":"Housemade Ranch Dressing","servingSize":"1.5 oz","calories":200,"protein":1,"carbs":2,"fat":20,"cholesterol":15,"fiber":0,"sugar":1,"sodium":280,"allergens":["Egg","Milk"]},
      {"foodItem":"Ken’s Blue Cheese Dressing","servingSize":"1.5 oz","calories":230,"protein":1,"carbs":2,"fat":24,"cholesterol":20,"fiber":0,"sugar":2,"sodium":320,"allergens":["Egg","Milk"]},
      {"foodItem":"Ken’s Fat Free Italian Dressing","servingSize":"1.5 oz","calories":15,"protein":0,"carbs":5,"fat":0,"cholesterol":0,"fiber":1,"sugar":3,"sodium":700,"allergens":[]},
      {"foodItem":"Ken’s Honey Dijon Dressing","servingSize":"1.5 oz","calories":120,"protein":0,"carbs":14,"fat":7,"cholesterol":15,"fiber":0,"sugar":14,"sodium":390,"allergens":["Egg"]},
      {"foodItem":"Ken’s Thousand Island","servingSize":"1.5 oz","calories":190,"protein":0,"carbs":6,"fat":18,"cholesterol":20,"fiber":0,"sugar":6,"sodium":350,"allergens":["Egg"]},
      {"foodItem":"Ken’s Fat Free Ranch","servingSize":"1.5 oz","calories":40,"protein":0,"carbs":11,"fat":0,"cholesterol":0,"fiber":1,"sugar":4,"sodium":540,"allergens":["Egg"]},
      {"foodItem":"Homestyle Cheese Garlic Croutons","servingSize":"1/2 oz","calories":60,"protein":1,"carbs":9,"fat":2,"cholesterol":0,"fiber":0,"sugar":1,"sodium":170,"allergens":["Milk","Wheat"]}
    ]
  },
  "Sweet Treats": {
    "Milkshakes": [
      {"foodItem":"Vanilla Milkshake","servingSize":"Regular","calories":620,"protein":12,"carbs":86,"fat":26,"cholesterol":100,"fiber":0,"sugar":85,"sodium":560,"allergens":["Milk","Egg","Wheat","Soy","Tree Nuts","Peanuts","Fish","Shellfish"]},
      {"foodItem":"Chocolate Milkshake","servingSize":"Regular","calories":680,"protein":14,"carbs":101,"fat":26,"cholesterol":100,"fiber":2,"sugar":97,"sodium":650,"allergens":["Milk","Egg","Wheat","Soy","Tree Nuts","Peanuts","Fish","Shellfish"]},
      {"foodItem":"Bo-Berry Milkshake","servingSize":"Regular","calories":610,"protein":12,"carbs":83,"fat":26,"cholesterol":100,"fiber":0,"sugar":82,"sodium":610,"allergens":["Milk","Egg","Wheat","Soy","Tree Nuts","Peanuts","Fish","Shellfish"]}
    ]
  }
}


def convert_menu_to_firebase_format(location_id: str, location_name: str, menu_data: dict) -> dict:
    """
    Convert a menu dictionary to Firebase format.

    The menu_data structure:
    {
        "Category Name": {
            "Subcategory Name": [
                {"foodItem": "...", "calories": ..., ...},
                ...
            ]
        }
    }

    Output: Single mealtime called "All Day" with stations for each category.
    """
    stations = []

    for category_name, subcategories in menu_data.items():
        all_items = []

        for subcategory_name, items in subcategories.items():
            for item in items:
                firebase_item = convert_food_entry_to_item(location_id, item)
                all_items.append(firebase_item)

        if all_items:
            stations.append({
                "name": category_name,
                "items": all_items,
            })

    mealtimes = [
        {
            "name": "All Day",
            "start_time": None,
            "end_time": None,
            "stations": stations,
        }
    ]

    return create_static_menu_document(location_id, location_name, mealtimes)


def export_menu(location_id: str, location_name: str, menu_data: dict):
    """Export a single menu to JSON file."""
    firebase_doc = convert_menu_to_firebase_format(location_id, location_name, menu_data)

    output_path = OUTPUT_DIR / f"{location_id}_menu.json"
    output_path.parent.mkdir(parents=True, exist_ok=True)

    with open(output_path, "w") as f:
        json.dump(firebase_doc, f, indent=2)

    print(f"Exported {location_name} menu to {output_path}")
    return firebase_doc


def main():
    """Main function to export all chain menus."""
    print("Starting chain menu migration...")
    print(f"Output directory: {OUTPUT_DIR}")
    print("-" * 50)

    # Export all menus
    export_menu("chick-fil-a", "Chick-fil-A", CHICK_FIL_A_MENU)
    export_menu("subway", "Subway", SUBWAY_MENU)
    export_menu("bojangles", "Bojangles", BOJANGLES_MENU)

    print("-" * 50)
    print("Migration complete!")
    print()
    print("Next steps:")
    print("1. Review the generated JSON files in:", OUTPUT_DIR)
    print("2. Upload to Firebase using one of:")
    print("   - Firebase Console (manual import)")
    print("   - firebase firestore:import command")
    print("   - A Python script with firebase-admin SDK")
    print()
    print("Upload path for each file:")
    print("  locations/{location_id}/static_menu/current")


if __name__ == "__main__":
    main()

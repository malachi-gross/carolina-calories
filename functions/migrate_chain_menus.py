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
            {"foodItem": "Chick-fil-A® Chicken Biscuit", "calories": 460, "protein": 19, "carbs": 45, "fat": 23, "cholesterol": 45, "fiber": 2, "sugar": 6, "sodium": 1510},
            {"foodItem": "Spicy Chicken Biscuit", "calories": 450, "protein": 19, "carbs": 44, "fat": 22, "cholesterol": 40, "fiber": 2, "sugar": 5, "sodium": 1570},
            {"foodItem": "Chicken, Egg & Cheese Biscuit", "calories": 550, "protein": 27, "carbs": 48, "fat": 28, "cholesterol": 215, "fiber": 3, "sugar": 7, "sodium": 1870},
            {"foodItem": "Bacon, Egg & Cheese Biscuit", "calories": 420, "protein": 16, "carbs": 38, "fat": 23, "cholesterol": 180, "fiber": 2, "sugar": 5, "sodium": 1290},
            {"foodItem": "Sausage, Egg & Cheese Biscuit", "calories": 620, "protein": 22, "carbs": 38, "fat": 42, "cholesterol": 205, "fiber": 2, "sugar": 4, "sodium": 1510},
        ],
        "Minis & Muffins": [
            {"foodItem": "Chick-fil-A Chick-n-Minis® (4 ct)", "calories": 360, "protein": 20, "carbs": 41, "fat": 13, "cholesterol": 60, "fiber": 2, "sugar": 8, "sodium": 1060},
            {"foodItem": "Chick-fil-A Chick-n-Minis® (10 ct)", "calories": 910, "protein": 49, "carbs": 103, "fat": 34, "cholesterol": 150, "fiber": 6, "sugar": 19, "sodium": 2640},
            {"foodItem": "Chicken, Egg & Cheese Muffin", "calories": 410, "protein": 27, "carbs": 36, "fat": 18, "cholesterol": 215, "fiber": 1, "sugar": 4, "sodium": 1320},
            {"foodItem": "Bacon, Egg & Cheese Muffin", "calories": 300, "protein": 16, "carbs": 28, "fat": 13, "cholesterol": 180, "fiber": 1, "sugar": 2, "sodium": 780},
            {"foodItem": "Sausage, Egg & Cheese Muffin", "calories": 490, "protein": 23, "carbs": 29, "fat": 32, "cholesterol": 205, "fiber": 1, "sugar": 1, "sodium": 1000},
        ],
        "Bowls & Burritos": [
            {"foodItem": "Hash Brown Scramble Bowl w Nuggets", "calories": 470, "protein": 29, "carbs": 19, "fat": 30, "cholesterol": 415, "fiber": 2, "sugar": 2, "sodium": 1350},
            {"foodItem": "Hash Brown Scramble Burrito w Nuggets", "calories": 700, "protein": 34, "carbs": 51, "fat": 40, "cholesterol": 415, "fiber": 3, "sugar": 2, "sodium": 1770},
            {"foodItem": "Egg White Grill", "calories": 300, "protein": 27, "carbs": 29, "fat": 8, "cholesterol": 65, "fiber": 1, "sugar": 2, "sodium": 990},
        ],
        "Sides": [
            {"foodItem": "Hash Browns", "calories": 270, "protein": 3, "carbs": 23, "fat": 18, "cholesterol": 0, "fiber": 3, "sugar": 0, "sodium": 440},
            {"foodItem": "Berry Parfait", "calories": 270, "protein": 13, "carbs": 35, "fat": 9, "cholesterol": 20, "fiber": 1, "sugar": 26, "sodium": 85},
            {"foodItem": "Fruit Cup", "calories": 70, "protein": 1, "carbs": 16, "fat": 0, "cholesterol": 0, "fiber": 2, "sugar": 12, "sodium": 0},
        ],
    },
    "Entrées": {
        "Signature Sandwiches": [
            {"foodItem": "Honey Pepper Pimento Sandwich w Chick-fil-A® Filet", "calories": 600, "protein": 34, "carbs": 53, "fat": 30, "cholesterol": 100, "fiber": 1, "sugar": 6, "sodium": 1680},
            {"foodItem": "Honey Pepper Pimento Sandwich w Spicy Filet", "calories": 620, "protein": 33, "carbs": 56, "fat": 31, "cholesterol": 95, "fiber": 2, "sugar": 6, "sodium": 1950},
            {"foodItem": "Honey Pepper Pimento Sandwich w Grilled Filet", "calories": 450, "protein": 30, "carbs": 42, "fat": 20, "cholesterol": 100, "fiber": 1, "sugar": 5, "sodium": 940},
        ],
        "Classic Sandwiches": [
            {"foodItem": "Chick-fil-A® Chicken Sandwich", "calories": 420, "protein": 29, "carbs": 41, "fat": 18, "cholesterol": 70, "fiber": 1, "sugar": 6, "sodium": 1460},
            {"foodItem": "Chick-fil-A® Deluxe Sandwich", "calories": 490, "protein": 32, "carbs": 43, "fat": 22, "cholesterol": 85, "fiber": 1, "sugar": 7, "sodium": 1700},
            {"foodItem": "Spicy Chicken Sandwich", "calories": 450, "protein": 28, "carbs": 45, "fat": 19, "cholesterol": 65, "fiber": 1, "sugar": 6, "sodium": 1730},
            {"foodItem": "Spicy Deluxe Sandwich", "calories": 520, "protein": 31, "carbs": 46, "fat": 25, "cholesterol": 80, "fiber": 2, "sugar": 7, "sodium": 1790},
        ],
        "Grilled Sandwiches": [
            {"foodItem": "Grilled Chicken Sandwich", "calories": 390, "protein": 28, "carbs": 43, "fat": 12, "cholesterol": 75, "fiber": 1, "sugar": 2, "sodium": 770},
            {"foodItem": "Chick-fil-A® Grilled Chicken Club Sandwich", "calories": 520, "protein": 38, "carbs": 45, "fat": 22, "cholesterol": 105, "fiber": 3, "sugar": 2, "sodium": 1130},
        ],
        "Nuggets & Strips": [
            {"foodItem": "Chick-fil-A® Nuggets (8 ct)", "calories": 250, "protein": 27, "carbs": 11, "fat": 11, "cholesterol": 85, "fiber": 0, "sugar": 1, "sodium": 1210},
            {"foodItem": "Chick-fil-A® Nuggets (12 ct)", "calories": 380, "protein": 40, "carbs": 16, "fat": 17, "cholesterol": 125, "fiber": 0, "sugar": 1, "sodium": 1820},
            {"foodItem": "Grilled Nuggets (8 ct)", "calories": 130, "protein": 25, "carbs": 1, "fat": 3, "cholesterol": 85, "fiber": 0, "sugar": 0, "sodium": 440},
            {"foodItem": "Grilled Nuggets (12 ct)", "calories": 200, "protein": 38, "carbs": 2, "fat": 4.5, "cholesterol": 130, "fiber": 0, "sugar": 0, "sodium": 660},
            {"foodItem": "Chick-n-Strips® (3 ct)", "calories": 310, "protein": 29, "carbs": 16, "fat": 14, "cholesterol": 75, "fiber": 0, "sugar": 2, "sodium": 870},
        ],
        "Wraps": [
            {"foodItem": "Chick-fil-A Cool Wrap®", "calories": 660, "protein": 43, "carbs": 32, "fat": 45, "cholesterol": 110, "fiber": 14, "sugar": 5, "sodium": 1420},
        ],
    },
    "Salads": {
        "Cobb Salads": [
            {"foodItem": "Cobb Salad w Nuggets", "calories": 830, "protein": 42, "carbs": 31, "fat": 60, "cholesterol": 230, "fiber": 5, "sugar": 8, "sodium": 2220},
            {"foodItem": "Cobb Salad w Grilled Filet (Cold)", "calories": 690, "protein": 36, "carbs": 22, "fat": 50, "cholesterol": 220, "fiber": 5, "sugar": 8, "sodium": 1390},
            {"foodItem": "Cobb Salad w Spicy Grilled Filet (Cold)", "calories": 690, "protein": 34, "carbs": 23, "fat": 51, "cholesterol": 210, "fiber": 6, "sugar": 8, "sodium": 1740},
            {"foodItem": "Cobb Salad w Grilled Nuggets", "calories": 710, "protein": 40, "carbs": 22, "fat": 52, "cholesterol": 230, "fiber": 6, "sugar": 8, "sodium": 1450},
            {"foodItem": "Cobb Salad w No Chicken", "calories": 580, "protein": 15, "carbs": 21, "fat": 49, "cholesterol": 145, "fiber": 5, "sugar": 7, "sodium": 1010},
        ],
        "Spicy Southwest Salads": [
            {"foodItem": "Spicy Southwest Salad w Spicy Grilled Filet (Cold)", "calories": 680, "protein": 33, "carbs": 27, "fat": 49, "cholesterol": 100, "fiber": 7, "sugar": 7, "sodium": 1570},
            {"foodItem": "Spicy Southwest Salad w Grilled Filet (Cold)", "calories": 680, "protein": 35, "carbs": 26, "fat": 48, "cholesterol": 110, "fiber": 7, "sugar": 7, "sodium": 1220},
            {"foodItem": "Spicy Southwest Salad w Nuggets", "calories": 830, "protein": 40, "carbs": 36, "fat": 58, "cholesterol": 120, "fiber": 7, "sugar": 7, "sodium": 2060},
            {"foodItem": "Spicy Southwest Salad w Grilled Nuggets", "calories": 700, "protein": 39, "carbs": 26, "fat": 49, "cholesterol": 125, "fiber": 7, "sugar": 7, "sodium": 1290},
            {"foodItem": "Spicy Southwest Salad w No Chicken", "calories": 570, "protein": 14, "carbs": 25, "fat": 47, "cholesterol": 35, "fiber": 6, "sugar": 7, "sodium": 850},
        ],
        "Market Salads": [
            {"foodItem": "Market Salad w Grilled Filet (Cold)", "calories": 550, "protein": 28, "carbs": 42, "fat": 31, "cholesterol": 80, "fiber": 5, "sugar": 26, "sodium": 1010},
            {"foodItem": "Market Salad w Spicy Grilled Filet (Cold)", "calories": 540, "protein": 26, "carbs": 42, "fat": 31, "cholesterol": 70, "fiber": 6, "sugar": 27, "sodium": 1360},
            {"foodItem": "Market Salad w Nuggets", "calories": 690, "protein": 34, "carbs": 51, "fat": 40, "cholesterol": 90, "fiber": 5, "sugar": 27, "sodium": 1850},
            {"foodItem": "Market Salad w Grilled Nuggets", "calories": 570, "protein": 32, "carbs": 41, "fat": 32, "cholesterol": 95, "fiber": 6, "sugar": 27, "sodium": 1080},
            {"foodItem": "Market Salad w No Chicken", "calories": 440, "protein": 7, "carbs": 40, "fat": 29, "cholesterol": 10, "fiber": 5, "sugar": 26, "sodium": 640},
        ],
    },
    "Sides": {
        "Regular Sides": [
            {"foodItem": "Pimento Cheese Side", "calories": 600, "protein": 19, "carbs": 16, "fat": 50, "cholesterol": 115, "fiber": 1, "sugar": 3, "sodium": 1120},
            {"foodItem": "Chick-fil-A Waffle Potato Fries®", "calories": 420, "protein": 5, "carbs": 45, "fat": 24, "cholesterol": 0, "fiber": 4, "sugar": 0, "sodium": 240},
            {"foodItem": "Mac & Cheese", "calories": 450, "protein": 20, "carbs": 28, "fat": 29, "cholesterol": 70, "fiber": 3, "sugar": 3, "sodium": 1190},
            {"foodItem": "Waffle Potato Chips", "calories": 220, "protein": 3, "carbs": 25, "fat": 13, "cholesterol": 0, "fiber": 2, "sugar": 0, "sodium": 250},
            {"foodItem": "Side Salad", "calories": 470, "protein": 6, "carbs": 57, "fat": 4, "cholesterol": 28, "fiber": 4, "sugar": 45, "sodium": 0},
            {"foodItem": "Kale Crunch Side", "calories": 170, "protein": 4, "carbs": 13, "fat": 12, "cholesterol": 0, "fiber": 4, "sugar": 8, "sodium": 250},
        ],
        "Soups": [
            {"foodItem": "Chicken Noodle Soup", "calories": 170, "protein": 10, "carbs": 25, "fat": 4, "cholesterol": 30, "fiber": 1, "sugar": 1, "sodium": 1220},
            {"foodItem": "Chicken Tortilla Soup", "calories": 340, "protein": 24, "carbs": 38, "fat": 11, "cholesterol": 50, "fiber": 4, "sugar": 17, "sodium": 1070},
        ],
        "Healthy Options": [
            {"foodItem": "Fruit Cup", "calories": 70, "protein": 1, "carbs": 16, "fat": 0, "cholesterol": 0, "fiber": 2, "sugar": 12, "sodium": 0},
            {"foodItem": "Berry Parfait", "calories": 270, "protein": 13, "carbs": 35, "fat": 9, "cholesterol": 20, "fiber": 1, "sugar": 26, "sodium": 85},
            {"foodItem": "Buddy Fruits® Apple Sauce", "calories": 45, "protein": 0, "carbs": 12, "fat": 0, "cholesterol": 0, "fiber": 1, "sugar": 8, "sodium": 0},
        ],
    },
    "Kids Meals": {
        "Entrées": [
            {"foodItem": "5 Ct Nuggets Kid's Meal", "calories": 160, "protein": 17, "carbs": 7, "fat": 7, "cholesterol": 50, "fiber": 0, "sugar": 1, "sodium": 760},
            {"foodItem": "2 Ct Chick-n-Strips™ Kid's Meal", "calories": 200, "protein": 19, "carbs": 11, "fat": 9, "cholesterol": 50, "fiber": 0, "sugar": 1, "sodium": 580},
            {"foodItem": "5 Ct Grilled Nuggets Kid's Meal", "calories": 80, "protein": 16, "carbs": 1, "fat": 2, "cholesterol": 55, "fiber": 0, "sugar": 0, "sodium": 270},
        ],
    },
    "Treats": {
        "Frosted Beverages": [
            {"foodItem": "Frosted Lemonade", "calories": 320, "protein": 6, "carbs": 65, "fat": 6, "cholesterol": 25, "fiber": 0, "sugar": 63, "sodium": 120},
            {"foodItem": "Frosted Lemonade w Diet Lemonade", "calories": 250, "protein": 6, "carbs": 46, "fat": 6, "cholesterol": 25, "fiber": 0, "sugar": 43, "sodium": 125},
            {"foodItem": "Banana Frosted Coffee", "calories": 480, "protein": 8, "carbs": 94, "fat": 9, "cholesterol": 25, "fiber": 1, "sugar": 74, "sodium": 180},
            {"foodItem": "Frosted Coffee", "calories": 230, "protein": 6, "carbs": 39, "fat": 6, "cholesterol": 25, "fiber": 0, "sugar": 39, "sodium": 125},
        ],
        "Baked Treats": [
            {"foodItem": "Chocolate Chunk Cookie", "calories": 370, "protein": 5, "carbs": 49, "fat": 17, "cholesterol": 15, "fiber": 2, "sugar": 32, "sodium": 230},
            {"foodItem": "Chocolate Fudge Brownie", "calories": 370, "protein": 4, "carbs": 47, "fat": 21, "cholesterol": 65, "fiber": 2, "sugar": 35, "sodium": 140},
        ],
        "Milkshakes": [
            {"foodItem": "Banana Pudding Milkshake", "calories": 700, "protein": 12, "carbs": 117, "fat": 22, "cholesterol": 80, "fiber": 1, "sugar": 97, "sodium": 370},
            {"foodItem": "Cookies & Cream Milkshake", "calories": 630, "protein": 13, "carbs": 90, "fat": 26, "cholesterol": 90, "fiber": 1, "sugar": 84, "sodium": 440},
            {"foodItem": "Chocolate Milkshake", "calories": 590, "protein": 12, "carbs": 90, "fat": 22, "cholesterol": 85, "fiber": 1, "sugar": 87, "sodium": 360},
            {"foodItem": "Strawberry Milkshake", "calories": 590, "protein": 11, "carbs": 93, "fat": 20, "cholesterol": 80, "fiber": 1, "sugar": 88, "sodium": 410},
            {"foodItem": "Vanilla Milkshake", "calories": 580, "protein": 13, "carbs": 82, "fat": 23, "cholesterol": 90, "fiber": 1, "sugar": 80, "sodium": 390},
        ],
        "Ice Cream": [
            {"foodItem": "Chick-fil-A® Icedream® Cone", "calories": 180, "protein": 4, "carbs": 32, "fat": 4, "cholesterol": 15, "fiber": 0, "sugar": 25, "sodium": 90},
            {"foodItem": "Chick-fil-A® Icedream® Cup", "calories": 140, "protein": 4, "carbs": 24, "fat": 4, "cholesterol": 15, "fiber": 0, "sugar": 24, "sodium": 75},
        ],
    },
    "Beverages": {
        "Tea & Lemonade": [
            {"foodItem": "Small Freshly-Brewed Iced Tea Sweetened", "calories": 80, "protein": 0, "carbs": 20, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 20, "sodium": 0},
            {"foodItem": "Medium Freshly-Brewed Iced Tea Sweetened", "calories": 100, "protein": 0, "carbs": 26, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 26, "sodium": 0},
            {"foodItem": "Large Freshly-Brewed Iced Tea Sweetened", "calories": 160, "protein": 0, "carbs": 40, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 40, "sodium": 0},
            {"foodItem": "Small Chick-fil-A® Lemonade", "calories": 190, "protein": 0, "carbs": 50, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 46, "sodium": 0},
            {"foodItem": "Medium Chick-fil-A® Lemonade", "calories": 270, "protein": 0, "carbs": 69, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 63, "sodium": 0},
            {"foodItem": "Large Chick-fil-A® Lemonade", "calories": 370, "protein": 1, "carbs": 96, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 88, "sodium": 0},
        ],
        "Soft Drinks": [
            {"foodItem": "Small Coca-Cola®", "calories": 100, "protein": 0, "carbs": 27, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 27, "sodium": 35},
            {"foodItem": "Medium Coca-Cola®", "calories": 190, "protein": 0, "carbs": 53, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 53, "sodium": 65},
            {"foodItem": "Large Coca-Cola®", "calories": 310, "protein": 0, "carbs": 86, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 86, "sodium": 105},
        ],
        "Coffee & Cold Brews": [
            {"foodItem": "Iced Coffee", "calories": 130, "protein": 4, "carbs": 23, "fat": 2.5, "cholesterol": 10, "fiber": 0, "sugar": 23, "sodium": 70},
            {"foodItem": "Vanilla Iced Coffee", "calories": 130, "protein": 4, "carbs": 22, "fat": 2.5, "cholesterol": 10, "fiber": 0, "sugar": 21, "sodium": 70},
            {"foodItem": "Regular Coffee", "calories": 0, "protein": 0, "carbs": 0, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 0, "sodium": 10},
        ],
        "Other Beverages": [
            {"foodItem": "DASANI® Bottled Water", "calories": 0, "protein": 0, "carbs": 0, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 0, "sodium": 0},
            {"foodItem": "Simply Orange®", "calories": 160, "protein": 2, "carbs": 34, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 30, "sodium": 10},
            {"foodItem": "1% Chocolate Milk", "calories": 140, "protein": 7, "carbs": 23, "fat": 2, "cholesterol": 10, "fiber": 0, "sugar": 21, "sodium": 160},
            {"foodItem": "1% Milk", "calories": 90, "protein": 7, "carbs": 10, "fat": 2, "cholesterol": 10, "fiber": 0, "sugar": 10, "sodium": 105},
        ],
    },
    "Dipping Sauces": {
        "Sauces": [
            {"foodItem": "Barbeque Sauce", "calories": 45, "protein": 0, "carbs": 11, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 9, "sodium": 200},
            {"foodItem": "Chick-fil-A® Sauce", "calories": 140, "protein": 0, "carbs": 6, "fat": 13, "cholesterol": 10, "fiber": 0, "sugar": 6, "sodium": 170},
            {"foodItem": "Garden Herb Ranch Sauce", "calories": 140, "protein": 1, "carbs": 1, "fat": 15, "cholesterol": 10, "fiber": 0, "sugar": 1, "sodium": 220},
            {"foodItem": "Honey Mustard Sauce", "calories": 50, "protein": 0, "carbs": 11, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 10, "sodium": 160},
            {"foodItem": "Polynesian Sauce", "calories": 110, "protein": 0, "carbs": 14, "fat": 6, "cholesterol": 0, "fiber": 0, "sugar": 13, "sodium": 210},
            {"foodItem": "Sweet & Spicy Sriracha Sauce", "calories": 45, "protein": 0, "carbs": 11, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 10, "sodium": 380},
            {"foodItem": "Zesty Buffalo Sauce", "calories": 25, "protein": 0, "carbs": 1, "fat": 2.5, "cholesterol": 5, "fiber": 0, "sugar": 0, "sodium": 570},
            {"foodItem": "Honey Roasted BBQ Sauce", "calories": 60, "protein": 0, "carbs": 3, "fat": 5, "cholesterol": 5, "fiber": 0, "sugar": 2, "sodium": 75},
        ],
    },
}


# ============================================================
# SUBWAY MENU DATA (simplified - key items)
# ============================================================

SUBWAY_MENU = {
    "Sandwiches": {
        "Deli Heroes": [
            {"foodItem": "#15 Titan Turkey", "calories": 500, "protein": 31, "carbs": 42, "fat": 23, "cholesterol": 65, "fiber": 2, "sugar": 5, "sodium": 1330},
            {"foodItem": "#17 Roast Beef", "calories": 490, "protein": 30, "carbs": 45, "fat": 21, "cholesterol": 65, "fiber": 2, "sugar": 6, "sodium": 1210},
            {"foodItem": "#30 The Beast", "calories": 740, "protein": 40, "carbs": 47, "fat": 44, "cholesterol": 115, "fiber": 3, "sugar": 7, "sodium": 2090},
            {"foodItem": "#99 Homerun Ham", "calories": 510, "protein": 28, "carbs": 45, "fat": 24, "cholesterol": 65, "fiber": 2, "sugar": 6, "sodium": 1350},
        ],
        "Cheesesteaks": [
            {"foodItem": "#1 The Philly", "calories": 510, "protein": 28, "carbs": 43, "fat": 25, "cholesterol": 85, "fiber": 2, "sugar": 5, "sodium": 1320},
            {"foodItem": "#2 The Outlaw®", "calories": 490, "protein": 31, "carbs": 42, "fat": 22, "cholesterol": 90, "fiber": 2, "sugar": 4, "sodium": 1240},
            {"foodItem": "#31 Cheesy Steak", "calories": 510, "protein": 26, "carbs": 49, "fat": 23, "cholesterol": 70, "fiber": 3, "sugar": 5, "sodium": 1190},
        ],
        "Italianos": [
            {"foodItem": "#6 The Boss", "calories": 690, "protein": 33, "carbs": 56, "fat": 38, "cholesterol": 85, "fiber": 4, "sugar": 7, "sodium": 1860},
            {"foodItem": "#18 Ultimate B.M.T.®", "calories": 560, "protein": 27, "carbs": 45, "fat": 30, "cholesterol": 75, "fiber": 3, "sugar": 6, "sodium": 1580},
            {"foodItem": "#23 Hotshot Italiano", "calories": 630, "protein": 27, "carbs": 45, "fat": 38, "cholesterol": 85, "fiber": 3, "sugar": 5, "sodium": 1760},
            {"foodItem": "#24 Firey Meatball", "calories": 670, "protein": 28, "carbs": 57, "fat": 37, "cholesterol": 80, "fiber": 5, "sugar": 9, "sodium": 2320},
        ],
        "Chicken": [
            {"foodItem": "#16 All-Pro Onion Teriyaki", "calories": 430, "protein": 29, "carbs": 55, "fat": 11, "cholesterol": 70, "fiber": 4, "sugar": 20, "sodium": 1250},
            {"foodItem": "#20 Elite Chicken & Bacon Ranch", "calories": 580, "protein": 35, "carbs": 44, "fat": 29, "cholesterol": 105, "fiber": 3, "sugar": 5, "sodium": 1230},
            {"foodItem": "#21 Honey Mustard BBQ Chicken", "calories": 510, "protein": 30, "carbs": 53, "fat": 20, "cholesterol": 85, "fiber": 3, "sugar": 13, "sodium": 1350},
        ],
        "Clubs": [
            {"foodItem": "#10 All-American Club®", "calories": 540, "protein": 27, "carbs": 45, "fat": 28, "cholesterol": 75, "fiber": 3, "sugar": 6, "sodium": 1520},
            {"foodItem": "#11 Subway Club®", "calories": 500, "protein": 31, "carbs": 43, "fat": 24, "cholesterol": 75, "fiber": 4, "sugar": 8, "sodium": 1520},
        ],
    },
    "Wraps": {
        "Subway® Series Wraps": [
            {"foodItem": "#42 Homestyle Chicken Salad", "calories": 670, "protein": 35, "carbs": 53, "fat": 36, "cholesterol": 105, "fiber": 3, "sugar": 6, "sodium": 1250},
            {"foodItem": "#45 Honey Mustard Chicken", "calories": 650, "protein": 46, "carbs": 57, "fat": 27, "cholesterol": 135, "fiber": 3, "sugar": 8, "sodium": 1530},
            {"foodItem": "#40 Turkey, Bacon & Avocado", "calories": 820, "protein": 48, "carbs": 59, "fat": 44, "cholesterol": 120, "fiber": 6, "sugar": 8, "sodium": 2090},
        ],
        "Build Your Own Wraps": [
            {"foodItem": "Black Forest Ham", "calories": 430, "protein": 29, "carbs": 57, "fat": 9, "cholesterol": 55, "fiber": 3, "sugar": 8, "sodium": 1430},
            {"foodItem": "Grilled Chicken", "calories": 460, "protein": 42, "carbs": 53, "fat": 9, "cholesterol": 100, "fiber": 3, "sugar": 7, "sodium": 860},
            {"foodItem": "Meatball Marinara", "calories": 790, "protein": 33, "carbs": 75, "fat": 41, "cholesterol": 75, "fiber": 7, "sugar": 12, "sodium": 1900},
            {"foodItem": "Oven Roasted Turkey", "calories": 410, "protein": 31, "carbs": 53, "fat": 8, "cholesterol": 55, "fiber": 4, "sugar": 6, "sodium": 1350},
            {"foodItem": "Roast Beef", "calories": 470, "protein": 41, "carbs": 57, "fat": 8, "cholesterol": 70, "fiber": 3, "sugar": 8, "sodium": 1300},
            {"foodItem": "Tuna", "calories": 800, "protein": 34, "carbs": 52, "fat": 51, "cholesterol": 80, "fiber": 3, "sugar": 6, "sodium": 1070},
            {"foodItem": "Veggie Delite®", "calories": 310, "protein": 11, "carbs": 56, "fat": 6, "cholesterol": 0, "fiber": 4, "sugar": 7, "sodium": 460},
        ],
    },
    "Salads": {
        "Build Your Own Salads": [
            {"foodItem": "Black Forest Ham", "calories": 120, "protein": 13, "carbs": 12, "fat": 3, "cholesterol": 30, "fiber": 4, "sugar": 6, "sodium": 570},
            {"foodItem": "Grilled Chicken", "calories": 130, "protein": 19, "carbs": 10, "fat": 3, "cholesterol": 50, "fiber": 4, "sugar": 5, "sodium": 280},
            {"foodItem": "Meatball Marinara", "calories": 300, "protein": 15, "carbs": 23, "fat": 19, "cholesterol": 35, "fiber": 6, "sugar": 9, "sodium": 790},
            {"foodItem": "Oven Roasted Turkey", "calories": 110, "protein": 14, "carbs": 10, "fat": 3, "cholesterol": 25, "fiber": 4, "sugar": 5, "sodium": 530},
            {"foodItem": "Roast Beef", "calories": 150, "protein": 17, "carbs": 12, "fat": 4, "cholesterol": 40, "fiber": 4, "sugar": 6, "sodium": 500},
            {"foodItem": "Tuna", "calories": 310, "protein": 15, "carbs": 10, "fat": 24, "cholesterol": 40, "fiber": 4, "sugar": 5, "sodium": 390},
            {"foodItem": "Veggie Delite®", "calories": 50, "protein": 3, "carbs": 9, "fat": 1, "cholesterol": 0, "fiber": 4, "sugar": 5, "sodium": 75},
        ],
    },
    "Desserts & Sides": {
        "Cookies & Sides": [
            {"foodItem": "Chocolate Chip Cookie", "calories": 210, "protein": 2, "carbs": 30, "fat": 10, "cholesterol": 10, "fiber": 1, "sugar": 18, "sodium": 120},
            {"foodItem": "Double Chocolate Cookie", "calories": 210, "protein": 2, "carbs": 29, "fat": 9, "cholesterol": 15, "fiber": 1, "sugar": 20, "sodium": 125},
            {"foodItem": "Oatmeal Raisin Cookie", "calories": 200, "protein": 2, "carbs": 30, "fat": 8, "cholesterol": 15, "fiber": 1, "sugar": 16, "sodium": 110},
            {"foodItem": "White Chip Macadamia Nut Cookie", "calories": 210, "protein": 2, "carbs": 28, "fat": 10, "cholesterol": 15, "fiber": 1, "sugar": 17, "sodium": 125},
            {"foodItem": "Hash Browns", "calories": 190, "protein": 3, "carbs": 24, "fat": 9, "cholesterol": 0, "fiber": 3, "sugar": 1, "sodium": 600},
        ],
    },
}


# ============================================================
# BOJANGLES MENU DATA
# ============================================================

BOJANGLES_MENU = {
    "Biscuits": {
        "Traditional Biscuits": [
            {"foodItem": "Bacon, Egg & Cheese Biscuit", "calories": 510, "protein": 28, "carbs": 40, "fat": 27, "cholesterol": 215, "fiber": 0, "sugar": 5, "sodium": 1750},
            {"foodItem": "Cajun Filet Biscuit®", "calories": 570, "protein": 23, "carbs": 57, "fat": 27, "cholesterol": 50, "fiber": 1, "sugar": 4, "sodium": 1720},
            {"foodItem": "Country Ham & Egg Biscuit", "calories": 460, "protein": 20, "carbs": 38, "fat": 25, "cholesterol": 205, "fiber": 1, "sugar": 4, "sodium": 1730},
            {"foodItem": "Country Ham Biscuit", "calories": 380, "protein": 14, "carbs": 38, "fat": 20, "cholesterol": 35, "fiber": 1, "sugar": 4, "sodium": 1570},
            {"foodItem": "Egg & Cheese Biscuit", "calories": 430, "protein": 13, "carbs": 39, "fat": 25, "cholesterol": 185, "fiber": 0, "sugar": 4, "sodium": 1150},
            {"foodItem": "Gravy Biscuit", "calories": 430, "protein": 11, "carbs": 49, "fat": 21, "cholesterol": 15, "fiber": 1, "sugar": 8, "sodium": 1480},
            {"foodItem": "Plain Biscuit", "calories": 310, "protein": 6, "carbs": 37, "fat": 15, "cholesterol": 0, "fiber": 1, "sugar": 4, "sodium": 780},
            {"foodItem": "Sausage & Egg Biscuit", "calories": 550, "protein": 21, "carbs": 38, "fat": 34, "cholesterol": 215, "fiber": 1, "sugar": 4, "sodium": 1320},
            {"foodItem": "Sausage Biscuit", "calories": 470, "protein": 15, "carbs": 38, "fat": 28, "cholesterol": 40, "fiber": 1, "sugar": 4, "sodium": 1160},
            {"foodItem": "Southern Filet Biscuit", "calories": 550, "protein": 23, "carbs": 54, "fat": 27, "cholesterol": 55, "fiber": 1, "sugar": 4, "sodium": 1390},
            {"foodItem": "Steak Biscuit", "calories": 620, "protein": 16, "carbs": 48, "fat": 40, "cholesterol": 55, "fiber": 1, "sugar": 4, "sodium": 1400},
        ],
    },
    "Sandwiches": {
        "Classic Sandwiches": [
            {"foodItem": "Bo's Chicken Sandwich", "calories": 670, "protein": 31, "carbs": 95, "fat": 36, "cholesterol": 95, "fiber": 0, "sugar": 8, "sodium": 1730},
            {"foodItem": "Grilled Chicken Club Sandwich", "calories": 690, "protein": 46, "carbs": 39, "fat": 39, "cholesterol": 125, "fiber": 1, "sugar": 8, "sodium": 2130},
            {"foodItem": "Grilled Chicken Sandwich", "calories": 570, "protein": 29, "carbs": 36, "fat": 33, "cholesterol": 85, "fiber": 1, "sugar": 6, "sodium": 1350},
        ],
    },
    "Salads": {
        "Fresh Salads": [
            {"foodItem": "Chicken Supremes™ Salad", "calories": 490, "protein": 31, "carbs": 28, "fat": 28, "cholesterol": 100, "fiber": 1, "sugar": 2, "sodium": 870},
            {"foodItem": "Garden Salad", "calories": 120, "protein": 7, "carbs": 3, "fat": 9, "cholesterol": 25, "fiber": 1, "sugar": 2, "sodium": 180},
            {"foodItem": "Grilled Chicken Salad", "calories": 270, "protein": 31, "carbs": 4, "fat": 14, "cholesterol": 95, "fiber": 1, "sugar": 2, "sodium": 1020},
            {"foodItem": "Homestyle Tenders™ Salad", "calories": 480, "protein": 30, "carbs": 32, "fat": 26, "cholesterol": 85, "fiber": 2, "sugar": 3, "sodium": 1020},
            {"foodItem": "Roasted Chicken Bites™ Salad", "calories": 470, "protein": 51, "carbs": 13, "fat": 23, "cholesterol": 215, "fiber": 2, "sugar": 7, "sodium": 1780},
        ],
    },
    "Sweets": {
        "Biscuits": [
            {"foodItem": "Bo-Berry Biscuit®", "calories": 370, "protein": 5, "carbs": 49, "fat": 17, "cholesterol": 0, "fiber": 1, "sugar": 18, "sodium": 720},
            {"foodItem": "Cinnamon Biscuit", "calories": 490, "protein": 6, "carbs": 57, "fat": 27, "cholesterol": 0, "fiber": 1, "sugar": 21, "sodium": 910},
        ],
        "Pastries": [
            {"foodItem": "Cinnamon Twist", "calories": 380, "protein": 3, "carbs": 38, "fat": 24, "cholesterol": 0, "fiber": 1, "sugar": 15, "sodium": 300},
            {"foodItem": "Sweet Potato Pie", "calories": 350, "protein": 3, "carbs": 41, "fat": 20, "cholesterol": 10, "fiber": 1, "sugar": 18, "sodium": 100},
        ],
    },
    "Chicken": {
        "Pieces": [
            {"foodItem": "Breast", "calories": 540, "protein": 41, "carbs": 24, "fat": 29, "cholesterol": 130, "fiber": 1, "sugar": 0, "sodium": 580},
            {"foodItem": "Leg", "calories": 190, "protein": 10, "carbs": 8, "fat": 13, "cholesterol": 55, "fiber": 0, "sugar": 0, "sodium": 370},
            {"foodItem": "Thigh", "calories": 240, "protein": 21, "carbs": 14, "fat": 10, "cholesterol": 100, "fiber": 1, "sugar": 0, "sodium": 600},
            {"foodItem": "Wing", "calories": 150, "protein": 10, "carbs": 8, "fat": 8, "cholesterol": 30, "fiber": 0, "sugar": 0, "sodium": 300},
        ],
        "Tenders": [
            {"foodItem": "Supremes (4pc)", "calories": 500, "protein": 32, "carbs": 33, "fat": 25, "cholesterol": 100, "fiber": 0, "sugar": 0, "sodium": 920},
            {"foodItem": "Homestyle Tenders™ (4pc)", "calories": 490, "protein": 31, "carbs": 39, "fat": 24, "cholesterol": 75, "fiber": 1, "sugar": 1, "sodium": 1130},
            {"foodItem": "Roasted Chicken Bites™", "calories": 350, "protein": 44, "carbs": 9, "fat": 14, "cholesterol": 190, "fiber": 1, "sugar": 5, "sodium": 1610},
        ],
    },
    "Fixin's": {
        "Sides": [
            {"foodItem": "Seasoned Fries (Small)", "calories": 360, "protein": 3, "carbs": 39, "fat": 21, "cholesterol": 15, "fiber": 3, "sugar": 0, "sodium": 320},
            {"foodItem": "Seasoned Fries (Medium)", "calories": 450, "protein": 4, "carbs": 49, "fat": 26, "cholesterol": 15, "fiber": 4, "sugar": 0, "sodium": 400},
            {"foodItem": "Bo-Tato Rounds® (Small)", "calories": 260, "protein": 2, "carbs": 27, "fat": 16, "cholesterol": 10, "fiber": 2, "sugar": 0, "sodium": 590},
            {"foodItem": "Bo-Tato Rounds® (Medium)", "calories": 390, "protein": 3, "carbs": 40, "fat": 24, "cholesterol": 15, "fiber": 3, "sugar": 0, "sodium": 880},
            {"foodItem": "Bojangles Cajun Pintos® (Individual)", "calories": 130, "protein": 7, "carbs": 24, "fat": 0.5, "cholesterol": 0, "fiber": 7, "sugar": 5, "sodium": 850},
            {"foodItem": "Bojangles' Dirty Rice® (Individual)", "calories": 170, "protein": 5, "carbs": 23, "fat": 6, "cholesterol": 10, "fiber": 0, "sugar": 1, "sodium": 680},
            {"foodItem": "Cole Slaw (Individual)", "calories": 170, "protein": 2, "carbs": 20, "fat": 11, "cholesterol": 5, "fiber": 1, "sugar": 17, "sodium": 240},
            {"foodItem": "Green Beans (Individual)", "calories": 20, "protein": 2, "carbs": 5, "fat": 0, "cholesterol": 0, "fiber": 1, "sugar": 2, "sodium": 500},
            {"foodItem": "Macaroni 'N Cheese (Individual)", "calories": 280, "protein": 8, "carbs": 21, "fat": 18, "cholesterol": 20, "fiber": 1, "sugar": 3, "sodium": 830},
        ],
    },
    "Add-Ons": {
        "Dipping Sauces": [
            {"foodItem": "BBQ Sauce (2 oz)", "calories": 100, "protein": 1, "carbs": 25, "fat": 0, "cholesterol": 0, "fiber": 0, "sugar": 21, "sodium": 450},
            {"foodItem": "Creamy Buffalo Sauce (2 oz)", "calories": 170, "protein": 0, "carbs": 2, "fat": 18, "cholesterol": 15, "fiber": 0, "sugar": 0, "sodium": 0},
            {"foodItem": "Honey Mustard Sauce (2 oz)", "calories": 280, "protein": 0, "carbs": 13, "fat": 25, "cholesterol": 15, "fiber": 0, "sugar": 12, "sodium": 410},
            {"foodItem": "Ranch Sauce (2 oz)", "calories": 270, "protein": 0, "carbs": 4, "fat": 28, "cholesterol": 25, "fiber": 0, "sugar": 3, "sodium": 450},
        ],
    },
}


# ============================================================
# ALPACA CHICKEN MENU DATA
# ============================================================

ALPACA_MENU = {
    "Plates": {
        "Chicken Plates": [
            {"foodItem": "1/4 Chicken Plate", "calories": 520, "protein": 35, "carbs": 45, "fat": 22, "cholesterol": 120, "fiber": 3, "sugar": 2, "sodium": 850},
            {"foodItem": "1/2 Chicken Plate", "calories": 780, "protein": 55, "carbs": 50, "fat": 35, "cholesterol": 200, "fiber": 4, "sugar": 3, "sodium": 1200},
            {"foodItem": "Whole Chicken Plate", "calories": 1350, "protein": 95, "carbs": 65, "fat": 65, "cholesterol": 380, "fiber": 6, "sugar": 4, "sodium": 2100},
        ],
    },
    "Sandwiches": {
        "Chicken Sandwiches": [
            {"foodItem": "Classic Chicken Sandwich", "calories": 620, "protein": 38, "carbs": 48, "fat": 28, "cholesterol": 95, "fiber": 2, "sugar": 5, "sodium": 1150},
            {"foodItem": "Spicy Chicken Sandwich", "calories": 650, "protein": 38, "carbs": 50, "fat": 30, "cholesterol": 95, "fiber": 3, "sugar": 5, "sodium": 1280},
        ],
    },
    "Bowls": {
        "Rice Bowls": [
            {"foodItem": "Chicken Rice Bowl", "calories": 680, "protein": 42, "carbs": 65, "fat": 25, "cholesterol": 110, "fiber": 4, "sugar": 3, "sodium": 980},
            {"foodItem": "Veggie Rice Bowl", "calories": 450, "protein": 12, "carbs": 72, "fat": 12, "cholesterol": 0, "fiber": 8, "sugar": 5, "sodium": 620},
        ],
    },
    "Sides": {
        "Classic Sides": [
            {"foodItem": "Seasoned Rice", "calories": 220, "protein": 5, "carbs": 42, "fat": 3, "cholesterol": 0, "fiber": 1, "sugar": 0, "sodium": 380},
            {"foodItem": "Black Beans", "calories": 180, "protein": 10, "carbs": 30, "fat": 2, "cholesterol": 0, "fiber": 10, "sugar": 1, "sodium": 420},
            {"foodItem": "Coleslaw", "calories": 150, "protein": 1, "carbs": 12, "fat": 11, "cholesterol": 10, "fiber": 2, "sugar": 8, "sodium": 280},
            {"foodItem": "Plantains", "calories": 200, "protein": 1, "carbs": 35, "fat": 8, "cholesterol": 0, "fiber": 2, "sugar": 18, "sodium": 50},
            {"foodItem": "French Fries", "calories": 320, "protein": 4, "carbs": 42, "fat": 15, "cholesterol": 0, "fiber": 4, "sugar": 0, "sodium": 480},
        ],
    },
    "Sauces": {
        "House Sauces": [
            {"foodItem": "Green Sauce", "calories": 45, "protein": 0, "carbs": 2, "fat": 4, "cholesterol": 0, "fiber": 0, "sugar": 1, "sodium": 180},
            {"foodItem": "Spicy Red Sauce", "calories": 35, "protein": 0, "carbs": 3, "fat": 2, "cholesterol": 0, "fiber": 0, "sugar": 2, "sodium": 220},
            {"foodItem": "Garlic Sauce", "calories": 90, "protein": 0, "carbs": 1, "fat": 10, "cholesterol": 5, "fiber": 0, "sugar": 0, "sodium": 150},
        ],
    },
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
    export_menu("alpaca-chicken", "Alpaca Chicken", ALPACA_MENU)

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

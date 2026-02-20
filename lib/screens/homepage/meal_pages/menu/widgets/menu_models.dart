import 'package:flutter/material.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';

/// Color palette for nutrition stats in menu items.
class MenuColors {
  static const calorieColor = Color(0xFFFF6B6B);
  static const proteinColor = Color(0xFF51CF66);
  static const carbColor = Color(0xFFFFD43B);
  static const fatColor = Color(0xFF74C0FC);
}

/// Dietary icon mapping for food properties.
const dietaryIconMap = {
  'Vegetarian': 'vegetarian.svg',
  'Vegan': 'vegan.svg',
  'Gluten-Free': 'gluten-free.svg',
  'Halal': 'halal.svg',
  'Smart Choice': 'smart-choice.svg',
  'Cool Food': 'cool-food.svg',
  'Local': 'local.svg',
  'Organic': 'organic.svg',
  'Sustainable Seafood': 'sustainable-seafood.svg',
};

/// Common allergens for filtering.
const commonAllergens = [
  'Milk',
  'Eggs',
  'Fish',
  'Shellfish',
  'Tree Nuts',
  'Peanuts',
  'Wheat',
  'Soy',
  'Sesame',
];

/// Filter state for menu filtering.
class FilterState {
  final RangeValues? calorieRange;
  final RangeValues? proteinRange;
  final Set<String> includeDietaryPreferences;
  final Set<String> excludeAllergens;

  const FilterState({
    this.calorieRange,
    this.proteinRange,
    this.includeDietaryPreferences = const {},
    this.excludeAllergens = const {},
  });

  bool get hasActiveFilters =>
      calorieRange != null ||
      proteinRange != null ||
      includeDietaryPreferences.isNotEmpty ||
      excludeAllergens.isNotEmpty;

  int get activeFilterCount {
    int count = 0;
    if (calorieRange != null) count++;
    if (proteinRange != null) count++;
    if (includeDietaryPreferences.isNotEmpty) count++;
    if (excludeAllergens.isNotEmpty) count++;
    return count;
  }

  bool itemPassesFilters(FoodItem item) {
    // Check calorie range
    if (calorieRange != null) {
      final calories = item.nutrition?.calories ?? 0;
      if (calories < calorieRange!.start || calories > calorieRange!.end) {
        return false;
      }
    }

    // Check protein range
    if (proteinRange != null) {
      final protein = item.nutrition?.protein ?? 0;
      if (protein < proteinRange!.start || protein > proteinRange!.end) {
        return false;
      }
    }

    // Check dietary preferences (item must have ALL selected preferences)
    if (includeDietaryPreferences.isNotEmpty) {
      final itemProps = item.properties.map((p) => p.toLowerCase()).toSet();
      for (final pref in includeDietaryPreferences) {
        if (!itemProps.contains(pref.toLowerCase())) {
          return false;
        }
      }
    }

    // Check allergens (item must NOT have ANY excluded allergens)
    if (excludeAllergens.isNotEmpty) {
      final itemAllergens = item.allergens.map((a) => a.toLowerCase()).toSet();
      for (final allergen in excludeAllergens) {
        if (itemAllergens.contains(allergen.toLowerCase())) {
          return false;
        }
      }
    }

    return true;
  }

  FilterState copyWith({
    RangeValues? calorieRange,
    RangeValues? proteinRange,
    Set<String>? includeDietaryPreferences,
    Set<String>? excludeAllergens,
    bool clearCalorieRange = false,
    bool clearProteinRange = false,
  }) {
    return FilterState(
      calorieRange:
          clearCalorieRange ? null : (calorieRange ?? this.calorieRange),
      proteinRange:
          clearProteinRange ? null : (proteinRange ?? this.proteinRange),
      includeDietaryPreferences:
          includeDietaryPreferences ?? this.includeDietaryPreferences,
      excludeAllergens: excludeAllergens ?? this.excludeAllergens,
    );
  }
}

/// Represents a meal time period.
class MealTime {
  final String name;
  final TimeOfDay startTime;
  final TimeOfDay endTime;

  MealTime({
    required this.name,
    required this.startTime,
    required this.endTime,
  });

  bool isCurrentlyActive() {
    final now = TimeOfDay.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = startTime.hour * 60 + startTime.minute;
    var endMinutes = endTime.hour * 60 + endTime.minute;

    if (endMinutes == 0) {
      endMinutes = 24 * 60;
    }

    if (endMinutes < startMinutes) {
      return currentMinutes >= startMinutes || currentMinutes <= endMinutes;
    }

    return currentMinutes >= startMinutes && currentMinutes <= endMinutes;
  }
}

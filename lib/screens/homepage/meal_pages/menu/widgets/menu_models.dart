import 'package:flutter/material.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';

/// Nutrient level for basic mode filtering.
enum NutrientLevel { none, low, high }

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
  // Mode flag
  final bool isBasicMode;

  // Basic mode fields
  final NutrientLevel calorieLevel;
  final NutrientLevel proteinLevel;
  final NutrientLevel fatLevel;
  final NutrientLevel fiberLevel;

  // Advanced mode fields
  final RangeValues? calorieRange;
  final RangeValues? proteinRange;
  final RangeValues? fatRange;
  final RangeValues? carbRange;
  final RangeValues? fiberRange;
  final RangeValues? sugarRange;

  // Shared fields
  final Set<String> includeDietaryPreferences;
  final Set<String> excludeAllergens;

  const FilterState({
    this.isBasicMode = true,
    this.calorieLevel = NutrientLevel.none,
    this.proteinLevel = NutrientLevel.none,
    this.fatLevel = NutrientLevel.none,
    this.fiberLevel = NutrientLevel.none,
    this.calorieRange,
    this.proteinRange,
    this.fatRange,
    this.carbRange,
    this.fiberRange,
    this.sugarRange,
    this.includeDietaryPreferences = const {},
    this.excludeAllergens = const {},
  });

  bool get hasActiveFilters {
    // Basic mode filters
    final hasBasicFilters = calorieLevel != NutrientLevel.none ||
        proteinLevel != NutrientLevel.none ||
        fatLevel != NutrientLevel.none ||
        fiberLevel != NutrientLevel.none;

    // Advanced mode filters
    final hasAdvancedFilters = calorieRange != null ||
        proteinRange != null ||
        fatRange != null ||
        carbRange != null ||
        fiberRange != null ||
        sugarRange != null;

    // Shared filters
    final hasSharedFilters =
        includeDietaryPreferences.isNotEmpty || excludeAllergens.isNotEmpty;

    return hasBasicFilters || hasAdvancedFilters || hasSharedFilters;
  }

  int get activeFilterCount {
    int count = 0;

    // Basic mode filters
    if (calorieLevel != NutrientLevel.none) count++;
    if (proteinLevel != NutrientLevel.none) count++;
    if (fatLevel != NutrientLevel.none) count++;
    if (fiberLevel != NutrientLevel.none) count++;

    // Advanced mode filters
    if (calorieRange != null) count++;
    if (proteinRange != null) count++;
    if (fatRange != null) count++;
    if (carbRange != null) count++;
    if (fiberRange != null) count++;
    if (sugarRange != null) count++;

    // Shared filters
    if (includeDietaryPreferences.isNotEmpty) count++;
    if (excludeAllergens.isNotEmpty) count++;

    return count;
  }

  bool itemPassesFilters(FoodItem item) {
    // Apply filters based on current mode
    if (isBasicMode) {
      // Basic mode: check nutrient levels
      if (!_checkBasicCalories(item)) return false;
      if (!_checkBasicProtein(item)) return false;
      if (!_checkBasicFat(item)) return false;
      if (!_checkBasicFiber(item)) return false;
    } else {
      // Advanced mode: check ranges
      if (!_checkAdvancedRange(item.nutrition?.calories ?? 0, calorieRange)) {
        return false;
      }
      if (!_checkAdvancedRange(item.nutrition?.protein ?? 0, proteinRange)) {
        return false;
      }
      if (!_checkAdvancedRange(item.nutrition?.totalFat ?? 0, fatRange)) {
        return false;
      }
      if (!_checkAdvancedRange(
          item.nutrition?.totalCarbohydrates ?? 0, carbRange)) {
        return false;
      }
      if (!_checkAdvancedRange(item.nutrition?.dietaryFiber ?? 0, fiberRange)) {
        return false;
      }
      if (!_checkAdvancedRange(item.nutrition?.sugars ?? 0, sugarRange)) {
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

  // Basic mode threshold checks
  bool _checkBasicCalories(FoodItem item) {
    if (calorieLevel == NutrientLevel.none) return true;
    final calories = item.nutrition?.calories ?? 0;
    if (calorieLevel == NutrientLevel.low) return calories < 300;
    return calories > 500; // high
  }

  bool _checkBasicProtein(FoodItem item) {
    if (proteinLevel == NutrientLevel.none) return true;
    final protein = item.nutrition?.protein ?? 0;
    if (proteinLevel == NutrientLevel.low) return protein < 10;
    return protein > 20; // high
  }

  bool _checkBasicFat(FoodItem item) {
    if (fatLevel == NutrientLevel.none) return true;
    final fat = item.nutrition?.totalFat ?? 0;
    if (fatLevel == NutrientLevel.low) return fat < 8;
    return fat > 20; // high
  }

  bool _checkBasicFiber(FoodItem item) {
    if (fiberLevel == NutrientLevel.none) return true;
    final fiber = item.nutrition?.dietaryFiber ?? 0;
    if (fiberLevel == NutrientLevel.low) return fiber < 3;
    return fiber > 6; // high
  }

  bool _checkAdvancedRange(num value, RangeValues? range) {
    if (range == null) return true;
    return value >= range.start && value <= range.end;
  }

  FilterState copyWith({
    bool? isBasicMode,
    NutrientLevel? calorieLevel,
    NutrientLevel? proteinLevel,
    NutrientLevel? fatLevel,
    NutrientLevel? fiberLevel,
    RangeValues? calorieRange,
    RangeValues? proteinRange,
    RangeValues? fatRange,
    RangeValues? carbRange,
    RangeValues? fiberRange,
    RangeValues? sugarRange,
    Set<String>? includeDietaryPreferences,
    Set<String>? excludeAllergens,
    bool clearCalorieRange = false,
    bool clearProteinRange = false,
    bool clearFatRange = false,
    bool clearCarbRange = false,
    bool clearFiberRange = false,
    bool clearSugarRange = false,
  }) {
    return FilterState(
      isBasicMode: isBasicMode ?? this.isBasicMode,
      calorieLevel: calorieLevel ?? this.calorieLevel,
      proteinLevel: proteinLevel ?? this.proteinLevel,
      fatLevel: fatLevel ?? this.fatLevel,
      fiberLevel: fiberLevel ?? this.fiberLevel,
      calorieRange:
          clearCalorieRange ? null : (calorieRange ?? this.calorieRange),
      proteinRange:
          clearProteinRange ? null : (proteinRange ?? this.proteinRange),
      fatRange: clearFatRange ? null : (fatRange ?? this.fatRange),
      carbRange: clearCarbRange ? null : (carbRange ?? this.carbRange),
      fiberRange: clearFiberRange ? null : (fiberRange ?? this.fiberRange),
      sugarRange: clearSugarRange ? null : (sugarRange ?? this.sugarRange),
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

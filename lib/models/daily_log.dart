import 'package:carolina_calories/models/food_entry.dart';

class DailyLog {
  List<FoodEntry> entries = [];

  DailyLog({List<FoodEntry>? entries}) {
    this.entries = entries ?? [];
  }

  // All existing getter methods remain the same
  double get totalCalories => entries.fold(
      0, (sum, entry) => sum + (entry.calories * entry.multiplier));
  double get totalProtein =>
      entries.fold(0, (sum, entry) => sum + (entry.protein * entry.multiplier));
  double get totalCarbs =>
      entries.fold(0, (sum, entry) => sum + (entry.carbs * entry.multiplier));
  double get totalFat =>
      entries.fold(0, (sum, entry) => sum + (entry.fat * entry.multiplier));
  double get totalSaturatedFat => entries.fold(
      0, (sum, entry) => sum + (entry.saturatedFat * entry.multiplier));
  double get totalTransFat => entries.fold(
      0, (sum, entry) => sum + (entry.transFat * entry.multiplier));
  double get totalCholesterol => entries.fold(
      0, (sum, entry) => sum + (entry.cholesterol * entry.multiplier));
  double get totalFiber =>
      entries.fold(0, (sum, entry) => sum + (entry.fiber * entry.multiplier));
  double get totalSugar =>
      entries.fold(0, (sum, entry) => sum + (entry.sugar * entry.multiplier));
  double get totalCalcium =>
      entries.fold(0, (sum, entry) => sum + (entry.calcium * entry.multiplier));
  double get totalIron =>
      entries.fold(0, (sum, entry) => sum + (entry.iron * entry.multiplier));
  double get totalPotassium => entries.fold(
      0, (sum, entry) => sum + (entry.potassium * entry.multiplier));
  double get totalVitaminD => entries.fold(
      0, (sum, entry) => sum + (entry.vitaminD * entry.multiplier));
  double get totalSodium =>
      entries.fold(0, (sum, entry) => sum + (entry.sodium * entry.multiplier));

  DateTime get date => DateTime.now();

  // Updated addEntry method to combine identical food items
  void addEntry(FoodEntry newEntry) {
    // Find existing entry with the same food item
    int existingIndex =
        entries.indexWhere((e) => e.foodItem == newEntry.foodItem);

    if (existingIndex != -1) {
      // Create new entry with combined multiplier
      FoodEntry existingEntry = entries[existingIndex];
      FoodEntry combinedEntry = FoodEntry(
        foodItem: existingEntry.foodItem,
        multiplier: existingEntry.multiplier + newEntry.multiplier,
        calories: existingEntry.calories,
        protein: existingEntry.protein,
        carbs: existingEntry.carbs,
        fat: existingEntry.fat,
        saturatedFat: existingEntry.saturatedFat,
        transFat: existingEntry.transFat,
        cholesterol: existingEntry.cholesterol,
        fiber: existingEntry.fiber,
        sugar: existingEntry.sugar,
        calcium: existingEntry.calcium,
        iron: existingEntry.iron,
        potassium: existingEntry.potassium,
        vitaminD: existingEntry.vitaminD,
        sodium: existingEntry.sodium,
      );

      // Replace existing entry with combined entry
      entries[existingIndex] = combinedEntry;
    } else {
      // Add new entry if no matching entry exists
      entries.add(newEntry);
    }
  }

  void removeEntry(int index) {
    FoodEntry entry = entries[index];

    if (entry.multiplier > 0.5) {
      entries[index] = FoodEntry(
        foodItem: entry.foodItem,
        multiplier: entry.multiplier - 0.5,
        calories: entry.calories,
        protein: entry.protein,
        carbs: entry.carbs,
        fat: entry.fat,
        saturatedFat: entry.saturatedFat,
        transFat: entry.transFat,
        cholesterol: entry.cholesterol,
        fiber: entry.fiber,
        sugar: entry.sugar,
        calcium: entry.calcium,
        iron: entry.iron,
        potassium: entry.potassium,
        vitaminD: entry.vitaminD,
        sodium: entry.sodium,
      );
    } else {
      entries.removeAt(index);
    }
  }

  void increaseMultiplier(FoodEntry entry) {
    int index = entries.indexWhere((e) => e.foodItem == entry.foodItem);
    if (index != -1) {
      FoodEntry existingEntry = entries[index];
      entries[index] = FoodEntry(
        foodItem: existingEntry.foodItem,
        multiplier: existingEntry.multiplier + 0.5,
        calories: existingEntry.calories,
        protein: existingEntry.protein,
        carbs: existingEntry.carbs,
        fat: existingEntry.fat,
        saturatedFat: existingEntry.saturatedFat,
        transFat: existingEntry.transFat,
        cholesterol: existingEntry.cholesterol,
        fiber: existingEntry.fiber,
        sugar: existingEntry.sugar,
        calcium: existingEntry.calcium,
        iron: existingEntry.iron,
        potassium: existingEntry.potassium,
        vitaminD: existingEntry.vitaminD,
        sodium: existingEntry.sodium,
      );
    } else {
      entries.add(entry);
    }
  }

  void decreaseMultiplier(FoodEntry entry) {
    int index = entries.indexWhere((e) => e.foodItem == entry.foodItem);
    if (index != -1) {
      FoodEntry existingEntry = entries[index];
      if (existingEntry.multiplier > 0.5) {
        entries[index] = FoodEntry(
          foodItem: existingEntry.foodItem,
          multiplier: existingEntry.multiplier - 0.5,
          calories: existingEntry.calories,
          protein: existingEntry.protein,
          carbs: existingEntry.carbs,
          fat: existingEntry.fat,
          saturatedFat: existingEntry.saturatedFat,
          transFat: existingEntry.transFat,
          cholesterol: existingEntry.cholesterol,
          fiber: existingEntry.fiber,
          sugar: existingEntry.sugar,
          calcium: existingEntry.calcium,
          iron: existingEntry.iron,
          potassium: existingEntry.potassium,
          vitaminD: existingEntry.vitaminD,
          sodium: existingEntry.sodium,
        );
      } else {
        entries.removeAt(index);
      }
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'entries': entries.map((entry) => entry.toJson()).toList(),
      'totalCalories': totalCalories,
      'totalProtein': totalProtein,
      'totalCarbs': totalCarbs,
      'totalFat': totalFat,
      'totalSaturatedFat': totalSaturatedFat,
      'totalTransFat': totalTransFat,
      'totalCholesterol': totalCholesterol,
      'totalFiber': totalFiber,
      'totalSugar': totalSugar,
      'totalCalcium': totalCalcium,
      'totalIron': totalIron,
      'totalPotassium': totalPotassium,
      'totalVitaminD': totalVitaminD,
      'totalSodium': totalSodium,
      'date': date,
    };
  }

  factory DailyLog.fromJson(Map<String, dynamic> json) {
    final log = DailyLog();
    if (json['entries'] != null) {
      final entriesJson = json['entries'] as List;
      log.entries = entriesJson
          .map((entryJson) =>
              FoodEntry.fromJson(entryJson as Map<String, dynamic>))
          .toList();
    }
    return log;
  }

  void clear() {
    entries.clear();
  }
}

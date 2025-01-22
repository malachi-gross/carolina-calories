import 'package:carolina_calories/models/food_entry.dart';

class DailyLog {
  List<FoodEntry> entries = [];

  DailyLog({List<FoodEntry>? entries}) {
    this.entries = entries ?? [];
  }

  // Macronutrients
  double get totalCalories =>
      entries.fold(0, (sum, entry) => sum + entry.calories);
  double get totalProtein =>
      entries.fold(0, (sum, entry) => sum + entry.protein);
  double get totalCarbs => entries.fold(0, (sum, entry) => sum + entry.carbs);
  double get totalFat => entries.fold(0, (sum, entry) => sum + entry.fat);
  double get totalSaturatedFat =>
      entries.fold(0, (sum, entry) => sum + entry.saturatedFat);
  double get totalTransFat =>
      entries.fold(0, (sum, entry) => sum + entry.transFat);
  double get totalCholesterol =>
      entries.fold(0, (sum, entry) => sum + entry.cholesterol);
  double get totalFiber => entries.fold(0, (sum, entry) => sum + entry.fiber);
  double get totalSugar => entries.fold(0, (sum, entry) => sum + entry.sugar);

  // Micronutrients
  double get totalCalcium =>
      entries.fold(0, (sum, entry) => sum + entry.calcium);
  double get totalIron => entries.fold(0, (sum, entry) => sum + entry.iron);
  double get totalPotassium =>
      entries.fold(0, (sum, entry) => sum + entry.potassium);
  double get totalVitaminD =>
      entries.fold(0, (sum, entry) => sum + entry.vitaminD);
  double get totalSodium => entries.fold(0, (sum, entry) => sum + entry.sodium);

  DateTime get date => DateTime.now();

  void addEntry(FoodEntry entry) {
    entries.add(entry);
  }

  void removeEntry(int index) {
    entries.removeAt(index);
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

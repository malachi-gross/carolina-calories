// daily_log.dart
import 'package:carolina_calories/models/food_entry.dart';

class DailyLog {
  List<FoodEntry> entries = [];

  // Add constructor
  DailyLog({List<FoodEntry>? entries}) {
    this.entries = entries ?? [];
  }

  // Getters remain the same as they calculate values dynamically
  double get totalCalories =>
      entries.fold(0, (sum, entry) => sum + entry.calories);
  double get totalProtein =>
      entries.fold(0, (sum, entry) => sum + entry.protein);
  double get totalCarbs => entries.fold(0, (sum, entry) => sum + entry.carbs);
  double get totalFat => entries.fold(0, (sum, entry) => sum + entry.fat);

  void addEntry(FoodEntry entry) {
    entries.add(entry);
  }

  void removeEntry(int index) {
    entries.removeAt(index);
  }

  // Convert DailyLog to JSON
  Map<String, dynamic> toJson() {
    return {
      'entries': entries.map((entry) => entry.toJson()).toList(),
      // Include calculated totals for easier querying
      'totalCalories': totalCalories,
      'totalProtein': totalProtein,
      'totalCarbs': totalCarbs,
      'totalFat': totalFat,
      'lastUpdated': DateTime.now().toIso8601String(),
    };
  }

  // Create DailyLog from JSON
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

  // Clear all entries
  void clear() {
    entries.clear();
  }
}

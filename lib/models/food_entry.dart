// food_entry.dart
class FoodEntry {
  final String foodItem;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  FoodEntry({
    required this.foodItem,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  // Convert FoodEntry to JSON
  Map<String, dynamic> toJson() {
    return {
      'foodItem': foodItem,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    };
  }

  // Create FoodEntry from JSON
  factory FoodEntry.fromJson(Map<String, dynamic> json) {
    return FoodEntry(
      foodItem: json['foodItem'] as String,
      calories: (json['calories'] as num).toDouble(),
      protein: (json['protein'] as num).toDouble(),
      carbs: (json['carbs'] as num).toDouble(),
      fat: (json['fat'] as num).toDouble(),
    );
  }
}

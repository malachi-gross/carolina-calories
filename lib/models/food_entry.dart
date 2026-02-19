import 'package:carolina_calories/models/nutrition_info.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';

class FoodEntry {
  final String foodItem;
  final double multiplier;
  final NutritionInfo _nutrition;

  // Backward-compatible getters that delegate to NutritionInfo
  double get calories => _nutrition.calories;
  double get protein => _nutrition.protein;
  double get carbs => _nutrition.carbs;
  double get fat => _nutrition.fat;
  double get saturatedFat => _nutrition.saturatedFat;
  double get transFat => _nutrition.transFat;
  double get cholesterol => _nutrition.cholesterol;
  double get fiber => _nutrition.fiber;
  double get sugar => _nutrition.sugar;
  double get calcium => _nutrition.calcium;
  double get iron => _nutrition.iron;
  double get potassium => _nutrition.potassium;
  double get vitaminD => _nutrition.vitaminD;
  double get sodium => _nutrition.sodium;

  /// Access the underlying NutritionInfo
  NutritionInfo get nutrition => _nutrition;

  /// Get nutrition scaled by multiplier
  NutritionInfo get scaledNutrition => _nutrition.scaled(multiplier);

  FoodEntry({
    required this.foodItem,
    this.multiplier = 1.0,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    double saturatedFat = 0,
    double transFat = 0,
    double cholesterol = 0,
    double fiber = 0,
    double sugar = 0,
    double calcium = 0,
    double iron = 0,
    double potassium = 0,
    double vitaminD = 0,
    double sodium = 0,
  }) : _nutrition = NutritionInfo(
          calories: calories,
          protein: protein,
          carbs: carbs,
          fat: fat,
          saturatedFat: saturatedFat,
          transFat: transFat,
          cholesterol: cholesterol,
          fiber: fiber,
          sugar: sugar,
          calcium: calcium,
          iron: iron,
          potassium: potassium,
          vitaminD: vitaminD,
          sodium: sodium,
        );

  /// Private constructor using NutritionInfo directly
  FoodEntry._withNutrition({
    required this.foodItem,
    this.multiplier = 1.0,
    required NutritionInfo nutrition,
  }) : _nutrition = nutrition;

  /// Create a FoodEntry from a FoodItem (dining hall menu item)
  factory FoodEntry.fromFoodItem(FoodItem item, {double multiplier = 1.0}) {
    final menuNutrition = item.nutrition;
    return FoodEntry._withNutrition(
      foodItem: item.name,
      multiplier: multiplier,
      nutrition: menuNutrition != null
          ? NutritionInfo(
              calories: menuNutrition.calories?.toDouble() ?? 0,
              protein: menuNutrition.protein ?? 0,
              carbs: menuNutrition.totalCarbohydrates ?? 0,
              fat: menuNutrition.totalFat ?? 0,
              saturatedFat: menuNutrition.saturatedFat ?? 0,
              transFat: menuNutrition.transFat ?? 0,
              cholesterol: menuNutrition.cholesterol ?? 0,
              fiber: menuNutrition.dietaryFiber ?? 0,
              sugar: menuNutrition.sugars ?? 0,
              sodium: menuNutrition.sodium ?? 0,
            )
          : NutritionInfo.empty(),
    );
  }

  /// Create a copy with optional new values
  FoodEntry copyWith({
    String? foodItem,
    double? multiplier,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? saturatedFat,
    double? transFat,
    double? cholesterol,
    double? fiber,
    double? sugar,
    double? calcium,
    double? iron,
    double? potassium,
    double? vitaminD,
    double? sodium,
  }) {
    return FoodEntry(
      foodItem: foodItem ?? this.foodItem,
      multiplier: multiplier ?? this.multiplier,
      calories: calories ?? _nutrition.calories,
      protein: protein ?? _nutrition.protein,
      carbs: carbs ?? _nutrition.carbs,
      fat: fat ?? _nutrition.fat,
      saturatedFat: saturatedFat ?? _nutrition.saturatedFat,
      transFat: transFat ?? _nutrition.transFat,
      cholesterol: cholesterol ?? _nutrition.cholesterol,
      fiber: fiber ?? _nutrition.fiber,
      sugar: sugar ?? _nutrition.sugar,
      calcium: calcium ?? _nutrition.calcium,
      iron: iron ?? _nutrition.iron,
      potassium: potassium ?? _nutrition.potassium,
      vitaminD: vitaminD ?? _nutrition.vitaminD,
      sodium: sodium ?? _nutrition.sodium,
    );
  }

  /// Keep toJson output identical for Firestore compatibility (flat structure)
  Map<String, dynamic> toJson() {
    return {
      'foodItem': foodItem,
      'multiplier': multiplier,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'saturatedFat': saturatedFat,
      'transFat': transFat,
      'cholesterol': cholesterol,
      'fiber': fiber,
      'sugar': sugar,
      'calcium': calcium,
      'iron': iron,
      'potassium': potassium,
      'vitaminD': vitaminD,
      'sodium': sodium,
    };
  }

  factory FoodEntry.fromJson(Map<String, dynamic> json) {
    return FoodEntry(
      foodItem: json['foodItem'] as String,
      multiplier: (json['multiplier'] as num?)?.toDouble() ?? 1.0,
      calories: (json['calories'] as num).toDouble(),
      protein: (json['protein'] as num).toDouble(),
      carbs: (json['carbs'] as num).toDouble(),
      fat: (json['fat'] as num).toDouble(),
      saturatedFat: (json['saturatedFat'] as num?)?.toDouble() ?? 0,
      transFat: (json['transFat'] as num?)?.toDouble() ?? 0,
      cholesterol: (json['cholesterol'] as num?)?.toDouble() ?? 0,
      fiber: (json['fiber'] as num?)?.toDouble() ?? 0,
      sugar: (json['sugar'] as num?)?.toDouble() ?? 0,
      calcium: (json['calcium'] as num?)?.toDouble() ?? 0,
      iron: (json['iron'] as num?)?.toDouble() ?? 0,
      potassium: (json['potassium'] as num?)?.toDouble() ?? 0,
      vitaminD: (json['vitaminD'] as num?)?.toDouble() ?? 0,
      sodium: (json['sodium'] as num?)?.toDouble() ?? 0,
    );
  }
}

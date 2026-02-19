/// Shared nutrition information model used by FoodEntry and FoodItem.
/// Provides consistent types and utility methods for nutrition calculations.
class NutritionInfo {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double saturatedFat;
  final double transFat;
  final double cholesterol;
  final double fiber;
  final double sugar;
  final double calcium;
  final double iron;
  final double potassium;
  final double vitaminD;
  final double sodium;

  const NutritionInfo({
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.saturatedFat = 0,
    this.transFat = 0,
    this.cholesterol = 0,
    this.fiber = 0,
    this.sugar = 0,
    this.calcium = 0,
    this.iron = 0,
    this.potassium = 0,
    this.vitaminD = 0,
    this.sodium = 0,
  });

  /// Create an empty NutritionInfo with all zeros
  factory NutritionInfo.empty() => const NutritionInfo();

  /// Create from JSON (Firestore format with flat structure)
  factory NutritionInfo.fromJson(Map<String, dynamic> json) {
    return NutritionInfo(
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0,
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

  /// Create from dining hall menu data format (nested structure with amounts)
  factory NutritionInfo.fromMenuMap(Map<String, dynamic> data) {
    return NutritionInfo(
      calories: (data['calories'] as num?)?.toDouble() ?? 0,
      protein: (data['protein']?['amount'] as num?)?.toDouble() ?? 0,
      carbs: (data['total_carbohydrates']?['amount'] as num?)?.toDouble() ?? 0,
      fat: (data['total_fat']?['amount'] as num?)?.toDouble() ?? 0,
      saturatedFat: (data['saturated_fat']?['amount'] as num?)?.toDouble() ?? 0,
      transFat: (data['trans_fat']?['amount'] as num?)?.toDouble() ?? 0,
      cholesterol: (data['cholesterol']?['amount'] as num?)?.toDouble() ?? 0,
      fiber: (data['dietary_fiber']?['amount'] as num?)?.toDouble() ?? 0,
      sugar: (data['sugars']?['amount'] as num?)?.toDouble() ?? 0,
      sodium: (data['sodium']?['amount'] as num?)?.toDouble() ?? 0,
      // These are typically not in menu data, default to 0
      calcium: 0,
      iron: 0,
      potassium: 0,
      vitaminD: 0,
    );
  }

  /// Convert to JSON (flat structure for Firestore)
  Map<String, dynamic> toJson() {
    return {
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

  /// Return a new NutritionInfo scaled by multiplier
  NutritionInfo scaled(double multiplier) {
    return NutritionInfo(
      calories: calories * multiplier,
      protein: protein * multiplier,
      carbs: carbs * multiplier,
      fat: fat * multiplier,
      saturatedFat: saturatedFat * multiplier,
      transFat: transFat * multiplier,
      cholesterol: cholesterol * multiplier,
      fiber: fiber * multiplier,
      sugar: sugar * multiplier,
      calcium: calcium * multiplier,
      iron: iron * multiplier,
      potassium: potassium * multiplier,
      vitaminD: vitaminD * multiplier,
      sodium: sodium * multiplier,
    );
  }

  /// Add two NutritionInfo objects together
  NutritionInfo operator +(NutritionInfo other) {
    return NutritionInfo(
      calories: calories + other.calories,
      protein: protein + other.protein,
      carbs: carbs + other.carbs,
      fat: fat + other.fat,
      saturatedFat: saturatedFat + other.saturatedFat,
      transFat: transFat + other.transFat,
      cholesterol: cholesterol + other.cholesterol,
      fiber: fiber + other.fiber,
      sugar: sugar + other.sugar,
      calcium: calcium + other.calcium,
      iron: iron + other.iron,
      potassium: potassium + other.potassium,
      vitaminD: vitaminD + other.vitaminD,
      sodium: sodium + other.sodium,
    );
  }

  @override
  String toString() => 'NutritionInfo(calories: $calories, protein: $protein, carbs: $carbs, fat: $fat)';
}

class FoodEntry {
  final String foodItem;
  final double multiplier;

  // Macronutrients
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double saturatedFat;
  final double transFat;
  final double cholesterol;
  final double fiber;
  final double sugar;
  // Micronutrients
  final double calcium;
  final double iron;
  final double potassium;
  final double vitaminD;
  final double sodium;

  FoodEntry({
    required this.foodItem,
    this.multiplier = 1.0,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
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

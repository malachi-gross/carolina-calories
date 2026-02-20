import 'package:flutter/material.dart';

import '../../../../../models/food_entry.dart';

/// A compact nutrition summary showing total calories and protein.
class NutritionSummary extends StatelessWidget {
  final List<FoodEntry> meals;

  const NutritionSummary({
    super.key,
    required this.meals,
  });

  int get _totalCalories => meals
      .fold(0.0, (total, meal) => total + meal.calories * meal.multiplier)
      .round();

  int get _totalProtein => meals
      .fold(0.0, (total, meal) => total + meal.protein * meal.multiplier)
      .round();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$_totalCalories kcal',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: Theme.of(context).primaryColor,
              ),
            ),
            Text(
              '$_totalProtein g protein',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

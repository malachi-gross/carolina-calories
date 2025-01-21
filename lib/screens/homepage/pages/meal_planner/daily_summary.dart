import 'package:flutter/material.dart';

import '../../../../config/app_theme.dart';
import '../../../../models/food_entry.dart';

class DailySummary extends StatefulWidget {
  final Map<String, dynamic> nutritionTargets;
  final String dateStr;
  final Map<String, Map<String, List<FoodEntry>>> weeklyPlan;

  const DailySummary({
    super.key,
    required this.nutritionTargets,
    required this.dateStr,
    required this.weeklyPlan,
  });

  @override
  State<DailySummary> createState() => _DailySummaryState();
}

class _DailySummaryState extends State<DailySummary> {
  Map<String, double> totals = {};
  Map<String, dynamic> targets = {};

  @override
  void initState() {
    super.initState();
    totals = _calculateDailyTotals(widget.dateStr, widget.weeklyPlan);
    targets = widget.nutritionTargets;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Daily Summary",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  "${totals['calories']?.round()} / ${targets['calories']} kcal",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildNutrientProgressBar(
              "Protein",
              totals['protein']!.toDouble(),
              targets['protein']!.toDouble(),
              AppTheme.protein,
              "g",
            ),
            const SizedBox(height: 12),
            _buildNutrientProgressBar(
              "Carbs",
              totals['carbs']!.toDouble(),
              targets['carbs']!.toDouble(),
              AppTheme.carbs,
              "g",
            ),
            const SizedBox(height: 12),
            _buildNutrientProgressBar(
              "Fat",
              totals['fat']!.toDouble(),
              targets['fat']!.toDouble(),
              AppTheme.fats,
              "g",
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutrientProgressBar(
    String label,
    double current,
    double target,
    Color color,
    String unit,
  ) {
    final percentage = (current / target).clamp(0.0, 1.0);
    final remaining = (target - current).round();
    final percentageText = (percentage * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              "${current.round()}/$target$unit",
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Stack(
          children: [
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            FractionallySizedBox(
              widthFactor: percentage,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (remaining > 0)
                Text(
                  "$remaining$unit remaining",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              Text(
                "$percentageText%",
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Map<String, double> _calculateDailyTotals(
    String dateStr, Map<String, Map<String, List<FoodEntry>>> weeklyPlan) {
  double totalCalories = 0;
  double totalProtein = 0;
  double totalCarbs = 0;
  double totalFat = 0;

  weeklyPlan[dateStr]?.forEach((mealTime, meals) {
    for (var meal in meals) {
      totalCalories += meal.calories;
      totalProtein += meal.protein;
      totalCarbs += meal.carbs;
      totalFat += meal.fat;
    }
  });

  return {
    'calories': totalCalories,
    'protein': totalProtein,
    'carbs': totalCarbs,
    'fat': totalFat,
  };
}

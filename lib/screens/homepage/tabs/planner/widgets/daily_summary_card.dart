import 'package:flutter/material.dart';

import '../../../../../config/app_theme.dart';
import '../../../../../widgets/nutrition/nutrient_row.dart';

/// A card showing the daily nutrition summary with progress bars.
class DailySummaryCard extends StatelessWidget {
  final Map<String, double> totals;
  final Map<String, dynamic> targets;

  const DailySummaryCard({
    super.key,
    required this.totals,
    required this.targets,
  });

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
            NutrientProgressBar(
              label: "Protein",
              current: totals['protein']!.toDouble(),
              target: targets['protein']!.toDouble(),
              color: AppTheme.protein,
              unit: "g",
            ),
            const SizedBox(height: 12),
            NutrientProgressBar(
              label: "Carbs",
              current: totals['carbs']!.toDouble(),
              target: targets['carbs']!.toDouble(),
              color: AppTheme.carbs,
              unit: "g",
            ),
            const SizedBox(height: 12),
            NutrientProgressBar(
              label: "Fat",
              current: totals['fat']!.toDouble(),
              target: targets['fat']!.toDouble(),
              color: AppTheme.fats,
              unit: "g",
            ),
          ],
        ),
      ),
    );
  }
}

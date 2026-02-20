import 'package:flutter/material.dart';

import '../../../../../config/app_theme.dart';
import '../../../../../widgets/nutrition/nutrient_row.dart';

/// A card displaying detailed nutrient information.
class DetailedNutrientsCard extends StatelessWidget {
  final List<NutrientData> nutrients;
  final String title;

  const DetailedNutrientsCard({
    super.key,
    required this.nutrients,
    this.title = 'Detailed Nutrients',
  });

  @override
  Widget build(BuildContext context) {
    final visibleNutrients =
        nutrients.where((n) => n.value.isNotEmpty).toList();

    if (visibleNutrients.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.navyBlue,
              ),
            ),
            const Divider(height: 24),
            ...visibleNutrients.map(
              (nutrient) => NutrientRow(
                nutrient: nutrient.name,
                value: nutrient.value,
                percentage: nutrient.percentage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Data class for nutrient information.
class NutrientData {
  final String name;
  final String value;
  final String? percentage;

  const NutrientData({
    required this.name,
    required this.value,
    this.percentage,
  });
}

import 'package:flutter/material.dart';

import '../../../../../config/app_theme.dart';
import '../../../../../widgets/nutrition/macro_circle.dart';

/// A card displaying macronutrient circles (protein, carbs, fat).
class MacronutrientsCard extends StatelessWidget {
  final String proteinValue;
  final String carbsValue;
  final String fatValue;
  final String? proteinPercentage;
  final String? carbsPercentage;
  final String? fatPercentage;
  final String? servingSize;

  const MacronutrientsCard({
    super.key,
    required this.proteinValue,
    required this.carbsValue,
    required this.fatValue,
    this.proteinPercentage,
    this.carbsPercentage,
    this.fatPercentage,
    this.servingSize,
  });

  @override
  Widget build(BuildContext context) {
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Macronutrients',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navyBlue,
                  ),
                ),
                if (servingSize != null && servingSize!.isNotEmpty)
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'Serving Size: ',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[800],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: servingSize,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                MacroCircle(
                  label: 'Protein',
                  value: proteinValue,
                  percentage: proteinPercentage,
                ),
                MacroCircle(
                  label: 'Carbs',
                  value: carbsValue,
                  percentage: carbsPercentage,
                ),
                MacroCircle(
                  label: 'Fat',
                  value: fatValue,
                  percentage: fatPercentage,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

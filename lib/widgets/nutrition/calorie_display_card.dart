import 'package:flutter/material.dart';

import '../../config/app_theme.dart';

/// A card widget displaying calorie count with percentage of daily goal.
/// Used in nutrition info screens to prominently display calorie information.
class CalorieDisplayCard extends StatelessWidget {
  final double calories;
  final double targetCalories;
  final Color? accentColor;

  const CalorieDisplayCard({
    super.key,
    required this.calories,
    required this.targetCalories,
    this.accentColor,
  });

  int get _percentage => ((calories / targetCalories) * 100).round();

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? AppTheme.carolinaBlue;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            calories.round().toString(),
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: AppTheme.navyBlue,
            ),
          ),
          Text(
            'calories',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color),
            ),
            child: Text(
              '$_percentage% of daily goal',
              style: TextStyle(
                fontSize: 14,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A simpler calorie display without the percentage badge.
/// Used in summary cards where space is limited.
class SimpleCalorieDisplay extends StatelessWidget {
  final double calories;
  final String? label;

  const SimpleCalorieDisplay({
    super.key,
    required this.calories,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          calories.round().toString(),
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppTheme.navyBlue,
          ),
        ),
        Text(
          label ?? 'calories',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

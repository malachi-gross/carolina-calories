// lib/features/food_log/widgets/daily_summary_card.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/daily_log.dart';
import '../../../../../config/app_theme.dart';
import 'log_indicators.dart';

class DailySummary extends StatelessWidget {
  final DailyLog? dailyLog;
  final DateTime selectedDate;
  final Map<String, dynamic>? nutritionTargets;
  final bool isWeightGain;
  final VoidCallback onDateSelect;

  const DailySummary({
    super.key,
    required this.dailyLog,
    required this.selectedDate,
    required this.nutritionTargets,
    required this.isWeightGain,
    required this.onDateSelect,
  });

  @override
  Widget build(BuildContext context) {
    final totalCals = dailyLog?.totalCalories ?? 0;
    final targetCals = nutritionTargets?['calories'].toDouble() ?? 2000.0;
    final caloriePercentage =
        (totalCals / targetCals * 100).clamp(0.0, double.infinity);
    final isOverCalories = totalCals > targetCals;
    Color progressColor = AppTheme.carolinaBlue;

    if (isOverCalories) {
      progressColor = isWeightGain ? Colors.green : Colors.red;
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildHeader(context),
            const SizedBox(height: 24),
            _buildCalorieCircle(
              totalCals,
              targetCals,
              caloriePercentage,
              isOverCalories,
              progressColor,
              context,
            ),
            const SizedBox(height: 24),
            _buildMacronutrients(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daily Summary',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('EEEE, MMMM d').format(selectedDate),
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        IconButton(
          icon: const Icon(Icons.calendar_today),
          onPressed: onDateSelect,
        ),
      ],
    );
  }

  Widget _buildCalorieCircle(
      double totalCals,
      double targetCals,
      double percentage,
      bool isOverCalories,
      Color progressColor,
      BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          height: 120,
          width: 120,
          child: CircularProgressIndicator(
            value: (totalCals / targetCals).clamp(0.0, 1.0),
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            strokeWidth: 12,
          ),
        ),
        Column(
          children: [
            Text(
              totalCals.toStringAsFixed(0),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: progressColor,
              ),
            ),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 14,
                color: progressColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMacronutrients() {
    return Row(
      children: [
        Expanded(
          child: NutrientIndicator(
            label: 'Protein',
            value: dailyLog?.totalProtein ?? 0,
            maxValue: nutritionTargets?['protein'].toDouble() ?? 50,
            color: AppTheme.protein,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: NutrientIndicator(
            label: 'Carbs',
            value: dailyLog?.totalCarbs ?? 0,
            maxValue: nutritionTargets?['carbs'].toDouble() ?? 250,
            color: AppTheme.carbs,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: NutrientIndicator(
            label: 'Fat',
            value: dailyLog?.totalFat ?? 0,
            maxValue: nutritionTargets?['fat'].toDouble() ?? 70,
            color: AppTheme.fats,
          ),
        ),
      ],
    );
  }
}

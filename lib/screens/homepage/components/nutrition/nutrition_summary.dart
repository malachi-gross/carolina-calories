import 'package:flutter/material.dart';
import 'package:carolina_calories/models/daily_log.dart';

import '../../../../config/app_theme.dart';
import '../../../../models/food_entry.dart';
import 'macro_card.dart';
import 'progress_section.dart';

class NutritionSummary extends StatefulWidget {
  final DailyLog dailyLog;
  final Map<String, dynamic>? nutritionTargets;
  final bool isWeightGain;

  const NutritionSummary({
    super.key,
    required this.dailyLog,
    this.nutritionTargets,
    this.isWeightGain = false,
  });

  @override
  State<NutritionSummary> createState() => _NutritionSummaryState();
}

class _NutritionSummaryState extends State<NutritionSummary> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.restaurant_menu,
                  color: AppTheme.carolinaBlue, size: 28),
              SizedBox(width: 12),
              Text(
                'Today\'s Nutrition',
                style: TextStyle(
                    color: AppTheme.carolinaBlue,
                    fontSize: 28,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildCalorieCard(),
          const SizedBox(height: 24),
          const Text(
            'Nutrients',
            style: TextStyle(
                color: AppTheme.carolinaBlue,
                fontSize: 20,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildMacroCards(),
          const SizedBox(height: 24),
          _buildNutrientGrid(),
          const Text(
            'Vitamins & Minerals',
            style: TextStyle(
              color: AppTheme.carolinaBlue,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildVitaminsMineralsGrid(),
        ],
      ),
    );
  }

  Widget _buildCalorieCard() {
    final calorieTarget = widget.nutritionTargets?['calories'] ?? 2000;
    final progress = widget.dailyLog.totalCalories / calorieTarget;
    final isExceeded = progress > 1.0;

    // Determine color based on goal type and progress
    Color progressColor = AppTheme.carolinaBlue;
    if (isExceeded) {
      progressColor = widget.isWeightGain ? Colors.green : Colors.red;
    } else if (progress >= 0.99) {
      // Allow small rounding errors
      progressColor =
          widget.isWeightGain ? Colors.green : AppTheme.carolinaBlue;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            progressColor,
            progressColor.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: progressColor.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Calories',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${(progress * 100).toInt()}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Container(
                    height: 12,
                    width: constraints.maxWidth,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 12,
                    width: constraints.maxWidth * progress.clamp(0.0, 1.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${widget.dailyLog.totalCalories.toInt()} kcal',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'of $calorieTarget kcal',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double getNutrientAmount(FoodEntry entry, String nutrientName) {
    switch (nutrientName.toLowerCase()) {
      case 'protein':
        return entry.protein;
      case 'carbs':
        return entry.carbs;
      case 'fat':
        return entry.fat;
      case 'saturated fat':
        return entry.saturatedFat;
      case 'trans fat':
        return entry.transFat;
      case 'sodium':
        return entry.sodium;
      case 'fiber':
        return entry.fiber;
      case 'sugar':
        return entry.sugar;
      case 'cholesterol':
        return entry.cholesterol;
      case 'calcium':
        return entry.calcium;
      case 'iron':
        return entry.iron;
      case 'vitamin d':
        return entry.vitaminD;
      case 'potassium':
        return entry.potassium;
      default:
        return 0.0;
    }
  }

  Widget _buildMacroCards() {
    final macros = [
      {
        'label': 'Protein',
        'current': widget.dailyLog.totalProtein,
        'target': widget.nutritionTargets?['protein'] ?? 50,
        'unit': 'g',
        'color': AppTheme.protein,
        'icon': Icons.fitness_center,
        'warnOnExcess': false,
      },
      {
        'label': 'Carbs',
        'current': widget.dailyLog.totalCarbs,
        'target': widget.nutritionTargets?['carbs'] ?? 250,
        'unit': 'g',
        'color': AppTheme.carbs,
        'icon': Icons.grain,
        'warnOnExcess': true,
        'warningThreshold': 1.5,
      },
      {
        'label': 'Fat',
        'current': widget.dailyLog.totalFat,
        'target': widget.nutritionTargets?['fat'] ?? 70,
        'unit': 'g',
        'color': AppTheme.fats,
        'icon': Icons.water_drop,
        'warnOnExcess': true,
        'warningThreshold': 1.5,
      },
    ];

    return Row(
      children: macros.map((macro) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: MacroCard(
              label: macro['label'] as String,
              current: macro['current'] as num,
              target: macro['target'] as num,
              unit: macro['unit'] as String,
              color: macro['color'] as Color,
              icon: macro['icon'] as IconData,
              warnOnExcess: macro['warnOnExcess'] as bool? ?? true,
              warningThreshold: macro['warningThreshold'] as double?,
              entries: widget.dailyLog.entries,
              getNutrientAmount: (entry) =>
                  getNutrientAmount(entry, macro['label'] as String),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildNutrientGrid() {
    final nutrients = [
      {
        'label': 'Sodium',
        'current': widget.dailyLog.totalSodium,
        'target': widget.nutritionTargets?['sodium'] ?? 2300,
        'unit': 'mg',
        'color': Colors.blue,
        'warnOnExcess': true,
        'warningThreshold': 1.0,
      },
      {
        'label': 'Fiber',
        'current': widget.dailyLog.totalFiber,
        'target': widget.nutritionTargets?['fiber'] ?? 25,
        'unit': 'g',
        'color': Colors.teal,
        'warnOnExcess': false,
      },
      {
        'label': 'Sugar',
        'current': widget.dailyLog.totalSugar,
        'target': widget.nutritionTargets?['sugar'] ?? 36,
        'unit': 'g',
        'color': Colors.pink,
        'warnOnExcess': true,
        'warningThreshold': 1.0,
      },
      {
        'label': 'Cholesterol',
        'current': widget.dailyLog.totalCholesterol,
        'target': widget.nutritionTargets?['cholesterol'] ?? 300,
        'unit': 'mg',
        'color': Colors.deepOrange,
        'warnOnExcess': true,
        'warningThreshold': 1.5,
      },
      {
        'label': 'Saturated Fat',
        'current': widget.dailyLog.totalSaturatedFat,
        'target': widget.nutritionTargets?['saturatedFats'] ?? 22,
        'unit': 'g',
        'color': Colors.indigoAccent,
        'warnOnExcess': true,
        'warningThreshold': 1.0,
      },
      {
        'label': 'Trans Fat',
        'current': widget.dailyLog.totalTransFat,
        'target': widget.nutritionTargets?['transFat'] ?? 2.2,
        'unit': 'g',
        'color': Colors.deepPurple,
        'warnOnExcess': true,
        'warningThreshold': 1.0,
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.5,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
      ),
      itemCount: nutrients.length,
      itemBuilder: (context, index) {
        final micro = nutrients[index];
        return ProgressSection(
          label: micro['label'] as String,
          current: micro['current'].toDouble(),
          target: micro['target'].toDouble(),
          suffix: micro['unit'] as String,
          color: micro['color'] as Color,
          warnOnExcess: micro['warnOnExcess'] as bool,
          warningThreshold: micro['warningThreshold'] as double?,
          entries: widget.dailyLog.entries,
          getNutrientAmount: (entry) =>
              getNutrientAmount(entry, micro['label'] as String),
        );
      },
    );
  }

  Widget _buildVitaminsMineralsGrid() {
    final vitsMins = [
      {
        'label': 'Calcium',
        'current': widget.dailyLog.totalCalcium,
        'target': widget.nutritionTargets?['calcium'] ?? 1000,
        'unit': 'mg',
        'color': Colors.purple,
        'warnOnExcess': true,
        'warningThreshold': 2.5,
      },
      {
        'label': 'Iron',
        'current': widget.dailyLog.totalIron,
        'target': widget.nutritionTargets?['iron'] ?? 18,
        'unit': 'mg',
        'color': Colors.cyan,
        'warnOnExcess': true,
        'warningThreshold': 5.5,
      },
      {
        'label': 'Vitamin D',
        'current': widget.dailyLog.totalVitaminD,
        'target': widget.nutritionTargets?['vitaminD'] ?? 15,
        'unit': 'mcg',
        'color': Colors.amber,
        'warnOnExcess': false,
      },
      {
        'label': 'Potassium',
        'current': widget.dailyLog.totalPotassium,
        'target': widget.nutritionTargets?['potassium'] ?? 3500,
        'unit': 'mg',
        'color': Colors.green,
        'warnOnExcess': true,
        'warningThreshold': 1.5,
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.5,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
      ),
      itemCount: vitsMins.length,
      itemBuilder: (context, index) {
        final vitMin = vitsMins[index];
        return ProgressSection(
          label: vitMin['label'] as String,
          current: vitMin['current'].toDouble(),
          target: vitMin['target'].toDouble(),
          suffix: vitMin['unit'] as String,
          color: vitMin['color'] as Color,
          warnOnExcess: vitMin['warnOnExcess'] as bool,
          warningThreshold: vitMin['warningThreshold'] as double?,
          entries: widget.dailyLog.entries,
          getNutrientAmount: (entry) =>
              getNutrientAmount(entry, vitMin['label'] as String),
        );
      },
    );
  }
}

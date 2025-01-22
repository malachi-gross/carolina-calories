import 'package:flutter/material.dart';
import 'package:carolina_calories/models/food_entry.dart';
import '../../../../../config/app_theme.dart';
import 'log_indicators.dart';

class EntryCard extends StatelessWidget {
  final Map<String, dynamic> groupedEntry;
  final Map<String, dynamic>? nutritionTargets;
  final bool isToday;
  final Function(FoodEntry) onRemove;
  final Function(FoodEntry) onAdd;

  const EntryCard({
    super.key,
    required this.groupedEntry,
    required this.nutritionTargets,
    required this.isToday,
    required this.onRemove,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final entry = groupedEntry['entry'] as FoodEntry;
    final count = groupedEntry['count'] as int;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        shape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding: const EdgeInsets.all(16),
        leading: _buildCalorieBox(context, entry, count),
        title: _buildTitle(context, entry, count),
        children: [
          _buildExpandedContent(context, entry, count),
        ],
      ),
    );
  }

  Widget _buildCalorieBox(BuildContext context, FoodEntry entry, int count) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          '${(entry.calories * count).toStringAsFixed(0)}\ncal',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildTitle(BuildContext context, FoodEntry entry, int count) {
    return Row(
      children: [
        Expanded(
          child: Text(
            entry.foodItem,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (count > 1)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'x$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ),
        if (isToday) ...[
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            color: Colors.red[400],
            onPressed: () => onRemove(entry),
            tooltip: 'Remove one',
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            color: Theme.of(context).primaryColor,
            onPressed: () => onAdd(entry),
            tooltip: 'Add one more',
          ),
        ],
      ],
    );
  }

  Widget _buildExpandedContent(
      BuildContext context, FoodEntry entry, int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 12),
        Text(
          'Total Values (x$count)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 8),
        _buildMacronutrients(entry, count),
        const SizedBox(height: 16),
        _buildDietaryComponents(entry, count),
        const SizedBox(height: 16),
        _buildMineralsAndVitamins(entry, count),
      ],
    );
  }

  Widget _buildMacronutrients(FoodEntry entry, int count) {
    return Row(
      children: [
        Expanded(
          child: MacroIndicator(
            label: 'Protein',
            value: entry.protein * count,
            maxValue: nutritionTargets?['protein'].toDouble() ?? 50,
            color: AppTheme.protein,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MacroIndicator(
            label: 'Carbs',
            value: entry.carbs * count,
            maxValue: nutritionTargets?['carbs'].toDouble() ?? 250,
            color: AppTheme.carbs,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MacroIndicator(
            label: 'Fat',
            value: entry.fat * count,
            maxValue: nutritionTargets?['fat'].toDouble() ?? 70,
            color: AppTheme.fats,
          ),
        ),
      ],
    );
  }

  Widget _buildDietaryComponents(FoodEntry entry, int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dietary Components',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: NutrientDetail(
                label: 'Cholesterol',
                value: entry.cholesterol * count,
                target: nutritionTargets?['cholesterol']?.toDouble() ?? 300,
                threshold: 1.5,
                unit: 'mg',
                icon: Icons.monitor_heart_outlined,
                color: Colors.red[400]!,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Fiber',
                value: entry.fiber * count,
                target: nutritionTargets?['fiber']?.toDouble() ?? 25,
                unit: 'g',
                icon: Icons.grass_outlined,
                color: Colors.green,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Sugar',
                value: entry.sugar * count,
                target: nutritionTargets?['sugar']?.toDouble() ?? 25,
                threshold: 1.0,
                unit: 'g',
                icon: Icons.cookie_outlined,
                color: Colors.pink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: NutrientDetail(
                label: 'Saturated Fat',
                value: entry.saturatedFat * count,
                target: nutritionTargets?['saturatedFat']?.toDouble() ?? 20,
                threshold: 1.0,
                unit: 'g',
                icon: Icons.oil_barrel_outlined,
                color: Colors.red[400]!,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Trans Fat',
                value: entry.transFat * count,
                target: nutritionTargets?['transFat']?.toDouble() ?? 2,
                unit: 'g',
                icon: Icons.fastfood_outlined,
                color: Colors.green,
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _buildMineralsAndVitamins(FoodEntry entry, int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Minerals & Vitamins',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: NutrientDetail(
                label: 'Calcium',
                value: entry.calcium * count,
                target: nutritionTargets?['calcium']?.toDouble() ?? 1000,
                threshold: 2.5,
                unit: 'mg',
                icon: Icons.bubble_chart_outlined,
                color: Colors.blue[300]!,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Iron',
                value: entry.iron * count,
                target: nutritionTargets?['iron']?.toDouble() ?? 18,
                threshold: 5.5,
                unit: 'mg',
                icon: Icons.fitness_center_outlined,
                color: Colors.brown,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Potassium',
                value: entry.potassium * count,
                target: nutritionTargets?['potassium']?.toDouble() ?? 3500,
                threshold: 1.5,
                unit: 'mg',
                icon: Icons.bolt_outlined,
                color: Colors.purple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: NutrientDetail(
                label: 'Vitamin D',
                value: entry.vitaminD * count,
                target: nutritionTargets?['vitaminD']?.toDouble() ?? 20,
                unit: 'mcg',
                icon: Icons.wb_sunny_outlined,
                color: Colors.orange,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Sodium',
                value: entry.sodium * count,
                target: nutritionTargets?['sodium']?.toDouble() ?? 2300,
                threshold: 1.0,
                unit: 'mg',
                icon: Icons.water_drop_outlined,
                color: Colors.blue,
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }
}

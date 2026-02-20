import 'package:flutter/material.dart';

import '../../../../../widgets/common/app_text_field.dart';

/// Section for editing custom nutrition targets.
/// Only visible when manual goals mode is enabled.
class NutritionTargetsSection extends StatelessWidget {
  final bool manualGoals;
  final TextEditingController caloriesController;
  final TextEditingController proteinController;
  final TextEditingController carbsController;
  final TextEditingController fatController;
  final TextEditingController saturatedFatController;
  final TextEditingController transFatController;
  final TextEditingController fiberController;
  final TextEditingController calciumController;
  final TextEditingController ironController;
  final TextEditingController potassiumController;
  final TextEditingController vitaminDController;
  final TextEditingController sodiumController;

  const NutritionTargetsSection({
    super.key,
    required this.manualGoals,
    required this.caloriesController,
    required this.proteinController,
    required this.carbsController,
    required this.fatController,
    required this.saturatedFatController,
    required this.transFatController,
    required this.fiberController,
    required this.calciumController,
    required this.ironController,
    required this.potassiumController,
    required this.vitaminDController,
    required this.sodiumController,
  });

  @override
  Widget build(BuildContext context) {
    if (!manualGoals) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.restaurant_menu_outlined, color: Color(0xFF4B9CD3)),
              SizedBox(width: 12),
              Text(
                'Nutrition Targets',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          NutritionTextField(
            controller: caloriesController,
            label: 'Daily Calories',
            suffix: 'kcal',
          ),
          const SizedBox(height: 16),
          const Text(
            'Macronutrients',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF13294B),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: NutritionTextField(
                  controller: proteinController,
                  label: 'Protein',
                  suffix: 'g',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: NutritionTextField(
                  controller: carbsController,
                  label: 'Carbs',
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: NutritionTextField(
                  controller: fatController,
                  label: 'Fat',
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: NutritionTextField(
                  controller: saturatedFatController,
                  label: 'Saturated Fat',
                  suffix: 'g',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: NutritionTextField(
                  controller: transFatController,
                  label: 'Trans Fat',
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Micronutrients',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF13294B),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: NutritionTextField(
                  controller: calciumController,
                  label: 'Calcium',
                  suffix: 'mg',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: NutritionTextField(
                  controller: ironController,
                  label: 'Iron',
                  suffix: 'mg',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: NutritionTextField(
                  controller: potassiumController,
                  label: 'Potassium',
                  suffix: 'mg',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: NutritionTextField(
                  controller: vitaminDController,
                  label: 'Vitamin D',
                  suffix: 'mcg',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: NutritionTextField(
                  controller: sodiumController,
                  label: 'Sodium',
                  suffix: 'mg',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: NutritionTextField(
                  controller: fiberController,
                  label: 'Fiber',
                  suffix: 'g',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

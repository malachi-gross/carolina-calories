import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../models/food_entry.dart';
import 'meal_item_card.dart';
import 'nutrition_summary.dart';

/// A card displaying a meal time slot with its meals.
class MealTimeCard extends StatelessWidget {
  final String date;
  final String mealTime;
  final List<FoodEntry> meals;
  final VoidCallback onAddMeal;
  final VoidCallback? onAddAllToLog;
  final void Function(FoodEntry meal, bool increase) onMealQuantityChanged;
  final void Function(FoodEntry meal) onMealRemoved;

  const MealTimeCard({
    super.key,
    required this.date,
    required this.mealTime,
    required this.meals,
    required this.onAddMeal,
    this.onAddAllToLog,
    required this.onMealQuantityChanged,
    required this.onMealRemoved,
  });

  bool get _isToday =>
      DateFormat('yyyy-MM-dd').format(DateTime.now()) == date;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Text(
                  mealTime,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade800,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: Colors.grey,
                  ),
                  onPressed: onAddMeal,
                ),
                const Spacer(),
                // Only show "Add All" button for today's date
                if (meals.isNotEmpty && _isToday && onAddAllToLog != null)
                  TextButton.icon(
                    onPressed: onAddAllToLog,
                    icon: const Icon(Icons.playlist_add_check, size: 18),
                    label:
                        const Text('Add All', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                if (meals.isNotEmpty) NutritionSummary(meals: meals),
              ],
            ),
          ),
          if (meals.isEmpty)
            _buildEmptyCard(context)
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: meals.length,
              itemBuilder: (context, index) => MealItemCard(
                meal: meals[index],
                onQuantityChanged: (increase) =>
                    onMealQuantityChanged(meals[index], increase),
                onRemoved: () => onMealRemoved(meals[index]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard(BuildContext context) {
    return GestureDetector(
      onTap: onAddMeal,
      child: Card(
        child: Container(
          height: 100,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.restaurant,
                size: 32,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 8),
              Text(
                'No meals planned',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

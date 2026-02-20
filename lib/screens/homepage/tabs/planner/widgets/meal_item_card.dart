import 'package:flutter/material.dart';

import '../../../../../config/app_theme.dart';
import '../../../../../models/food_entry.dart';
import '../../../../../widgets/nutrition/nutrient_row.dart';

/// A dismissible card displaying a meal item with quantity controls.
class MealItemCard extends StatelessWidget {
  final FoodEntry meal;
  final void Function(bool increase) onQuantityChanged;
  final VoidCallback onRemoved;

  const MealItemCard({
    super.key,
    required this.meal,
    required this.onQuantityChanged,
    required this.onRemoved,
  });

  String get _multiplierDisplay {
    final multiplier = meal.multiplier;
    return (multiplier % 1 == 0)
        ? multiplier.toInt().toString()
        : multiplier.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final multiplier = meal.multiplier;

    return Dismissible(
      key: Key('${meal.foodItem}_${meal.hashCode}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.red.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20.0),
        child: Icon(
          Icons.delete_outline,
          color: Colors.red.shade700,
        ),
      ),
      onDismissed: (_) => onRemoved(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ExpansionTile(
          shape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: const EdgeInsets.all(16),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.restaurant_menu,
              color: Theme.of(context).primaryColor,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  meal.foodItem,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.remove_circle_outline,
                      color: multiplier > 0.5
                          ? Theme.of(context).primaryColor
                          : Colors.grey.shade400,
                      size: 20,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed:
                        multiplier > 0.5 ? () => onQuantityChanged(false) : null,
                  ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 24),
                    alignment: Alignment.center,
                    child: Text(
                      _multiplierDisplay,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.add_circle_outline,
                      color: Theme.of(context).primaryColor,
                      size: 20,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => onQuantityChanged(true),
                  ),
                ],
              )
            ],
          ),
          subtitle: Text(
            '${(meal.calories * multiplier).round()} calories',
            style: TextStyle(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          children: [
            const Divider(),
            Column(
              children: [
                NutrientProgressRow(
                  label: 'Protein',
                  value: meal.protein * multiplier,
                  unit: 'g',
                  color: AppTheme.protein,
                ),
                const SizedBox(height: 12),
                NutrientProgressRow(
                  label: 'Carbs',
                  value: meal.carbs * multiplier,
                  unit: 'g',
                  color: AppTheme.carbs,
                ),
                const SizedBox(height: 12),
                NutrientProgressRow(
                  label: 'Fat',
                  value: meal.fat * multiplier,
                  unit: 'g',
                  color: AppTheme.fats,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

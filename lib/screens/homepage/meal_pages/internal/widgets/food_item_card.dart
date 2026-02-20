import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:carolina_calories/config/app_theme.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'menu_models.dart';

/// Card widget displaying a food item with nutrition info.
class FoodItemCard extends StatelessWidget {
  final FoodItem item;
  final bool isSelected;
  final bool isMultiSelectMode;
  final VoidCallback onTap;

  const FoodItemCard({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isMultiSelectMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nutrition = item.nutrition;
    final hasNutrition = nutrition != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? BorderSide(color: Theme.of(context).primaryColor, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2D3748),
                      ),
                    ),
                  ),
                  if (isMultiSelectMode)
                    Checkbox(
                      value: isSelected,
                      onChanged: (_) => onTap(),
                      activeColor: Theme.of(context).primaryColor,
                    )
                  else
                    Icon(
                      Icons.chevron_right,
                      color: Colors.grey[400],
                      size: 24,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (hasNutrition)
                Row(
                  children: [
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.local_fire_department,
                        value: '${nutrition.calories ?? 0}',
                        label: 'kcal',
                        color: AppTheme.carolinaBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.fitness_center,
                        value: '${nutrition.protein?.toStringAsFixed(0) ?? 0}g',
                        label: 'protein',
                        color: AppTheme.protein,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.bakery_dining,
                        value:
                            '${nutrition.totalCarbohydrates?.toStringAsFixed(0) ?? 0}g',
                        label: 'carbs',
                        color: AppTheme.carbs,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.water_drop,
                        value:
                            '${nutrition.totalFat?.toStringAsFixed(0) ?? 0}g',
                        label: 'fat',
                        color: AppTheme.fats,
                      ),
                    ),
                  ],
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'No nutrition data available',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 13,
                    ),
                  ),
                ),
              if (item.properties.isNotEmpty) ...[
                const SizedBox(height: 10),
                DietaryIconsRow(properties: item.properties),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Box displaying a single nutrition stat.
class NutritionStatBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const NutritionStatBox({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(38),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color.withAlpha(230),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color.withAlpha(179),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Row of dietary preference icons.
class DietaryIconsRow extends StatelessWidget {
  final List<String> properties;

  const DietaryIconsRow({
    super.key,
    required this.properties,
  });

  String _normalizeProperty(String prop) {
    return prop.toLowerCase().replaceAll(' ', '-');
  }

  String? _findIconForProperty(String prop) {
    final normalized = _normalizeProperty(prop);
    for (final entry in dietaryIconMap.entries) {
      if (_normalizeProperty(entry.key) == normalized) {
        return entry.value;
      }
    }
    return null;
  }

  String _findDisplayNameForProperty(String prop) {
    final normalized = _normalizeProperty(prop);
    for (final key in dietaryIconMap.keys) {
      if (_normalizeProperty(key) == normalized) {
        return key;
      }
    }
    return prop;
  }

  @override
  Widget build(BuildContext context) {
    final validProperties =
        properties.where((prop) => _findIconForProperty(prop) != null).toList();

    if (validProperties.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: validProperties.map((property) {
        final iconFile = _findIconForProperty(property)!;
        final displayName = _findDisplayNameForProperty(property);
        return Tooltip(
          message: displayName,
          child: Container(
            width: 28,
            height: 28,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              'assets/dietary-preferences/$iconFile',
              width: 20,
              height: 20,
            ),
          ),
        );
      }).toList(),
    );
  }
}

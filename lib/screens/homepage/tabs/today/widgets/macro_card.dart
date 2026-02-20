import 'package:flutter/material.dart';
import '../../../../../config/app_theme.dart';
import '../../../../../models/food_entry.dart';
import 'nutrient_breakdown.dart';

class MacroCard extends StatelessWidget {
  final String label;
  final num current;
  final num target;
  final String unit;
  final Color? color;
  final IconData icon;
  final bool warnOnExcess;
  final double? warningThreshold;
  final List<FoodEntry>? entries;
  final double Function(FoodEntry)? getNutrientAmount;

  const MacroCard({
    super.key,
    required this.label,
    required this.current,
    required this.target,
    required this.unit,
    this.color,
    required this.icon,
    this.warnOnExcess = true,
    this.warningThreshold,
    this.entries,
    this.getNutrientAmount,
  });

  @override
  Widget build(BuildContext context) {
    final progress = current / target;
    final isExceededThreshold =
        warningThreshold != null && progress > warningThreshold!;
    final cardColor = (isExceededThreshold && warnOnExcess)
        ? Colors.red
        : (color ?? AppTheme.darkGray);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: (entries != null && getNutrientAmount != null)
          ? () {
              showDialog(
                context: context,
                builder: (context) => NutrientBreakdown(
                  nutrientName: label,
                  entries: entries!,
                  unit: unit,
                  color: cardColor,
                  getNutrientAmount: getNutrientAmount!,
                  target: target,
                ),
              );
            }
          : null,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: cardColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: cardColor, size: 24),
            const SizedBox(height: 12),
            Text(
              label,
              style: TextStyle(
                color: (isExceededThreshold && warnOnExcess)
                    ? Colors.red
                    : AppTheme.darkGray,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 80,
                  height: 80,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    backgroundColor: cardColor.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(cardColor),
                    strokeWidth: 8,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(progress * 100).toInt()}%',
                      style: TextStyle(
                        color: cardColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${current.toStringAsFixed(1)} / $target$unit',
              style: TextStyle(
                color: (isExceededThreshold && warnOnExcess)
                    ? Colors.red
                    : AppTheme.darkGray.withValues(alpha: 0.8),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

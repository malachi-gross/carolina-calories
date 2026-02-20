import 'package:flutter/material.dart';
import '../../../../../config/app_theme.dart';
import '../../../../../models/food_entry.dart';
import 'nutrient_breakdown.dart';

class ProgressSection extends StatelessWidget {
  final String label;
  final double current;
  final double target;
  final String suffix;
  final Color? color;
  final bool warnOnExcess;
  final double? warningThreshold;
  final List<FoodEntry>? entries;
  final double Function(FoodEntry)? getNutrientAmount;

  const ProgressSection({
    super.key,
    required this.label,
    required this.current,
    required this.target,
    this.suffix = '',
    this.color,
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
    final progressColor = isExceededThreshold && warnOnExcess
        ? Colors.red
        : (color ?? AppTheme.carolinaBlue);
    final textColor =
        isExceededThreshold && warnOnExcess ? Colors.red : AppTheme.navyBlue;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: (entries != null && getNutrientAmount != null)
          ? () {
              showDialog(
                context: context,
                builder: (context) => NutrientBreakdown(
                  nutrientName: label,
                  entries: entries!,
                  unit: suffix,
                  color: progressColor,
                  getNutrientAmount: getNutrientAmount!,
                  target: target,
                ),
              );
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: textColor.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Container(
                    height: 8,
                    width: constraints.maxWidth,
                    decoration: BoxDecoration(
                      color: progressColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 8,
                    width: constraints.maxWidth * progress.clamp(0.0, 1.0),
                    decoration: BoxDecoration(
                      color: progressColor,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: progressColor.withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '${current.toStringAsFixed(1)} / $target $suffix (${(progress * 100).toInt()}%)',
                style: TextStyle(
                  color: textColor,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

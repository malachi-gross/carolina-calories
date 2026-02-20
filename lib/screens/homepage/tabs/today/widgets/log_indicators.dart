import 'package:flutter/material.dart';

class NutrientIndicator extends StatelessWidget {
  final String label;
  final double value;
  final double maxValue;
  final Color color;

  const NutrientIndicator({
    super.key,
    required this.label,
    required this.value,
    required this.maxValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (value / maxValue * 100).clamp(0.0, double.infinity);
    final isOverLimit = value > 1.5 * maxValue;
    // Only show red for carbs and fats when over limit
    final shouldShowRed = isOverLimit && label.toLowerCase() != 'protein';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${value.toStringAsFixed(1)}g',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: shouldShowRed ? Colors.red : null,
                  ),
                ),
                Text(
                  '${percentage.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 10,
                    color: shouldShowRed ? Colors.red : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          // Added ClipRRect around the entire Stack
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            children: [
              LinearProgressIndicator(
                value: (value / maxValue).clamp(0.0, 1.0),
                backgroundColor: color.withValues(alpha: 0.2),
                valueColor: AlwaysStoppedAnimation<Color>(
                  shouldShowRed ? Colors.red : color,
                ),
                minHeight: 8,
              ),
              if (isOverLimit && label.toLowerCase() != 'protein')
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 2,
                    color: Colors.red,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class MacroIndicator extends StatelessWidget {
  final String label;
  final double value;
  final double maxValue;
  final Color color;

  const MacroIndicator({
    super.key,
    required this.label,
    required this.value,
    required this.maxValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (value / maxValue * 100).clamp(0.0, double.infinity);
    final isOverLimit = value > 1.5 * maxValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (value / maxValue).clamp(0.0, 1.0),
                backgroundColor: color.withValues(alpha: 0.2),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOverLimit ? Colors.red : color,
                ),
                minHeight: 8,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${value.toStringAsFixed(1)}g',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isOverLimit ? Colors.red : null,
              ),
            ),
            Text(
              '${percentage.toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 10,
                color: isOverLimit ? Colors.red : Colors.grey[600],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class NutrientDetail extends StatelessWidget {
  final String label;
  final double value;
  final double target;
  final double? threshold;
  final String unit;
  final IconData icon;
  final Color color;

  const NutrientDetail({
    super.key,
    required this.label,
    required this.value,
    required this.target,
    this.threshold,
    required this.unit,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (value / target * 100).clamp(0.0, double.infinity);
    final isOverThreshold = threshold != null && value > target * threshold!;

    return Column(
      children: [
        Icon(
          icon,
          color: isOverThreshold ? Colors.red : color,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$value$unit',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isOverThreshold ? Colors.red : null,
          ),
        ),
        Text(
          '${percentage.toStringAsFixed(0)}%',
          style: TextStyle(
            fontSize: 10,
            color: isOverThreshold ? Colors.red : Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

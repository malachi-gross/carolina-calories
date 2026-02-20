import 'package:flutter/material.dart';

import '../../config/app_theme.dart';

/// A circular display for macronutrient values.
/// Shows the value with an optional percentage badge.
class MacroCircle extends StatelessWidget {
  final String label;
  final String value;
  final String? percentage;
  final Color? borderColor;

  const MacroCircle({
    super.key,
    required this.label,
    required this.value,
    this.percentage,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = borderColor ?? AppTheme.carolinaBlue;

    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 3),
              ),
              child: Center(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navyBlue,
                  ),
                ),
              ),
            ),
            if (percentage != null && percentage!.isNotEmpty)
              Positioned(
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    percentage!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

/// Factory for creating MacroCircle from numeric values.
class MacroCircleData {
  final String label;
  final double value;
  final String unit;
  final double? target;

  const MacroCircleData({
    required this.label,
    required this.value,
    this.unit = 'g',
    this.target,
  });

  String get displayValue => '${value.round()} $unit';

  String? get percentage {
    if (target == null || target == 0) return null;
    final pct = (value / target! * 100).round();
    return '$pct%';
  }
}

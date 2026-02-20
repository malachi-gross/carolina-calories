import 'package:flutter/material.dart';

import '../../config/app_theme.dart';

/// A counter widget for adjusting serving multipliers.
/// Shows +/- buttons with the current multiplier value, supporting 0.5 increments.
class MultiplierCounter extends StatelessWidget {
  final double multiplier;
  final ValueChanged<double> onChanged;
  final double minValue;
  final double step;

  const MultiplierCounter({
    super.key,
    required this.multiplier,
    required this.onChanged,
    this.minValue = 0.5,
    this.step = 0.5,
  });

  String get _displayText {
    return (multiplier % 1 == 0)
        ? multiplier.toInt().toString()
        : multiplier.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.remove),
          onPressed: multiplier > minValue
              ? () => onChanged(multiplier - step)
              : null,
        ),
        Container(
          width: 48,
          alignment: Alignment.center,
          child: Text(
            _displayText,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.navyBlue,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => onChanged(multiplier + step),
        ),
      ],
    );
  }
}

/// A compact inline multiplier counter for use in list items.
/// Shows smaller buttons and value display.
class CompactMultiplierCounter extends StatelessWidget {
  final double multiplier;
  final ValueChanged<double> onChanged;
  final double minValue;
  final double step;
  final Color? activeColor;

  const CompactMultiplierCounter({
    super.key,
    required this.multiplier,
    required this.onChanged,
    this.minValue = 0.5,
    this.step = 0.5,
    this.activeColor,
  });

  String get _displayText {
    return (multiplier % 1 == 0)
        ? multiplier.toInt().toString()
        : multiplier.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final color = activeColor ?? Theme.of(context).primaryColor;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(
            Icons.remove_circle_outline,
            color: multiplier > minValue ? color : Colors.grey.shade400,
            size: 20,
          ),
          constraints: const BoxConstraints(
            minWidth: 32,
            minHeight: 32,
          ),
          padding: EdgeInsets.zero,
          onPressed: multiplier > minValue
              ? () => onChanged(multiplier - step)
              : null,
        ),
        Container(
          constraints: const BoxConstraints(minWidth: 24),
          alignment: Alignment.center,
          child: Text(
            _displayText,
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
            color: color,
            size: 20,
          ),
          constraints: const BoxConstraints(
            minWidth: 32,
            minHeight: 32,
          ),
          padding: EdgeInsets.zero,
          onPressed: () => onChanged(multiplier + step),
        ),
      ],
    );
  }
}

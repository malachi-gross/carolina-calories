import 'package:flutter/material.dart';

import '../tokens.dart';
import '../type.dart';
import 'diamond.dart';
import 'format.dart';

/// Inline macro summary: ◆ 610 kcal  ◆ 48g P  ◆ 62g C  ◆ 18g F.
/// Unknown values read "—", never 0.
class MacroChips extends StatelessWidget {
  const MacroChips({
    super.key,
    this.calories,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.hideCalories = false,
    this.compact = false,
  });

  final double? calories, proteinG, carbsG, fatG;
  final bool hideCalories;

  /// Only kcal and protein.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    Widget chip(Color color, String value, String unit) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Diamond(color: color, size: 8),
        const SizedBox(width: 5),
        Text(value, style: CcType.number.copyWith(fontSize: 14, color: c.ink)),
        const SizedBox(width: 3),
        Text(unit, style: CcType.caption.copyWith(color: c.inkMuted)),
      ],
    );
    return Wrap(
      spacing: Space.md,
      runSpacing: Space.xs,
      children: [
        if (!hideCalories) chip(c.kcal, formatKcal(calories), 'kcal'),
        chip(c.protein, formatGrams(proteinG), 'protein'),
        if (!compact) ...[
          chip(c.carbs, formatGrams(carbsG), 'carbs'),
          chip(c.fat, formatGrams(fatG), 'fat'),
        ],
      ],
    );
  }
}

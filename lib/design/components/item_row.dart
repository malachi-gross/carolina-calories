import 'package:flutter/material.dart';

import '../../domain/food/dietary.dart';
import '../tokens.dart';
import '../type.dart';
import 'diamond.dart';
import 'format.dart';

/// A food on a menu: name, diet tags or allergen warning, kcal and protein.
/// Items that hit the person's allergens are muted with a brick warning,
/// not hidden: the person decides.
class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.name,
    this.calories,
    this.proteinG,
    this.tags = const [],
    this.allergenHits = const [],
    this.hideCalories = false,
    this.favorite = false,
    this.onTap,
    this.onLongPress,
    this.selected = false,
  });

  final String name;
  final double? calories;
  final double? proteinG;
  final List<String> tags;
  final List<Allergen> allergenHits;
  final bool hideCalories;
  final bool favorite;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final warned = allergenHits.isNotEmpty;
    final vegan = tags.contains(Diet.vegan.key);
    final diets = [
      for (final t in tags)
        if (Diet.fromKey(t) case final d?)
          // Vegan already says vegetarian.
          if (!(vegan && d == Diet.vegetarian)) d.label,
    ];
    final nameColor = warned ? c.inkMuted : c.ink;

    Widget meta;
    if (warned) {
      meta = Row(
        children: [
          Diamond(color: c.warning, size: 9),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              'Contains ${allergenHits.map((a) => a.label.toLowerCase()).join(', ')}',
              style: CcType.caption.copyWith(
                color: c.warning,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else {
      meta = Text(
        diets.isEmpty ? ' ' : diets.join(' · '),
        style: CcType.caption.copyWith(color: c.inkMuted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final trailing = <Widget>[
      if (!hideCalories)
        Text(
          formatKcal(calories),
          style: CcType.number.copyWith(fontSize: 16, color: nameColor),
        ),
      Text(
        proteinG == null ? '— P' : '${formatGrams(proteinG)} P',
        style: CcType.caption.copyWith(
          color: warned ? c.inkMuted : c.protein,
          fontWeight: FontWeight.w700,
        ),
      ),
    ];

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: [
        name,
        if (!hideCalories) '${formatKcal(calories)} calories',
        '${proteinG == null ? 'unknown' : formatGrams(proteinG)} protein',
        if (warned)
          'contains ${allergenHits.map((a) => a.label).join(', ')}'
        else if (diets.isNotEmpty)
          diets.join(', '),
        if (favorite) 'favorite',
      ].join(', '),
      excludeSemantics: true,
      child: Material(
        color: selected
            ? c.accent.withValues(alpha: 0.14)
            : warned
            ? c.warning.withValues(alpha: 0.06)
            : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: Space.md,
              ),
              child: Row(
                children: [
                  if (selected) ...[
                    Diamond(color: c.accent, size: 14),
                    const SizedBox(width: Space.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                style: CcType.subtitle.copyWith(
                                  fontSize: 16,
                                  color: nameColor,
                                ),
                              ),
                            ),
                            if (favorite) ...[
                              const SizedBox(width: 6),
                              Diamond(color: c.accent, size: 9),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        meta,
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: trailing,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

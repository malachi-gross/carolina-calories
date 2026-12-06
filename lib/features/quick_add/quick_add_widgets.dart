import 'package:flutter/material.dart';

import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/meals.dart';

/// "to Lunch ▾": which meal quick add logs into.
class MealChip extends StatelessWidget {
  const MealChip({super.key, required this.slot, required this.onChanged});

  final MealSlot slot;
  final ValueChanged<MealSlot> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return PopupMenuButton<MealSlot>(
      tooltip: 'Meal to log into',
      initialValue: slot,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final s in MealSlot.values)
          PopupMenuItem(value: s, child: Text(s.label)),
      ],
      child: Semantics(
        button: true,
        label: 'Adding to ${slot.label}. Change meal',
        excludeSemantics: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: ShapeDecoration(
            color: c.raised,
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'to ${slot.label}',
                style: CcType.caption.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.expand_more, size: 18, color: c.ink),
            ],
          ),
        ),
      ),
    );
  }
}

/// The pinned footer of quick-add screens: the main action, and "Plan…",
/// which asks which meal to plan for.
class LogBar extends StatelessWidget {
  const LogBar({
    super.key,
    required this.label,
    required this.onLog,
    this.onPlan,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onLog;
  final ValueChanged<MealSlot>? onPlan;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Material(
      color: c.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: Space.md),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.gutter,
              Space.md,
              Space.gutter,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    key: const Key('log-bar-log'),
                    onPressed: busy ? null : onLog,
                    child: Text(label, textAlign: TextAlign.center),
                  ),
                ),
                if (onPlan != null) ...[
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: PopupMenuButton<MealSlot>(
                      key: const Key('log-bar-plan'),
                      enabled: !busy && onLog != null,
                      tooltip: 'Plan for a meal',
                      onSelected: onPlan,
                      itemBuilder: (_) => [
                        for (final s in MealSlot.values)
                          PopupMenuItem(
                            value: s,
                            child: Text('Plan for ${s.label}'),
                          ),
                      ],
                      child: IgnorePointer(
                        child: OutlinedButton(
                          onPressed: busy || onLog == null ? null : () {},
                          child: const Text('Plan…'),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A food to log again: name, where it's from, kcal, and a 44pt "+" that
/// logs it in one tap.
class QuickRow extends StatelessWidget {
  const QuickRow({
    super.key,
    required this.name,
    required this.meta,
    required this.calories,
    required this.proteinG,
    required this.hideCalories,
    required this.addLabel,
    this.onTap,
    this.onAdd,
    this.metaColor,
  });

  final String name;
  final String meta;
  final double? calories;
  final double? proteinG;
  final bool hideCalories;
  final String addLabel;
  final VoidCallback? onTap;
  final VoidCallback? onAdd;
  final Color? metaColor;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, Space.sm, Space.xs, Space.sm),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: onTap != null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: CcType.subtitle.copyWith(
                          fontSize: 16,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        style: CcType.caption.copyWith(
                          color: metaColor ?? c.inkMuted,
                          fontWeight: metaColor == null
                              ? null
                              : FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Space.sm),
              Text(
                hideCalories
                    ? (proteinG == null ? '— P' : '${formatGrams(proteinG)} P')
                    : formatKcal(calories),
                style: CcType.number.copyWith(
                  fontSize: 16,
                  color: hideCalories ? c.protein : c.ink,
                ),
              ),
              if (onAdd != null)
                IconButton(
                  tooltip: addLabel,
                  onPressed: onAdd,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c.raised,
                      borderRadius: Corners.smAll,
                    ),
                    child: Icon(Icons.add, color: c.ink, size: 20),
                  ),
                )
              else
                const SizedBox(width: Space.md),
            ],
          ),
        ),
      ),
    );
  }
}

/// A field with no frame of its own, for inputs that sit inside a card. The
/// theme's enabled and focused borders are cleared too, not just [border].
InputDecoration bareInput({
  String? hint,
  String? suffix,
  bool counter = true,
  String? semanticCounterText,
  EdgeInsets contentPadding = const EdgeInsets.symmetric(vertical: 10),
}) => InputDecoration(
  hintText: hint,
  suffixText: suffix,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  filled: false,
  isDense: true,
  counterText: counter ? null : '',
  semanticCounterText: semanticCounterText,
  contentPadding: contentPadding,
);

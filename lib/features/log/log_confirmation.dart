import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/tokens.dart';
import 'day_data.dart';

/// The "Logged …" confirmation: a mini Diamond meter fills from where the
/// day stood to where it stands now, so a log *shows* as well as says.
/// Without goals (or with goals hidden) it's just the words.
class LogConfirmation extends ConsumerStatefulWidget {
  const LogConfirmation({
    super.key,
    required this.text,
    required this.newIds,
    required this.planned,
  });

  final String text;

  /// The entries just written; the meter starts without them.
  final List<String> newIds;

  /// Planned food isn't eaten yet, so there's nothing to fill.
  final bool planned;

  @override
  ConsumerState<LogConfirmation> createState() => _LogConfirmationState();
}

class _LogConfirmationState extends ConsumerState<LogConfirmation> {
  bool _after = false;
  bool _scheduled = false;

  /// One frame at "before" once the day's entries are known, then fill: the
  /// meter tweens between them.
  void _fillSoon() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _after = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(prefsProvider);
    final targets = prefs.hideGoals ? null : ref.watch(targetsProvider);
    final entries = ref.watch(todayEntriesProvider).valueOrNull;
    final text = Text(widget.text);
    if (widget.planned || targets == null || entries == null) return text;
    _fillSoon();

    final ids = widget.newIds.toSet();
    final shown = _after
        ? entries
        : [
            for (final e in entries)
              if (!ids.contains(e.id)) e,
          ];
    final t = eatenTotals(shown);
    double? known(String k) => t.partial.contains(k) ? null : t.nutrients[k];
    return Row(
      children: [
        DiamondMeter.macros(
          context,
          key: const Key('log-meter'),
          kcal: t.calories,
          protein: known('protein_g') ?? 0,
          carbs: known('carbs_g') ?? 0,
          fat: known('fat_g') ?? 0,
          kcalTarget: targets.calories,
          proteinTarget: targets.proteinG,
          carbsTarget: targets.carbsG,
          fatTarget: targets.fatG,
          hideCalories: prefs.hideCalories,
          showLabels: false,
          size: 32,
        ),
        const SizedBox(width: Space.md),
        Expanded(child: text),
      ],
    );
  }
}

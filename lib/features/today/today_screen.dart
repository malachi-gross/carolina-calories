import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/router.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/meals.dart';
import '../../domain/nutrition/totals.dart';
import '../../domain/time/day_key.dart';
import '../log/day_data.dart';
import 'entry_actions.dart';
import 'entry_sheet.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  /// Null follows the campus day (it rolls over at midnight).
  DayKey? _picked;

  /// Rows swiped away, hidden until the delete lands (or Undo).
  final _hidden = <String>{};

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider).valueOrNull ?? DayKey.today();
    final day = _picked ?? today;
    final prefs = ref.watch(prefsProvider);
    final targets = prefs.hideGoals ? null : ref.watch(targetsProvider);
    final async = ref.watch(entriesForDayProvider(day));
    final entries = [
      for (final e in async.valueOrNull ?? const <Entry>[])
        if (!_hidden.contains(e.id)) e,
    ];
    final totals = eatenTotals(entries);
    final planned = entries
        .where((e) => e.planned)
        .fold<double>(0, (a, e) => a + e.totalCalories);
    final groups = byMeal(entries);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            Space.md,
            Space.gutter,
            Space.xxxl * 2,
          ),
          children: [
            _DaySwitcher(
              day: day,
              today: today,
              onChanged: (d) => setState(() => _picked = d == today ? null : d),
            ),
            const SizedBox(height: Space.lg),
            Center(
              child: DiamondMeter.macros(
                context,
                key: const Key('today-meter'),
                kcal: entries.isEmpty ? 0 : totals.calories,
                protein: _known(totals, 'protein_g', entries.isEmpty),
                carbs: _known(totals, 'carbs_g', entries.isEmpty),
                fat: _known(totals, 'fat_g', entries.isEmpty),
                kcalTarget: targets?.calories,
                proteinTarget: targets?.proteinG,
                carbsTarget: targets?.carbsG,
                fatTarget: targets?.fatG,
                hideCalories: prefs.hideCalories,
                size: 260,
              ),
            ),
            const SizedBox(height: Space.md),
            _Summary(
              eaten: totals.calories,
              target: targets?.calories,
              planned: planned,
              hideCalories: prefs.hideCalories,
              partial: totals.partial.any(
                (k) => const {'protein_g', 'carbs_g', 'fat_g'}.contains(k),
              ),
            ),
            if (async.hasError && entries.isEmpty)
              LoadError(
                what: 'your log',
                error: async.error,
                onRetry: () => ref.invalidate(entriesForDayProvider(day)),
              )
            else if (async.isLoading && entries.isEmpty)
              const Padding(
                padding: EdgeInsets.all(Space.xxl),
                child: Center(child: DiamondLoader()),
              )
            else if (entries.isEmpty)
              EmptyState(
                title: day == today ? 'Nothing logged yet' : 'Nothing logged',
                body: day == today
                    ? 'Swipe a dish on any hall menu to log it, or plan '
                          'a meal and check it off here.'
                    : 'No food was logged this day.',
                action: day == today
                    ? FilledButton(
                        onPressed: () => context.go(Routes.dining),
                        child: const Text('Browse menus'),
                      )
                    : null,
              )
            else
              for (final MapEntry(key: slot, value: list) in groups.entries)
                ..._mealSection(context, slot, list, prefs.hideCalories),
          ],
        ),
      ),
    );
  }

  List<Widget> _mealSection(
    BuildContext context,
    MealSlot slot,
    List<Entry> list,
    bool hideCalories,
  ) {
    final eaten = list.where((e) => !e.planned);
    final kcal = eaten.fold<double>(0, (a, e) => a + e.totalCalories);
    return [
      SectionLabel(
        slot == MealSlot.snack ? 'Snacks' : slot.label,
        trailing: hideCalories || eaten.isEmpty ? null : formatKcal(kcal),
      ),
      for (final (ghost, rows) in [
        (false, list.where((e) => !e.planned).toList()),
        (true, list.where((e) => e.planned).toList()),
      ])
        if (rows.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: ghost && eaten.isNotEmpty ? 8 : 0),
            child: CcCard(
              dashed: ghost,
              children: [for (final e in rows) _row(context, e, hideCalories)],
            ),
          ),
    ];
  }

  Widget _row(BuildContext context, Entry e, bool hideCalories) => _EntryRow(
    key: ValueKey(e.id),
    entry: e,
    hideCalories: hideCalories,
    onTap: () => showEntrySheet(context, e),
    onMarkEaten: () => markEaten(context, ref, e),
    onDismissed: () {
      setState(() => _hidden.add(e.id));
      deleteWithUndo(
        context,
        ref,
        e,
        onUndo: () {
          if (mounted) setState(() => _hidden.remove(e.id));
        },
      );
    },
  );

  /// Zero for an empty day; null ("—") when some entry didn't report it and
  /// nothing did.
  static double? _known(Totals t, String key, bool empty) => empty ? 0 : t[key];
}

class _DaySwitcher extends StatelessWidget {
  const _DaySwitcher({
    required this.day,
    required this.today,
    required this.onChanged,
  });

  final DayKey day, today;
  final ValueChanged<DayKey> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final diff = day.daysUntil(today);
    final title = switch (diff) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => DateFormat('EEEE').format(day.start),
    };
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('EEEE · MMM d').format(day.start).toUpperCase(),
                style: CcType.label.copyWith(color: c.inkMuted),
              ),
              const SizedBox(height: 2),
              CapScale(
                max: CapScale.headline,
                child: Text(
                  title,
                  key: const Key('today-title'),
                  style: CcType.headline.copyWith(color: c.ink),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Previous day',
          icon: Icon(Icons.chevron_left, color: c.ink),
          onPressed: () => onChanged(day.addDays(-1)),
        ),
        IconButton(
          tooltip: 'Next day',
          icon: Icon(Icons.chevron_right, color: diff > 0 ? c.ink : c.inkFaint),
          onPressed: diff > 0 ? () => onChanged(day.addDays(1)) : null,
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.eaten,
    required this.target,
    required this.planned,
    required this.hideCalories,
    required this.partial,
  });

  final double eaten, planned;
  final double? target;
  final bool hideCalories, partial;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final parts = <String>[
      if (!hideCalories) ...[
        if (target != null) ...[
          '${formatKcal(eaten)} of ${formatKcal(target)} kcal',
          // Neutral either way: over is a number, not a verdict.
          eaten <= target!
              ? '${formatKcal(target! - eaten)} left'
              : '${formatKcal(eaten - target!)} over',
        ] else
          '${formatKcal(eaten)} kcal',
        if (planned > 0) '${formatKcal(planned)} planned',
      ],
    ];
    return Column(
      children: [
        if (parts.isNotEmpty)
          Text(
            parts.join(' · '),
            key: const Key('today-summary'),
            textAlign: TextAlign.center,
            style: CcType.callout.copyWith(color: c.inkMuted),
          ),
        if (partial)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Text(
              'Some foods didn’t list every nutrient, so totals are at least '
              'these.',
              textAlign: TextAlign.center,
              style: CcType.caption.copyWith(color: c.inkFaint),
            ),
          ),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    super.key,
    required this.entry,
    required this.hideCalories,
    required this.onTap,
    required this.onMarkEaten,
    required this.onDismissed,
  });

  final Entry entry;
  final bool hideCalories;
  final VoidCallback onTap, onMarkEaten, onDismissed;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final e = entry;
    final time = e.loggedAt == null
        ? null
        : formatClock(CampusTime.local(e.loggedAt!));
    final protein = e.nutrients['protein_g'];
    final amount = hideCalories
        ? (protein == null ? '—' : '${formatGrams(protein * e.servings)} P')
        : formatKcal(e.totalCalories);
    final subtitle = [
      if (e.planned) 'Planned' else ?time,
      if (e.servings != 1) formatServings(e.servings),
      if (e.planned) '$amount${hideCalories ? '' : ' kcal'}',
    ].join(' · ');

    return SwipeAction(
      dismissKey: ValueKey('dismiss-${e.id}'),
      direction: DismissDirection.endToStart,
      threshold: 0.4,
      label: 'Delete',
      color: c.warning,
      onColor: Colors.white,
      onDismissed: onDismissed,
      child: Semantics(
        customSemanticsActions: {
          if (e.planned)
            const CustomSemanticsAction(label: 'Mark eaten'): onMarkEaten,
          const CustomSemanticsAction(label: 'Delete'): onDismissed,
        },
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.lg,
              vertical: Space.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.name,
                        style: CcType.subtitle.copyWith(
                          color: e.planned ? c.inkMuted : c.ink,
                        ),
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: CcType.caption.copyWith(color: c.inkMuted),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.md),
                if (e.planned)
                  OutlinedButton.icon(
                    key: Key('mark-eaten-${e.id}'),
                    onPressed: onMarkEaten,
                    icon: Diamond(color: c.accent, size: 10, outline: true),
                    label: const Text('Mark eaten'),
                  )
                else
                  Text(amount, style: CcType.number.copyWith(color: c.ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

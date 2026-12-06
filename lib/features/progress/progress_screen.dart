import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/nutrition/adaptive.dart';
import '../../domain/nutrition/trend.dart';
import '../../domain/nutrition/units.dart';
import '../../domain/time/day_key.dart';
import '../log/day_data.dart';
import 'checkin.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  /// "Not now" on the check-in, for this visit.
  bool _checkInDismissed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final prefs = ref.watch(prefsProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    final async = ref.watch(historyProvider);
    final history = async.valueOrNull;
    final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();

    final children = <Widget>[];
    if (history == null && async.hasError) {
      children.add(
        LoadError(
          what: 'your progress',
          error: async.error,
          onRetry: () => ref.invalidate(historyProvider),
        ),
      );
    } else if (history == null) {
      children.add(
        const Padding(
          padding: EdgeInsets.all(Space.xxxl),
          child: Center(child: DiamondLoader()),
        ),
      );
    } else {
      if (!prefs.hideWeight) {
        children.addAll([
          const SectionLabel('Weight'),
          _WeightCard(history: history, metric: prefs.metric),
        ]);
      }
      if (!prefs.hideCalories && !prefs.hideGoals && profile?.goals != null) {
        final state = checkInFor(profile, history, now: now);
        if (state is CheckInDue && !_checkInDismissed) {
          children.addAll([
            const SectionLabel('Check-in'),
            _CheckInCard(
              due: state,
              metric: prefs.metric,
              hideWeight: prefs.hideWeight,
              onAccept: () => _accept(state),
              onDismiss: () => setState(() => _checkInDismissed = true),
            ),
          ]);
        } else if (state is CheckInWaiting) {
          children.addAll([
            const SectionLabel('Check-in'),
            _WaitingCard(state: state, hideWeight: prefs.hideWeight),
          ]);
        }
      }
      children.addAll([
        const SectionLabel('Last 7 days'),
        _AveragesCard(history: history, hideCalories: prefs.hideCalories),
      ]);
    }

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
            CapScale(
              max: CapScale.headline,
              child: Text(
                'Progress',
                style: CcType.headline.copyWith(color: c.ink),
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  void _accept(CheckInDue due) {
    final profile = ref.read(profileProvider).valueOrNull;
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.lightImpact();
    unawaited(
      ref
          .read(profileRepositoryProvider)
          .patch(acceptCheckIn(due, profile?.goals))
          .catchError((Object e) {
            messenger.showSnackBar(
              SnackBar(content: Text(failedText('update targets', e))),
            );
          }),
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Targets updated: ${formatKcal(due.goals.calories.toDouble())} kcal',
        ),
      ),
    );
  }
}

String formatWeight(double kg, {required bool metric, int decimals = 1}) {
  final v = metric ? kg : kgToLb(kg);
  return '${v.toStringAsFixed(decimals)} ${metric ? 'kg' : 'lb'}';
}

// ---- Weight -----------------------------------------------------------------

class _WeightCard extends ConsumerWidget {
  const _WeightCard({required this.history, required this.metric});
  final History history;
  final bool metric;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cc;
    final trend = weightTrend(history.weighIns);
    final todayKg = history.weighIns[history.end];
    final last = trend.lastOrNull;

    // Weekly pace from the trend over the last ~2 weeks.
    String? pace;
    if (trend.length >= 2) {
      final recent = trend
          .where((p) => p.day.daysUntil(trend.last.day) <= 14)
          .toList();
      final span = recent.first.day.daysUntil(recent.last.day);
      if (span >= 5) {
        final perWeek = (recent.last.trendKg - recent.first.trendKg) / span * 7;
        final v = metric ? perWeek : kgToLb(perWeek);
        final sign = v > 0.05 ? '+' : (v < -0.05 ? '−' : '±');
        pace =
            '$sign${v.abs().toStringAsFixed(1)} ${metric ? 'kg' : 'lb'} a week';
      }
    }

    return CcCard(
      padding: const EdgeInsets.all(Space.lg),
      dividers: false,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TREND',
                    style: CcType.label.copyWith(color: c.inkMuted),
                  ),
                  CapScale(
                    max: CapScale.headline,
                    child: Text(
                      last == null
                          ? '—'
                          : formatWeight(last.trendKg, metric: metric),
                      key: const Key('weight-trend'),
                      style: CcType.headline.copyWith(color: c.ink),
                    ),
                  ),
                  if (pace != null)
                    Text(
                      pace,
                      style: CcType.callout.copyWith(color: c.inkMuted),
                    ),
                ],
              ),
            ),
            FilledButton(
              key: const Key('log-weight'),
              onPressed: () => showWeighInSheet(
                context,
                day: history.end,
                metric: metric,
                initialKg: todayKg ?? history.latestWeight?.kg,
                editing: todayKg != null,
              ),
              child: Text(todayKg == null ? 'Log weight' : 'Edit today'),
            ),
          ],
        ),
        if (todayKg != null)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Text(
              'Today: ${formatWeight(todayKg, metric: metric)}',
              style: CcType.caption.copyWith(color: c.inkMuted),
            ),
          ),
        const SizedBox(height: Space.lg),
        if (trend.length < 2)
          Text(
            'Weigh in a few times a week to see your trend. Daily readings '
            'bounce around; the trend line smooths that out.',
            style: CcType.callout.copyWith(color: c.inkMuted),
          )
        else
          SizedBox(
            height: 180,
            child: WeightChart(points: trend, metric: metric),
          ),
      ],
    );
  }
}

/// Scale readings as faint dots, the smoothed trend as the line, by date.
class WeightChart extends StatelessWidget {
  const WeightChart({super.key, required this.points, required this.metric});
  final List<TrendPoint> points;
  final bool metric;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final first = points.first.day;
    double x(DayKey d) => first.daysUntil(d).toDouble();
    double y(double kg) => metric ? kg : kgToLb(kg);
    final ys = [
      for (final p in points) ...[y(p.weightKg), y(p.trendKg)],
    ];
    final lo = ys.reduce(math.min), hi = ys.reduce(math.max);
    final pad = math.max(1.0, (hi - lo) * 0.15);
    final maxX = math.max(1.0, x(points.last.day));

    return Semantics(
      label:
          'Weight trend from ${formatWeight(points.first.trendKg, metric: metric)} '
          'to ${formatWeight(points.last.trendKg, metric: metric)}',
      excludeSemantics: true,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX,
          minY: (lo - pad).floorToDouble(),
          maxY: (hi + pad).ceilToDouble(),
          lineTouchData: const LineTouchData(enabled: false),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: c.line, strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (v, meta) => v == meta.min || v == meta.max
                    ? const SizedBox.shrink()
                    : Text(
                        v.toStringAsFixed(0),
                        style: CcType.caption.copyWith(color: c.inkFaint),
                      ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: maxX,
                // Edge labels stay inside the card instead of centring on
                // the first and last tick.
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  space: 6,
                  fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                  child: Text(
                    DateFormat('MMM d').format(first.addDays(v.round()).start),
                    style: CcType.caption.copyWith(color: c.inkFaint),
                  ),
                ),
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [for (final p in points) FlSpot(x(p.day), y(p.weightKg))],
              barWidth: 0,
              color: Colors.transparent,
              dotData: FlDotData(
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 3,
                  color: c.inkFaint.withValues(alpha: 0.6),
                  strokeWidth: 0,
                ),
              ),
            ),
            LineChartBarData(
              spots: [for (final p in points) FlSpot(x(p.day), y(p.trendKg))],
              isCurved: true,
              preventCurveOverShooting: true,
              barWidth: 3,
              color: c.accent,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: c.accent.withValues(alpha: 0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showWeighInSheet(
  BuildContext context, {
  required DayKey day,
  required bool metric,
  double? initialKg,
  bool editing = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _WeighInSheet(
      day: day,
      metric: metric,
      initialKg: initialKg,
      editing: editing,
    ),
  );
}

class _WeighInSheet extends ConsumerStatefulWidget {
  const _WeighInSheet({
    required this.day,
    required this.metric,
    required this.initialKg,
    required this.editing,
  });
  final DayKey day;
  final bool metric, editing;
  final double? initialKg;

  @override
  ConsumerState<_WeighInSheet> createState() => _WeighInSheetState();
}

class _WeighInSheetState extends ConsumerState<_WeighInSheet> {
  // Prefilled value starts selected, so typing replaces it.
  late final _ctrl = () {
    final text = widget.initialKg == null
        ? ''
        : (widget.metric ? widget.initialKg! : kgToLb(widget.initialKg!))
              .toStringAsFixed(1);
    return TextEditingController.fromValue(
      TextEditingValue(
        text: text,
        selection: TextSelection(baseOffset: 0, extentOffset: text.length),
      ),
    );
  }();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final v = double.tryParse(_ctrl.text.trim());
    final kg = v == null ? null : (widget.metric ? v : lbToKg(v));
    if (kg == null || kg < 30 || kg > 300) {
      setState(() => _error = 'Enter your weight.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    HapticFeedback.lightImpact();
    unawaited(
      ref.read(weightsRepositoryProvider).put(widget.day, kg).catchError((
        Object e,
      ) {
        messenger.showSnackBar(
          SnackBar(content: Text(failedText('save your weight', e))),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Space.gutter,
        0,
        Space.gutter,
        Space.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.editing ? 'Today’s weight' : 'Log today’s weight',
            style: CcType.title.copyWith(color: c.ink),
          ),
          const SizedBox(height: Space.xs),
          Text(
            'One reading a day. Same time each morning gives the steadiest '
            'trend.',
            style: CcType.callout.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: Space.lg),
          TextField(
            key: const Key('weight-input'),
            controller: _ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            style: CcType.number.copyWith(fontSize: 24, color: c.ink),
            decoration: InputDecoration(
              errorText: _error,
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: Space.md),
                child: Text(
                  widget.metric ? 'kg' : 'lb',
                  style: CcType.body.copyWith(color: c.inkMuted),
                ),
              ),
              suffixIconConstraints: const BoxConstraints(),
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: Space.lg),
          FilledButton(
            key: const Key('save-weight'),
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// ---- Check-in ---------------------------------------------------------------

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({
    required this.due,
    required this.metric,
    required this.hideWeight,
    required this.onAccept,
    required this.onDismiss,
  });
  final CheckInDue due;
  final bool metric, hideWeight;
  final VoidCallback onAccept, onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final e = due.estimate;
    return CcCard(
      key: const Key('checkin-card'),
      padding: const EdgeInsets.all(Space.lg),
      dividers: false,
      children: [
        Text(
          'Your maintenance looks like '
          '${formatKcal(e.estimate.toDouble())}.',
          style: CcType.title.copyWith(color: c.ink),
        ),
        const SizedBox(height: Space.sm),
        Text(
          'Over ${e.loggedDays} logged days you averaged '
          '${formatKcal(e.averageIntake)} kcal'
          '${hideWeight ? '' : ', and your weight ${_trend(e.trendKgPerWeek)}'}'
          '. Your targets assume ${formatKcal(due.current.toDouble())}.',
          style: CcType.callout.copyWith(color: c.inkMuted),
        ),
        const SizedBox(height: Space.md),
        Text(
          'New daily target: ${formatKcal(due.goals.calories.toDouble())} kcal'
          ' · ${due.goals.proteinG}g protein',
          style: CcType.subtitle.copyWith(color: c.ink),
        ),
        if (due.goals.floorApplied)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Text(
              'That’s the lowest target we suggest without a clinician, '
              'so the pace will be slower than you set.',
              style: CcType.caption.copyWith(color: c.inkMuted),
            ),
          ),
        const SizedBox(height: Space.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('checkin-dismiss'),
                onPressed: onDismiss,
                child: const Text('Not now'),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: FilledButton(
                key: const Key('checkin-accept'),
                onPressed: onAccept,
                child: const Text('Update targets'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _trend(double kgPerWeek) {
    final v = metric ? kgPerWeek : kgToLb(kgPerWeek);
    if (v.abs() < 0.05) return 'held steady';
    return '${v < 0 ? 'went down' : 'went up'} '
        '${v.abs().toStringAsFixed(1)} ${metric ? 'kg' : 'lb'} a week';
  }
}

class _WaitingCard extends StatelessWidget {
  const _WaitingCard({required this.state, required this.hideWeight});
  final CheckInWaiting state;
  final bool hideWeight;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return CcCard(
      key: const Key('checkin-waiting'),
      padding: const EdgeInsets.all(Space.lg),
      dividers: false,
      children: [
        Text(
          'Targets that learn from you',
          style: CcType.subtitle.copyWith(color: c.ink),
        ),
        const SizedBox(height: Space.xs),
        Text(
          'After $minLoggedDays logged days and $minWeighIns weigh-ins within '
          '$adaptiveWindowDays days, Carolina Calories estimates your real '
          'maintenance and offers to update your targets.',
          style: CcType.callout.copyWith(color: c.inkMuted),
        ),
        const SizedBox(height: Space.md),
        Text(
          'So far: ${math.min(state.loggedDays, minLoggedDays)} of '
          '$minLoggedDays days · ${math.min(state.weighIns, minWeighIns)} of '
          '$minWeighIns weigh-ins',
          key: const Key('checkin-progress'),
          style: CcType.number.copyWith(color: c.ink),
        ),
        if (hideWeight)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Text(
              'Weight is hidden, but weigh-ins still count.',
              style: CcType.caption.copyWith(color: c.inkFaint),
            ),
          ),
      ],
    );
  }
}

// ---- Averages ---------------------------------------------------------------

class _AveragesCard extends StatelessWidget {
  const _AveragesCard({required this.history, required this.hideCalories});
  final History history;
  final bool hideCalories;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    // Completed days only: today is still in progress and would drag the
    // averages down every morning.
    final start = history.end.addDays(-7);
    final week = [
      for (final e in history.nutrientsByDay.entries)
        if (!e.key.isBefore(start) && e.key.isBefore(history.end)) e.value,
    ];
    final month = history.intakeByDay.keys
        .where((d) => !d.isBefore(history.end.addDays(-29)))
        .length;

    if (week.isEmpty) {
      return CcCard(
        padding: const EdgeInsets.all(Space.lg),
        dividers: false,
        children: [
          Text(
            history.intakeByDay.containsKey(history.end)
                ? 'Averages start tomorrow, once today is done. They count '
                      'only the days you log, so a missed day never drags '
                      'them down.'
                : 'Nothing logged this week yet. Averages count only the '
                      'days you log, so a missed day never drags them down.',
            style: CcType.callout.copyWith(color: c.inkMuted),
          ),
        ],
      );
    }

    final kcal = averageOfLoggedDays(week.map((t) => t.calories));
    double? avg(String k) => averageOfLoggedDays(week.map((t) => t[k]));

    return CcCard(
      key: const Key('averages-card'),
      padding: const EdgeInsets.all(Space.lg),
      dividers: false,
      children: [
        MacroChips(
          calories: kcal,
          proteinG: avg('protein_g'),
          carbsG: avg('carbs_g'),
          fatG: avg('fat_g'),
          hideCalories: hideCalories,
        ),
        const SizedBox(height: Space.sm),
        Text(
          'Average over ${week.length} logged '
          '${week.length == 1 ? 'day' : 'days'} in the past week, not '
          'counting today. Days with nothing logged aren’t counted.',
          key: const Key('averages-note'),
          style: CcType.caption.copyWith(color: c.inkMuted),
        ),
        const SizedBox(height: Space.md),
        Text(
          'Days logged: $month of the last 30',
          key: const Key('days-logged'),
          style: CcType.subtitle.copyWith(color: c.ink),
        ),
      ],
    );
  }
}

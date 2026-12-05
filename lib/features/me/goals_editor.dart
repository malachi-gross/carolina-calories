import 'dart:async';

import 'package:flutter/material.dart' hide Intent;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/nutrition/energy.dart';
import '../../domain/nutrition/goals.dart';
import '../../domain/nutrition/units.dart';
import '../../domain/time/day_key.dart';
import '../log/day_data.dart';
import '../onboarding/onboarding_flow.dart';

/// Body stats and goal, with the same rules as onboarding: floor and pace
/// notes, maintenance only under 18, no tracking under 13. Saving writes
/// today's weigh-in only if the weight changed; history is never rewritten.
class GoalsEditor extends ConsumerStatefulWidget {
  const GoalsEditor({super.key});

  @override
  ConsumerState<GoalsEditor> createState() => _GoalsEditorState();
}

class _GoalsEditorState extends ConsumerState<GoalsEditor> {
  bool _loaded = false;
  late bool _metric;
  Sex? _sex;
  ActivityLevel _activity = ActivityLevel.light;
  GoalMode _mode = GoalMode.maintain;
  double? _rate;
  double? _startKg;
  String? _error;

  final _birthYear = TextEditingController();
  final _feet = TextEditingController();
  final _inches = TextEditingController();
  final _cm = TextEditingController();
  final _weight = TextEditingController();

  int get _year => CampusTime.now().year;

  @override
  void dispose() {
    for (final c in [_birthYear, _feet, _inches, _cm, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(UserProfile? p, double? latestKg) {
    _loaded = true;
    _metric = p?.prefs.metric ?? false;
    _sex = p?.sex == null ? null : p!.sexValue;
    _activity = p?.activityLevel == null ? ActivityLevel.light : p!.activity;
    _mode = p?.goals?.goalMode ?? GoalMode.maintain;
    if (_mode == GoalMode.manual) _mode = GoalMode.maintain;
    _rate = p?.goals?.rateKgPerWeek?.abs();
    if (_rate == 0) _rate = null;
    if (p?.birthYear != null) _birthYear.text = '${p!.birthYear}';
    final h = p?.heightCm;
    if (h != null) {
      _cm.text = h.round().toString();
      final (ft, inch) = cmToFeetInches(h);
      _feet.text = '$ft';
      _inches.text = '$inch';
    }
    _startKg = latestKg;
    if (latestKg != null) {
      _weight.text = (_metric ? latestKg : kgToLb(latestKg)).toStringAsFixed(1);
    }
  }

  int? get _birth => int.tryParse(_birthYear.text.trim());

  double? get _heightCm {
    if (_metric) return double.tryParse(_cm.text.trim());
    final ft = int.tryParse(_feet.text.trim());
    if (ft == null) return null;
    return feetInchesToCm(ft, double.tryParse(_inches.text.trim()) ?? 0);
  }

  double? get _weightKg {
    final v = double.tryParse(_weight.text.trim());
    if (v == null) return null;
    return _metric ? v : lbToKg(v);
  }

  bool get _minor {
    final b = _birth;
    return b != null && _year - b < 18;
  }

  /// Signed rate for the chosen mode: negative to lose.
  double get _signedRate {
    final choices = rateChoices(_mode, metric: _metric);
    final r =
        (_rate != null && choices.any((c) => (c.abs() - _rate!).abs() < 1e-6))
        ? choices.firstWhere((c) => (c.abs() - _rate!).abs() < 1e-6)
        : choices.elementAtOrNull(1) ?? 0;
    return r;
  }

  GoalResult? _goal(UserProfile? p) {
    final b = _birth, h = _heightCm, w = _weightKg;
    if (b == null || h == null || w == null) return null;
    if (_year - b < minTrackingAge) return null;
    final adaptive = p?.tdee?.source == 'adaptive' ? p!.tdee!.estimate : null;
    return computeGoals(
      GoalInput(
        weightKg: w,
        heightCm: h,
        birthYear: b,
        sex: _sex ?? Sex.unspecified,
        activity: _activity,
        mode: _mode,
        rateKgPerWeek: _signedRate,
        maintenanceOverride: adaptive,
      ),
      currentYear: _year,
    );
  }

  String? _validate() {
    final b = _birth;
    if (b == null || b < _year - 100 || b > _year) {
      return 'Enter the year you were born.';
    }
    if (_year - b < minTrackingAge) {
      return 'Targets are for ages $minTrackingAge and up.';
    }
    final h = _heightCm;
    if (h == null || h < 120 || h > 230) return 'Enter your height.';
    final w = _weightKg;
    if (w == null || w < 30 || w > 300) return 'Enter your weight.';
    return null;
  }

  void _save(UserProfile? p) {
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final g = _goal(p)!;
    final w = _weightKg!;
    final messenger = ScaffoldMessenger.of(context);
    final day = ref.read(todayProvider).valueOrNull ?? DayKey.today();
    final adaptive = p?.tdee?.source == 'adaptive';
    final writes = <Future<void>>[
      ref.read(profileRepositoryProvider).patch({
        'birth_year': _birth,
        'height_cm': _heightCm,
        'sex': (_sex ?? Sex.unspecified).name,
        'activity_level': _activity.key,
        'intent': g.mode == GoalMode.maintain
            ? Intent.track.name
            : Intent.goal.name,
        'goals': Goals(
          mode: g.mode.name,
          calories: g.calories.toDouble(),
          proteinG: g.proteinG.toDouble(),
          carbsG: g.carbsG.toDouble(),
          fatG: g.fatG.toDouble(),
          rateKgPerWeek: g.rateKgPerWeek,
        ).toJson(),
        if (!adaptive)
          'tdee': {
            'estimate': g.maintenance.clamp(800, 6000).toDouble(),
            'source': 'formula',
            'updated_at': DateTime.now(),
          },
      }),
      // A new reading for today only when the weight actually changed.
      if (_startKg == null || (w - _startKg!).abs() > 0.05)
        ref.read(weightsRepositoryProvider).put(day, w),
    ];
    unawaited(
      Future.wait(writes).catchError((Object e) {
        messenger.showSnackBar(
          SnackBar(content: Text('Couldn’t save your targets. ($e)')),
        );
        return const <void>[];
      }),
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Targets saved: ${formatKcal(g.calories.toDouble())} kcal',
        ),
      ),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final profile = ref.watch(profileProvider).valueOrNull;
    final history = ref.watch(historyProvider).valueOrNull;
    if (!_loaded && profile != null && history != null) {
      _load(profile, history.latestWeight?.kg);
    }
    if (!_loaded) {
      return const Scaffold(body: Center(child: DiamondLoader()));
    }
    final goal = _goal(profile);
    final minor = _minor;
    final choices = rateChoices(_mode, metric: _metric);
    final rate = _signedRate;
    void changed() => setState(() => _error = null);

    return Scaffold(
      appBar: AppBar(title: const Text('Body and goal')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Space.gutter,
          Space.sm,
          Space.gutter,
          Space.xxxl,
        ),
        children: [
          NumberField(
            key: const Key('birthYear'),
            label: 'Year born',
            controller: _birthYear,
            onChanged: changed,
          ),
          Row(
            children: [
              if (_metric)
                Expanded(
                  child: NumberField(
                    key: const Key('heightCm'),
                    label: 'Height',
                    suffix: 'cm',
                    controller: _cm,
                    onChanged: changed,
                  ),
                )
              else ...[
                Expanded(
                  child: NumberField(
                    key: const Key('feet'),
                    label: 'Height',
                    suffix: 'ft',
                    controller: _feet,
                    onChanged: changed,
                  ),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: NumberField(
                    key: const Key('inches'),
                    label: '',
                    suffix: 'in',
                    controller: _inches,
                    onChanged: changed,
                  ),
                ),
              ],
              const SizedBox(width: Space.md),
              Expanded(
                child: NumberField(
                  key: const Key('weight'),
                  label: 'Weight',
                  suffix: _metric ? 'kg' : 'lb',
                  controller: _weight,
                  decimal: true,
                  onChanged: changed,
                ),
              ),
            ],
          ),
          const SectionLabel('Sex', padding: EdgeInsets.fromLTRB(4, 0, 4, 8)),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final (s, label) in const [
                (Sex.female, 'Female'),
                (Sex.male, 'Male'),
                (Sex.other, 'Other'),
                (Sex.unspecified, 'Prefer not to say'),
              ])
                FilterPill(
                  label: label,
                  selected: _sex == s,
                  onTap: () => setState(() => _sex = s),
                ),
            ],
          ),
          const SectionLabel('Activity'),
          CcCard(
            children: [
              for (final a in ActivityLevel.values)
                ActivityRow(
                  level: a,
                  selected: _activity == a,
                  onTap: () => setState(() => _activity = a),
                ),
            ],
          ),
          const SectionLabel('Goal'),
          if (minor)
            const NoteLine(
              key: Key('minor-note'),
              text:
                  'Under 18, Carolina Calories sets maintenance targets only. '
                  'Talk to a doctor or a campus dietitian about weight goals.',
            )
          else ...[
            MealTabs(
              meals: const ['Lose', 'Maintain', 'Gain'],
              selected: switch (_mode) {
                GoalMode.lose => 0,
                GoalMode.gain => 2,
                _ => 1,
              },
              onSelected: (i) => setState(() {
                _mode = [GoalMode.lose, GoalMode.maintain, GoalMode.gain][i];
                _rate = null;
              }),
            ),
            if (choices.isNotEmpty) ...[
              const SizedBox(height: Space.md),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final r in choices)
                    FilterPill(
                      label: formatRate(r, metric: _metric),
                      selected: rate == r,
                      onTap: () => setState(() => _rate = r.abs()),
                    ),
                ],
              ),
            ],
          ],
          if (goal != null) ...[
            const SizedBox(height: Space.xl),
            GoalSummary(result: goal, metric: _metric),
            if (profile?.tdee?.source == 'adaptive')
              Padding(
                padding: const EdgeInsets.only(top: Space.sm),
                child: Text(
                  'Using your learned maintenance of '
                  '${formatKcal(profile!.tdee!.estimate)} kcal.',
                  style: CcType.caption.copyWith(color: c.inkMuted),
                ),
              ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.lg),
              child: Text(
                _error!,
                key: const Key('goals-error'),
                style: CcType.callout.copyWith(color: c.warning),
              ),
            ),
          const SizedBox(height: Space.xl),
          FilledButton(
            key: const Key('goals-save'),
            onPressed: () => _save(profile),
            child: const Text('Save targets'),
          ),
        ],
      ),
    );
  }
}

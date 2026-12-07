import 'dart:async';

import 'package:flutter/material.dart' hide Intent;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/dietary.dart';
import '../../domain/nutrition/energy.dart';
import '../../domain/nutrition/goals.dart';
import '../../domain/nutrition/units.dart';
import '../../domain/time/day_key.dart';
import '../auth/save_data_sheet.dart';

enum OnboardingStep { intent, body, goal, diet, notify, done }

/// Youngest age that can track. Browsing menus has no age limit.
const minTrackingAge = 13;

/// Steps for an intent: browsing skips body stats and goals; tracking
/// skips the goal choice (maintenance targets).
List<OnboardingStep> stepsFor(Intent? intent) => [
  OnboardingStep.intent,
  if (intent == Intent.track || intent == Intent.goal) OnboardingStep.body,
  if (intent == Intent.goal) OnboardingStep.goal,
  OnboardingStep.diet,
  OnboardingStep.notify,
  OnboardingStep.done,
];

/// Weekly rate choices in kg, labelled in the person's units.
List<double> rateChoices(GoalMode mode, {required bool metric}) {
  if (mode == GoalMode.lose) {
    return metric ? [0.25, 0.5, 0.75] : [lbToKg(0.5), lbToKg(1), lbToKg(1.5)];
  }
  if (mode == GoalMode.gain) {
    return metric ? [0.25, 0.5] : [lbToKg(0.5), lbToKg(1)];
  }
  return const [];
}

String formatRate(double kg, {required bool metric}) {
  final v = metric ? kg.abs() : kgToLb(kg.abs());
  final s = v == v.roundToDouble()
      ? v.round().toString()
      : v.toStringAsFixed(v * 4 == (v * 4).roundToDouble() ? 2 : 1);
  final trimmed = s.contains('.') ? s.replaceFirst(RegExp(r'0+$'), '') : s;
  return '$trimmed ${metric ? 'kg' : 'lb'} a week';
}

/// "What do you want?" → body stats → goal → diet and allergens →
/// notifications → done. Nothing is saved until the last step.
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  int _index = 0;
  bool _saving = false;
  String? _error;

  Intent? _intent;
  Sex? _sex;
  ActivityLevel _activity = ActivityLevel.light;
  bool _metric = false;
  GoalMode _mode = GoalMode.lose;
  double? _rate;
  final _diets = <Diet>{};
  final _allergens = <Allergen>{};
  var _emphasis = <String>[];
  bool _notify = false;

  final _birthYear = TextEditingController();
  final _feet = TextEditingController();
  final _inches = TextEditingController();
  final _cm = TextEditingController();
  final _weight = TextEditingController();

  int get _year => CampusTime.now().year;

  List<OnboardingStep> get _steps => stepsFor(_intent);
  OnboardingStep get _step => _steps[_index.clamp(0, _steps.length - 1)];

  @override
  void dispose() {
    for (final c in [_birthYear, _feet, _inches, _cm, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  // ---- Body stats --------------------------------------------------------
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

  String? _validateBody() {
    final b = _birth;
    if (b == null || b < _year - 100 || b > _year) {
      return 'Enter the year you were born.';
    }
    if (_year - b < minTrackingAge) {
      return 'Tracking is for ages $minTrackingAge and up. You can still '
          'browse menus: go back and pick “Browse menus”.';
    }
    final h = _heightCm;
    if (h == null || h < 120 || h > 230) return 'Enter your height.';
    final w = _weightKg;
    if (w == null || w < 30 || w > 300) return 'Enter your weight.';
    return null;
  }

  GoalResult? get _goal {
    if (_intent == null || _intent == Intent.browse) return null;
    final b = _birth, h = _heightCm, w = _weightKg;
    if (b == null || h == null || w == null) return null;
    final mode = _intent == Intent.goal ? _mode : GoalMode.maintain;
    final rate =
        _rate ?? rateChoices(mode, metric: _metric).elementAtOrNull(1) ?? 0;
    return computeGoals(
      GoalInput(
        weightKg: w,
        heightCm: h,
        birthYear: b,
        sex: _sex ?? Sex.unspecified,
        activity: _activity,
        mode: mode,
        rateKgPerWeek: rate,
      ),
      currentYear: _year,
    );
  }

  bool get _minor {
    final b = _birth;
    return b != null && _year - b < 18;
  }

  // ---- Navigation ----------------------------------------------------------
  void _next() {
    FocusScope.of(context).unfocus();
    if (_step == OnboardingStep.body) {
      final err = _validateBody();
      if (err != null) {
        setState(() => _error = err);
        return;
      }
    }
    if (_step == OnboardingStep.done) {
      _save();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _index++;
    });
  }

  void _back() {
    if (_index == 0) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _error = null;
      _index--;
    });
  }

  Future<void> _enableNotifications() async {
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    final ok = await ref.read(notificationsServiceProvider).enable(uid);
    if (!mounted) return;
    setState(() => _notify = ok);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notifications are off. You can turn them on in Me.'),
        ),
      );
    }
    _next();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final goal = _goal;
    final tracking = goal != null;
    final profile = UserProfile(
      intent: (_intent ?? Intent.browse).name,
      onboarded: true,
      birthYear: tracking ? _birth : null,
      heightCm: tracking ? _heightCm : null,
      sex: tracking ? (_sex ?? Sex.unspecified).name : null,
      activityLevel: tracking ? _activity.key : null,
      goals: goal == null
          ? null
          : Goals(
              mode: goal.mode.name,
              calories: goal.calories.toDouble(),
              proteinG: goal.proteinG.toDouble(),
              carbsG: goal.carbsG.toDouble(),
              fatG: goal.fatG.toDouble(),
              rateKgPerWeek: goal.rateKgPerWeek,
            ),
      tdee: goal == null
          ? null
          : Tdee(estimate: goal.maintenance.clamp(800, 6000).toDouble()),
      prefs: Prefs(
        units: _metric ? 'metric' : 'imperial',
        diet: [for (final d in _diets) d.key],
        allergens: [for (final a in _allergens) a.key],
        emphasis: _emphasis,
        notifyFavorites: _notify,
      ),
    );
    // Don't wait for the server: Firestore applies these locally at once,
    // the profile stream sees `onboarded` and the router moves on, even
    // offline. Only a rejection comes back here.
    final messenger = ScaffoldMessenger.of(context);
    final day = ref.read(todayProvider).valueOrNull ?? DayKey.today();
    final writes = [
      if (tracking) ref.read(weightsRepositoryProvider).put(day, _weightKg!),
      ref.read(profileRepositoryProvider).save(profile),
    ];
    unawaited(
      Future.wait(writes).catchError((Object e) {
        if (mounted) setState(() => _saving = false);
        messenger.showSnackBar(
          SnackBar(content: Text(failedText('save your profile', e))),
        );
        return const <void>[];
      }),
    );
  }

  // ---- UI ----------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final steps = _steps;
    final canContinue = switch (_step) {
      OnboardingStep.intent => _intent != null,
      _ => true,
    };
    final primary = switch (_step) {
      OnboardingStep.notify => 'Not now',
      OnboardingStep.done => 'Start',
      _ => 'Continue',
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: _back,
        ),
        title: _Progress(count: steps.length, at: _index),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.of(context, Motion.medium),
                switchInCurve: Motion.standard,
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      Space.gutter,
                      Space.md,
                      Space.gutter,
                      Space.xl,
                    ),
                    children: switch (_step) {
                      OnboardingStep.intent => _intentStep(c),
                      OnboardingStep.body => _bodyStep(c),
                      OnboardingStep.goal => _goalStep(c),
                      OnboardingStep.diet => _dietStep(c),
                      OnboardingStep.notify => _notifyStep(c),
                      OnboardingStep.done => _doneStep(c),
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.gutter,
                Space.sm,
                Space.gutter,
                Space.lg,
              ),
              child: Column(
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.md),
                      child: Text(
                        _error!,
                        key: const Key('onboarding-error'),
                        style: CcType.callout.copyWith(color: c.warning),
                      ),
                    ),
                  if (_step == OnboardingStep.notify) ...[
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      onPressed: _enableNotifications,
                      child: const Text('Turn on alerts'),
                    ),
                    const SizedBox(height: Space.sm),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: _next,
                      child: Text(primary),
                    ),
                  ] else ...[
                    FilledButton(
                      key: const Key('onboarding-next'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      onPressed: canContinue && !_saving ? _next : null,
                      child: _saving
                          ? const DiamondLoader(size: 22)
                          : Text(primary),
                    ),
                    if (_step == OnboardingStep.done) ...[
                      const SizedBox(height: Space.sm),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: _saving
                            ? null
                            : () => showSaveDataSheet(context),
                        child: const Text('Save your data with an account'),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(CcColors c, String title, [String? body]) => Padding(
    padding: const EdgeInsets.only(bottom: Space.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CapScale(
          max: CapScale.headline,
          child: Text(title, style: CcType.headline.copyWith(color: c.ink)),
        ),
        if (body != null) ...[
          const SizedBox(height: Space.sm),
          Text(body, style: CcType.callout.copyWith(color: c.inkMuted)),
        ],
      ],
    ),
  );

  List<Widget> _intentStep(CcColors c) => [
    _title(c, 'What do you want from Carolina Calories?'),
    for (final (intent, title, body) in [
      (
        Intent.browse,
        'Browse menus',
        'See what’s open and what’s on. No numbers needed.',
      ),
      (Intent.track, 'Track what I eat', 'Log meals from any hall in a tap.'),
      (
        Intent.goal,
        'Reach a weight goal',
        'Targets that adapt as you go, at a safe pace.',
      ),
    ])
      _Choice(
        title: title,
        body: body,
        selected: _intent == intent,
        onTap: () => setState(() => _intent = intent),
      ),
  ];

  List<Widget> _bodyStep(CcColors c) {
    final goal = _goal;
    return [
      _title(
        c,
        'About you',
        'Used only to estimate your energy needs. You can change it any time.',
      ),
      _Segmented(
        options: const ['Imperial', 'Metric'],
        selected: _metric ? 1 : 0,
        onSelected: (i) => setState(() {
          final h = _heightCm, w = _weightKg;
          _metric = i == 1;
          // Carry what was typed across units.
          if (h != null) {
            if (_metric) {
              _cm.text = h.round().toString();
            } else {
              final (ft, inch) = cmToFeetInches(h);
              _feet.text = '$ft';
              _inches.text = '$inch';
            }
          }
          if (w != null) {
            _weight.text = (_metric ? w : kgToLb(w)).round().toString();
          }
        }),
      ),
      const SizedBox(height: Space.lg),
      NumberField(
        key: const Key('birthYear'),
        label: 'Year born',
        controller: _birthYear,
        hint: '${_year - 19}',
        onChanged: () => setState(() {}),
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
                onChanged: () => setState(() {}),
              ),
            )
          else ...[
            Expanded(
              child: NumberField(
                key: const Key('feet'),
                label: 'Height',
                suffix: 'ft',
                controller: _feet,
                onChanged: () => setState(() {}),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: NumberField(
                key: const Key('inches'),
                label: '',
                suffix: 'in',
                controller: _inches,
                onChanged: () => setState(() {}),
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
              onChanged: () => setState(() {}),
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
      if (_intent == Intent.track && goal != null) ...[
        const SizedBox(height: Space.xl),
        GoalSummary(result: goal, metric: _metric),
      ],
    ];
  }

  List<Widget> _goalStep(CcColors c) {
    final goal = _goal;
    final minor = _minor;
    final choices = rateChoices(_mode, metric: _metric);
    final rate = _rate ?? choices.elementAtOrNull(1);
    return [
      _title(c, 'Your goal'),
      if (minor)
        const NoteLine(
          key: Key('minor-note'),
          text:
              'Under 18, Carolina Calories sets maintenance targets only. '
              'Growing bodies need the fuel. Talk to a doctor or a campus '
              'dietitian about weight goals.',
        )
      else ...[
        _Segmented(
          options: const ['Lose', 'Maintain', 'Gain'],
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
          const SectionLabel('Pace'),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final r in choices)
                FilterPill(
                  label: formatRate(r, metric: _metric),
                  selected: rate == r,
                  onTap: () => setState(() => _rate = r),
                ),
            ],
          ),
        ],
      ],
      if (goal != null) ...[
        const SizedBox(height: Space.xl),
        GoalSummary(result: goal, metric: _metric),
      ],
    ];
  }

  List<Widget> _dietStep(CcColors c) => [
    _title(
      c,
      'Diet and allergens',
      'Picks follow your diet and lean toward what you choose. Items with '
          'your allergens are flagged on every menu, not hidden.',
    ),
    const SectionLabel('I eat', padding: EdgeInsets.fromLTRB(4, 0, 4, 8)),
    Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        for (final d in Diet.requirable)
          FilterPill(
            label: d.label,
            selected: _diets.contains(d),
            onTap: () => setState(() {
              if (!_diets.remove(d)) _diets.add(d);
            }),
          ),
      ],
    ),
    for (final d in _diets)
      if (d.note case final note?)
        Padding(
          padding: const EdgeInsets.only(top: Space.sm),
          child: Text(note, style: CcType.caption.copyWith(color: c.inkMuted)),
        ),
    const SectionLabel('I avoid'),
    Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        for (final a in Allergen.values)
          FilterPill(
            label: a.label,
            selected: _allergens.contains(a),
            onTap: () => setState(() {
              if (!_allergens.remove(a)) _allergens.add(a);
            }),
          ),
      ],
    ),
    const SectionLabel('Picks lean toward'),
    Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        for (final e in Emphasis.values)
          FilterPill(
            label: e.label,
            selected: _emphasis.contains(e.key),
            onTap: () =>
                setState(() => _emphasis = Emphasis.toggle(_emphasis, e)),
          ),
      ],
    ),
    const SizedBox(height: Space.xl),
    Text(
      'Allergen data comes from Carolina Dining and each chain. Always check '
      'with staff if an allergy is serious.',
      style: CcType.caption.copyWith(color: c.inkFaint),
    ),
  ];

  List<Widget> _notifyStep(CcColors c) => [
    _title(
      c,
      'Know when a favorite is on',
      'Tap the diamond on any dish to favorite it. The evening before it’s '
          'served, we’ll send one heads-up. Nothing else.',
    ),
    const SizedBox(height: Space.xl),
    Center(
      child: _BellArt(color: c.accent, ink: c.ink),
    ),
  ];

  List<Widget> _doneStep(CcColors c) {
    final goal = _goal;
    return [
      _title(
        c,
        'You’re set.',
        goal == null
            ? 'Menus, hours and picks for every hall are a tap away.'
            : 'Your targets are below. They adapt as you log and weigh in.',
      ),
      if (goal != null) GoalSummary(result: goal, metric: _metric),
      const SizedBox(height: Space.xl),
      Text(
        'You’re using Carolina Calories as a guest. Save your data with '
        'Apple, Google or email to keep your log if you change phones. You '
        'can do it later from Me.',
        style: CcType.callout.copyWith(color: c.inkMuted),
      ),
    ];
  }
}

/// Daily targets with every adjustment spelled out.
class GoalSummary extends StatelessWidget {
  const GoalSummary({super.key, required this.result, required this.metric});
  final GoalResult result;
  final bool metric;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    // Under the floor, the pace is whatever the floor allows, not the one
    // asked for: say that instead of quoting a capped rate.
    final realPace = (result.maintenance - result.calories) * 7 / kcalPerKg;
    final notes = <String>[
      if (result.minor && result.mode == GoalMode.maintain)
        'Maintenance only while you’re under 18.',
      if (result.floorApplied)
        'Kept at ${formatKcal(result.calories.toDouble())} kcal: we don’t '
            'suggest going below this without a clinician. '
            '${realPace > 0.02 ? 'That’s about ${formatRate(realPace, metric: metric)}.' : 'That’s about maintenance for you.'}'
      else if (result.rateCapped)
        'Pace slowed to ${formatRate(result.rateKgPerWeek, metric: metric)}, '
            'the safe limit for your weight.',
    ];
    return Container(
      key: const Key('goal-summary'),
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Corners.mdAll,
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('DAILY TARGET', style: CcType.label.copyWith(color: c.inkMuted)),
          const SizedBox(height: Space.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              CapScale(
                max: CapScale.headline,
                child: Text(
                  formatKcal(result.calories.toDouble()),
                  key: const Key('goal-kcal'),
                  style: CcType.display.copyWith(fontSize: 44, color: c.ink),
                ),
              ),
              const SizedBox(width: Space.sm),
              Text('kcal', style: CcType.callout.copyWith(color: c.inkMuted)),
            ],
          ),
          const SizedBox(height: Space.md),
          MacroChips(
            hideCalories: true,
            proteinG: result.proteinG.toDouble(),
            carbsG: result.carbsG.toDouble(),
            fatG: result.fatG.toDouble(),
          ),
          const SizedBox(height: Space.md),
          Text(
            'Maintenance is about ${formatKcal(result.maintenance.toDouble())} '
            'kcal.',
            style: CcType.caption.copyWith(color: c.inkMuted),
          ),
          for (final n in notes) ...[
            const SizedBox(height: Space.sm),
            NoteLine(text: n),
          ],
        ],
      ),
    );
  }
}

class NoteLine extends StatelessWidget {
  const NoteLine({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Diamond(color: c.accent, size: 9),
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(text, style: CcType.callout.copyWith(color: c.ink)),
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.count, required this.at});
  final int count, at;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Semantics(
      label: 'Step ${at + 1} of $count',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Diamond(
                color: i <= at ? c.accent : c.closed,
                size: i == at ? 12 : 9,
                outline: i > at,
              ),
            ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final String title, body;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? c.accent.withValues(alpha: 0.12) : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: Corners.mdAll,
            side: BorderSide(
              color: selected ? c.accent : c.line,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            customBorder: const RoundedRectangleBorder(
              borderRadius: Corners.mdAll,
            ),
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Row(
                children: [
                  Diamond(
                    color: selected ? c.accent : c.closed,
                    size: 16,
                    outline: !selected,
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: CcType.subtitle.copyWith(color: c.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          body,
                          style: CcType.caption.copyWith(color: c.inkMuted),
                        ),
                      ],
                    ),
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

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) =>
      MealTabs(meals: options, selected: selected, onSelected: onSelected);
}

class NumberField extends StatelessWidget {
  const NumberField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.suffix,
    this.hint,
    this.decimal = false,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final String? suffix, hint;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: CcType.label.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                RegExp(decimal ? r'[0-9.]' : '[0-9]'),
              ),
            ],
            style: CcType.number.copyWith(fontSize: 20, color: c.ink),
            decoration: InputDecoration(
              hintText: hint,
              // Always visible: suffixText hides while the field is empty.
              suffixIcon: suffix == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(right: Space.md),
                      child: Text(
                        suffix!,
                        style: CcType.body.copyWith(color: c.inkMuted),
                      ),
                    ),
              suffixIconConstraints: const BoxConstraints(),
              filled: true,
              fillColor: c.surface,
              border: OutlineInputBorder(
                borderRadius: Corners.smAll,
                borderSide: BorderSide(color: c.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: Corners.smAll,
                borderSide: BorderSide(color: c.line),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ActivityRow extends StatelessWidget {
  const ActivityRow({
    super.key,
    required this.level,
    required this.selected,
    required this.onTap,
  });

  final ActivityLevel level;
  final bool selected;
  final VoidCallback onTap;

  static const _names = {
    ActivityLevel.sedentary: 'Sedentary',
    ActivityLevel.light: 'Lightly active',
    ActivityLevel.moderate: 'Moderately active',
    ActivityLevel.active: 'Very active',
    ActivityLevel.veryActive: 'Athlete',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Semantics(
      selected: selected,
      button: true,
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
                      _names[level]!,
                      style: CcType.subtitle.copyWith(
                        fontSize: 15,
                        color: c.ink,
                      ),
                    ),
                    Text(
                      level.description,
                      style: CcType.caption.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
              if (selected) Diamond(color: c.accent, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}

/// A diamond-cluster bell for the notifications ask.
class _BellArt extends StatelessWidget {
  const _BellArt({required this.color, required this.ink});
  final Color color, ink;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 120,
        height: 120,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Diamond(color: color.withValues(alpha: 0.18), size: 120),
            Diamond(color: color, size: 56),
            Positioned(
              top: 18,
              right: 22,
              child: Diamond(color: ink, size: 22),
            ),
          ],
        ),
      ),
    );
  }
}

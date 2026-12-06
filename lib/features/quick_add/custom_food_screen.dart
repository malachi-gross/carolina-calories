import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/meals.dart';
import '../../domain/time/day_key.dart';
import '../log/log_actions.dart';
import 'quick_add_widgets.dart';

/// Enter a food yourself. Only the name and calories are required; a macro
/// left empty is unknown, never zero.
///
/// Pops with true once something was logged or planned. With [returnOnly]
/// nothing is logged or saved: it pops with the [CustomFood] (a scan's
/// "Add something it missed").
class CustomFoodScreen extends ConsumerStatefulWidget {
  const CustomFoodScreen({
    super.key,
    required this.slot,
    this.initialName = '',
    this.returnOnly = false,
  });

  final MealSlot slot;
  final String initialName;
  final bool returnOnly;

  @override
  ConsumerState<CustomFoodScreen> createState() => _CustomFoodScreenState();
}

/// The nutrients "More nutrients" offers, with their units.
const _more = [
  ('saturated_fat_g', 'Saturated fat', 'g'),
  ('sodium_mg', 'Sodium', 'mg'),
  ('fiber_g', 'Fiber', 'g'),
  ('sugars_g', 'Sugars', 'g'),
  ('cholesterol_mg', 'Cholesterol', 'mg'),
];

class _CustomFoodScreenState extends ConsumerState<CustomFoodScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialName);
  final _kcal = TextEditingController();
  final _serving = TextEditingController();
  final _macros = {
    for (final k in [
      'protein_g',
      'carbs_g',
      'fat_g',
      for (final m in _more) m.$1,
    ])
      k: TextEditingController(),
  };
  bool _save = true;
  bool _showMore = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _kcal, _serving, ..._macros.values]) {
      c.dispose();
    }
    super.dispose();
  }

  static double? _num(String s) =>
      double.tryParse(s.trim().replaceAll(',', ''));

  CustomFood _food() => CustomFood(
    name: _name.text.trim(),
    calories: _num(_kcal.text)!,
    servingSize: _serving.text.trim().isEmpty ? null : _serving.text.trim(),
    nutrients: {
      for (final MapEntry(:key, :value) in _macros.entries)
        key: ?_num(value.text),
    },
  );

  void _submit({MealSlot? plan}) {
    if (!_form.currentState!.validate()) return;
    final food = _food();
    final nav = Navigator.of(context);
    if (widget.returnOnly) {
      nav.pop(food);
      return;
    }
    setState(() => _busy = true);
    if (_save) {
      // Applied locally at once; never wait on the server (offline).
      unawaited(
        ref
            .read(customFoodsRepositoryProvider)
            .add(food)
            .catchError((Object e) => debugPrint('save custom food: $e')),
      );
    }
    final day = ref.read(todayProvider).valueOrNull ?? DayKey.today();
    final done = logEntriesWithUndo(context, ref, [
      Entry(
        date: day.id,
        meal: (plan ?? widget.slot).label,
        name: food.name,
        calories: food.calories,
        nutrients: food.nutrients,
        servingSize: food.servingSize,
        planned: plan != null,
        source: 'custom',
      ),
    ]);
    nav.pop(true);
    unawaited(done);
  }

  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? 'Give it a name' : null;

  String? _calories(String? v) {
    final n = _num(v ?? '');
    if (n == null) return 'Enter calories';
    if (n < 0 || n > 5000) return 'Between 0 and 5,000';
    return null;
  }

  String? _amount(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = _num(v);
    if (n == null || n < 0 || n > 2000) return 'Check this';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final numeric = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];

    // Three across, or stacked when large text leaves no room for labels.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    Widget macro(String key, String label, Color color) => _flex(
      stacked,
      CcCard(
        dividers: false,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        children: [
          Row(
            children: [
              Diamond(color: color, size: 9),
              const SizedBox(width: 6),
              Text(
                label,
                style: CcType.caption.copyWith(
                  color: c.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          TextFormField(
            key: Key('custom-$key'),
            controller: _macros[key],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: numeric,
            validator: _amount,
            style: CcType.title.copyWith(color: c.ink),
            decoration: bareInput(
              hint: '—',
              suffix: 'g',
              semanticCounterText: '$label in grams, optional',
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CapScale(
              max: CapScale.headline,
              child: Text(
                'Custom food',
                style: CcType.headline.copyWith(fontSize: 26, color: c.ink),
              ),
            ),
            Text(
              widget.returnOnly
                  ? 'Adding to your plate'
                  : 'Adding to ${widget.slot.label}',
              style: CcType.caption.copyWith(color: c.inkMuted),
            ),
          ],
        ),
      ),
      bottomNavigationBar: LogBar(
        label: widget.returnOnly
            ? 'Add to plate'
            : 'Log to ${widget.slot.label}',
        busy: _busy,
        onLog: _submit,
        onPlan: widget.returnOnly ? null : (s) => _submit(plan: s),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.sm,
            Space.lg,
            Space.xxl,
          ),
          children: [
            CcCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              children: [
                _Field(
                  label: 'Name',
                  child: TextFormField(
                    key: const Key('custom-name'),
                    controller: _name,
                    autofocus: widget.initialName.isEmpty,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 120,
                    validator: _required,
                    style: CcType.subtitle.copyWith(color: c.ink),
                    decoration: bareInput(counter: false),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Field(
                        label: 'Calories',
                        child: TextFormField(
                          key: const Key('custom-kcal'),
                          controller: _kcal,
                          autofocus: widget.initialName.isNotEmpty,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: numeric,
                          validator: _calories,
                          style: CcType.title.copyWith(color: c.ink),
                          decoration: bareInput(suffix: 'kcal'),
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: _Field(
                        label: 'Serving',
                        optional: true,
                        child: TextFormField(
                          key: const Key('custom-serving'),
                          controller: _serving,
                          maxLength: 60,
                          style: CcType.subtitle.copyWith(color: c.ink),
                          decoration: bareInput(hint: '1 wrap', counter: false),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SectionLabel('Macros · optional'),
            Flex(
              direction: stacked ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: stacked
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.start,
              spacing: Space.sm,
              children: [
                macro('protein_g', 'Protein', c.protein),
                macro('carbs_g', 'Carbs', c.carbs),
                macro('fat_g', 'Fat', c.fat),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, Space.sm, 4, 0),
              child: Text(
                'Leave any you don’t know empty. Today counts it as unknown, '
                'never as zero.',
                style: CcType.caption.copyWith(color: c.inkMuted),
              ),
            ),
            if (!widget.returnOnly) ...[
              const SizedBox(height: Space.lg),
              CcCard(
                children: [
                  SwitchListTile(
                    key: const Key('custom-save'),
                    value: _save,
                    onChanged: (v) => setState(() => _save = v),
                    title: Text(
                      'Save to My foods',
                      style: CcType.subtitle.copyWith(
                        fontSize: 16,
                        color: c.ink,
                      ),
                    ),
                    subtitle: Text(
                      'Shows in search and Recent next time',
                      style: CcType.caption.copyWith(color: c.inkMuted),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: Space.sm),
            if (!_showMore)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('custom-more'),
                  onPressed: () => setState(() => _showMore = true),
                  icon: const Icon(Icons.add),
                  label: const Text('More nutrients (sodium, fiber, sugar…)'),
                ),
              )
            else ...[
              const SectionLabel('More nutrients · optional'),
              CcCard(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  for (final (key, label, unit) in _more)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: CcType.callout.copyWith(color: c.ink),
                          ),
                        ),
                        SizedBox(
                          width: 120,
                          child: TextFormField(
                            key: Key('custom-$key'),
                            controller: _macros[key],
                            textAlign: TextAlign.end,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: numeric,
                            validator: _amount,
                            style: CcType.number.copyWith(color: c.ink),
                            decoration: bareInput(
                              hint: '—',
                              suffix: unit,
                              semanticCounterText: '$label, optional',
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _flex(bool stacked, Widget child) =>
      stacked ? child : Expanded(child: child);
}

/// A caps label over a bare input.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.optional = false,
  });
  final String label;
  final Widget child;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: const EdgeInsets.only(top: Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: label.toUpperCase(),
              children: [
                if (optional)
                  TextSpan(
                    text: '  optional',
                    style: CcType.caption.copyWith(
                      color: c.inkMuted,
                      letterSpacing: 0,
                    ),
                  ),
              ],
            ),
            style: CcType.label.copyWith(color: c.inkMuted),
          ),
          child,
        ],
      ),
    );
  }
}

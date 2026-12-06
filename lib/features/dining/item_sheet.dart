import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/dining.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/dietary.dart';
import '../../domain/food/meals.dart';
import '../log/log_actions.dart';

/// What the sheet's two buttons do: log into [logSlot] now, or plan into
/// [planSlot] (no plan button when null).
class LogTargets {
  const LogTargets({required this.logSlot, this.planSlot});
  final MealSlot logSlot;
  final MealSlot? planSlot;
}

/// Completes with true when something was logged or planned.
Future<bool?> showItemSheet(
  BuildContext context, {
  required MenuItem item,
  required LogPlace place,
  required LogTargets targets,
  String? station,

  /// Full nutrition already in hand (a custom food), instead of `recipes/`.
  Recipe? recipe,

  /// The tapped row; the sheet grows out of it.
  BuildContext? origin,
}) {
  // A lingering "Logged…" bar would cover the sheet's buttons.
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  final sheet = showModalBottomSheet<bool>(
    context: context,
    // Above the tab bar, not inside the shell.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ItemSheet(
      item: item,
      place: place,
      targets: targets,
      station: station,
      recipe: recipe,
    ),
  );
  if (origin != null && origin.mounted) expandIntoSheet(origin);
  return sheet;
}

/// Full nutrition for one food, a live serving stepper, and Log / Plan.
class ItemSheet extends ConsumerStatefulWidget {
  const ItemSheet({
    super.key,
    required this.item,
    required this.place,
    required this.targets,
    this.station,
    this.recipe,
  });

  final MenuItem item;
  final LogPlace place;
  final LogTargets targets;
  final String? station;
  final Recipe? recipe;

  /// Hall and chain items have a `recipes/` doc and can be favorited.
  bool get isRecipe => place.source == 'menu' || place.source == 'static';

  @override
  ConsumerState<ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends ConsumerState<ItemSheet> {
  double _servings = 1;
  bool _busy = false;

  void _step(double by) {
    final next = (_servings + by).clamp(0.5, 10.0);
    if (next != _servings) {
      HapticFeedback.selectionClick();
      setState(() => _servings = next);
    }
  }

  Future<void> _go({required bool planned}) async {
    setState(() => _busy = true);
    final slot = planned ? widget.targets.planSlot! : widget.targets.logSlot;
    final nav = Navigator.of(context);
    final ok = await logWithUndo(
      context,
      ref,
      [(item: widget.item, servings: _servings)],
      slot: slot,
      planned: planned,
      place: widget.place,
      known: {widget.item.id: ?widget.recipe},
    );
    if (ok) {
      nav.pop(true);
    } else if (mounted) {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final item = widget.item;
    final prefs = ref.watch(prefsProvider);
    final recipe = widget.recipe != null
        ? AsyncData<Recipe?>(widget.recipe)
        : widget.isRecipe
        ? ref.watch(recipeProvider(item.id))
        : const AsyncData<Recipe?>(null);
    final r = recipe.valueOrNull;
    final favs = ref.watch(favoritesProvider).valueOrNull ?? const [];
    final fav = favs.any((f) => f.id == item.id || f.recipeId == item.id);

    final nutrients = <String, double>{
      if (item.proteinG != null) 'protein_g': item.proteinG!,
      if (item.carbsG != null) 'carbs_g': item.carbsG!,
      if (item.fatG != null) 'fat_g': item.fatG!,
      ...?r?.nutrients,
    };
    final kcal = r?.calories ?? item.calories;
    double? x(double? v) => v == null ? null : v * _servings;
    final hits = allergenHits(r?.allergens ?? item.allergens, prefs.avoid);
    final allergens = r?.allergens.isNotEmpty == true
        ? r!.allergens
        : item.allergens;
    final diets = [
      for (final t in item.tags)
        if (Diet.fromKey(t) case final d?) d.label,
    ];
    final serving = r?.servingSize ?? item.servingSize;
    final plan = widget.targets.planSlot;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        children: [
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(
                Space.gutter,
                0,
                Space.gutter,
                Space.lg,
              ),
              children: [
                Text(
                  [
                    widget.place.locationName,
                    ?widget.station,
                  ].join(' · ').toUpperCase(),
                  style: CcType.label.copyWith(color: c.accentText),
                ),
                const SizedBox(height: Space.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: CapScale(
                        max: CapScale.headline,
                        child: Text(
                          item.name,
                          style: CcType.headline.copyWith(color: c.ink),
                        ),
                      ),
                    ),
                    if (widget.isRecipe)
                      _FavoriteButton(item: item, place: widget.place, on: fav),
                  ],
                ),
                if (serving != null) ...[
                  const SizedBox(height: Space.xs),
                  Text(
                    'Serving: $serving',
                    style: CcType.callout.copyWith(color: c.inkMuted),
                  ),
                ],
                if (hits.isNotEmpty) ...[
                  const SizedBox(height: Space.md),
                  _Warning(
                    'Contains ${hits.map((a) => a.label.toLowerCase()).join(', ')}',
                  ),
                ],
                const SizedBox(height: Space.lg),
                ServingStepper(
                  servings: _servings,
                  onMinus: () => _step(-0.5),
                  onPlus: () => _step(0.5),
                ),
                const SizedBox(height: Space.lg),
                MacroChips(
                  calories: x(kcal),
                  proteinG: x(nutrients['protein_g']),
                  carbsG: x(nutrients['carbs_g']),
                  fatG: x(nutrients['fat_g']),
                  hideCalories: prefs.hideCalories,
                ),
                const SectionLabel('Nutrition'),
                CcCard(
                  children: [
                    if (!prefs.hideCalories)
                      _NutrientRow('Calories', formatKcal(x(kcal)), bold: true),
                    for (final (key, label, unit, indent) in _rows)
                      if (key == 'fat_g' ||
                          key == 'carbs_g' ||
                          key == 'protein_g' ||
                          nutrients.containsKey(key))
                        _NutrientRow(
                          label,
                          formatNutrientAmount(x(nutrients[key]), unit),
                          indent: indent,
                          bold: !indent,
                        ),
                  ],
                ),
                if (recipe.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: Text(
                      'Full nutrition didn’t load, so this shows the menu’s '
                      'summary. Logging still works.',
                      key: const Key('recipe-error'),
                      style: CcType.caption.copyWith(color: c.inkMuted),
                    ),
                  ),
                if (recipe.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(Space.md),
                    child: Center(child: DiamondLoader(size: 20)),
                  ),
                if (kcal == null)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: Text(
                      'Calories aren’t posted for this item. It logs as '
                      '0 kcal unless the macros are known.',
                      style: CcType.caption.copyWith(color: c.inkMuted),
                    ),
                  ),
                if (allergens.isNotEmpty || diets.isNotEmpty) ...[
                  const SectionLabel('Allergens and diet'),
                  Text(
                    [
                      if (allergens.isNotEmpty)
                        'Contains: ${allergens.map((a) => Allergen.fromKey(a)?.label ?? a).join(', ')}',
                      if (diets.isNotEmpty) diets.join(' · '),
                    ].join('\n'),
                    style: CcType.callout.copyWith(color: c.ink),
                  ),
                  for (final t in item.tags)
                    if (Diet.fromKey(t)?.note case final note?) ...[
                      const SizedBox(height: Space.xs),
                      Text(
                        note,
                        style: CcType.caption.copyWith(color: c.inkMuted),
                      ),
                    ],
                ],
                if (r?.ingredients case final ing? when ing.isNotEmpty) ...[
                  const SectionLabel('Ingredients'),
                  Text(ing, style: CcType.caption.copyWith(color: c.inkMuted)),
                ],
                const SizedBox(height: Space.md),
                Text(
                  'Allergen info comes from the menu. Ask staff if it matters.',
                  style: CcType.caption.copyWith(color: c.inkFaint),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                Space.gutter,
                Space.md,
                Space.gutter,
                Space.md,
              ),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  if (plan != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : () => _go(planned: true),
                        child: Text('Plan for ${plan.label}'),
                      ),
                    ),
                    const SizedBox(width: Space.md),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy ? null : () => _go(planned: false),
                      child: const Text('Log now'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _rows = [
    ('fat_g', 'Fat', 'g', false),
    ('saturated_fat_g', 'Saturated fat', 'g', true),
    ('trans_fat_g', 'Trans fat', 'g', true),
    ('cholesterol_mg', 'Cholesterol', 'mg', false),
    ('sodium_mg', 'Sodium', 'mg', false),
    ('carbs_g', 'Carbohydrates', 'g', false),
    ('fiber_g', 'Fiber', 'g', true),
    ('sugars_g', 'Sugars', 'g', true),
    ('added_sugars_g', 'Added sugars', 'g', true),
    ('protein_g', 'Protein', 'g', false),
    ('calcium_mg', 'Calcium', 'mg', false),
    ('iron_mg', 'Iron', 'mg', false),
    ('potassium_mg', 'Potassium', 'mg', false),
    ('vitamin_d_mcg', 'Vitamin D', 'mcg', false),
  ];
}

/// One nutrition-table amount: grams the usual way, other units whole when
/// they are whole ("0 mg", not "0.0 mg") and to one decimal when small.
String formatNutrientAmount(double? v, String unit) {
  if (v == null) return '—';
  if (unit == 'g') return formatGrams(v);
  final whole = v >= 10 || v == v.roundToDouble();
  return '${whole ? v.round() : v.toStringAsFixed(1)} $unit';
}

class ServingStepper extends StatelessWidget {
  const ServingStepper({
    super.key,
    required this.servings,
    required this.onMinus,
    required this.onPlus,
  });

  final double servings;
  final VoidCallback onMinus, onPlus;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    Widget btn(IconData icon, String label, VoidCallback onTap, bool enabled) =>
        Semantics(
          button: true,
          label: label,
          child: Material(
            color: c.raised,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: enabled ? onTap : null,
              child: SizedBox.square(
                dimension: 44,
                child: Icon(
                  icon,
                  color: enabled ? c.ink : c.inkFaint,
                  size: 22,
                ),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: Corners.mdAll,
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          btn(Icons.remove, 'Fewer servings', onMinus, servings > 0.5),
          Expanded(
            child: Text(
              formatServings(servings),
              key: const Key('servings'),
              textAlign: TextAlign.center,
              style: CcType.number.copyWith(fontSize: 18, color: c.ink),
            ),
          ),
          btn(Icons.add, 'More servings', onPlus, servings < 10),
        ],
      ),
    );
  }
}

class _NutrientRow extends StatelessWidget {
  const _NutrientRow(
    this.label,
    this.value, {
    this.indent = false,
    this.bold = false,
  });

  final String label, value;
  final bool indent, bold;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        indent ? Space.xxl : Space.lg,
        10,
        Space.lg,
        10,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: CcType.callout.copyWith(
                color: indent ? c.inkMuted : c.ink,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          Text(value, style: CcType.number.copyWith(color: c.ink)),
        ],
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: c.warning.withValues(alpha: 0.08),
        borderRadius: Corners.smAll,
      ),
      child: Row(
        children: [
          Diamond(color: c.warning, size: 10),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              text,
              style: CcType.callout.copyWith(
                color: c.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteButton extends ConsumerWidget {
  const _FavoriteButton({
    required this.item,
    required this.place,
    required this.on,
  });

  final MenuItem item;
  final LogPlace place;
  final bool on;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cc;
    return Semantics(
      button: true,
      toggled: on,
      label: on ? 'Remove from favorites' : 'Add to favorites',
      child: IconButton(
        onPressed: () {
          HapticFeedback.selectionClick();
          final repo = ref.read(favoritesRepositoryProvider);
          if (on) {
            repo.remove(item.id);
          } else {
            repo.add(
              Favorite(
                name: item.name,
                recipeId: item.id,
                location: place.location,
                source: place.source,
              ),
            );
          }
        },
        icon: Diamond(color: c.accent, size: 22, outline: !on),
      ),
    );
  }
}

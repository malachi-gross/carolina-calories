import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/dining.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/dietary.dart';
import '../log/log_actions.dart';
import 'item_sheet.dart';

/// A named group of items: a hall station or a chain menu category.
typedef MenuGroup = ({String name, List<MenuItem> items});

/// Items with at least this much protein pass the "High protein" filter.
const highProteinG = 20.0;

enum _Filter { mine, highProtein }

/// A menu you can act on: filter pills, tap for the item sheet, swipe a row
/// to log one serving (with Undo), long-press to build a plate.
class MenuBody extends ConsumerStatefulWidget {
  const MenuBody({
    super.key,
    required this.groups,
    required this.place,
    required this.targets,
    this.header = const [],
    this.emptyTitle = 'No menu posted',
    this.emptyBody = 'This spot is open but doesn’t publish its menu.',
  });

  final List<MenuGroup> groups;
  final LogPlace place;
  final LogTargets targets;

  /// Slivers above the filters (meal tabs, source notes).
  final List<Widget> header;
  final String emptyTitle, emptyBody;

  @override
  ConsumerState<MenuBody> createState() => _MenuBodyState();
}

class _MenuBodyState extends ConsumerState<MenuBody> {
  final _filters = <_Filter>{};
  final _diets = <Diet>{};

  /// Plate selection, keyed by group and item id (one dish can sit at two
  /// stations).
  final _plate = <String, (MenuItem, String)>{};
  bool get _building => _plate.isNotEmpty;

  @override
  void didUpdateWidget(MenuBody old) {
    super.didUpdateWidget(old);
    // Switching meals clears the plate: a lunch plate can't hold dinner.
    if (!identical(old.groups, widget.groups)) _plate.clear();
  }

  String _key(String group, MenuItem i) => '$group|${i.id}';

  bool _passes(MenuItem i, List<Diet> myDiets, List<Allergen> avoid) {
    if (_filters.contains(_Filter.mine)) {
      if (!myDiets.every((d) => d.satisfiedBy(i.tags))) return false;
      if (allergenHits(i.allergens, avoid).isNotEmpty) return false;
    }
    if (!_diets.every((d) => d.satisfiedBy(i.tags))) return false;
    if (_filters.contains(_Filter.highProtein) &&
        (i.proteinG ?? 0) < highProteinG) {
      return false;
    }
    return true;
  }

  void _toggle(String group, MenuItem item) {
    HapticFeedback.selectionClick();
    setState(() {
      final k = _key(group, item);
      if (_plate.remove(k) == null) _plate[k] = (item, group);
    });
  }

  Future<void> _logPlate({required bool planned}) async {
    final portions = [
      for (final (item, _) in _plate.values) (item: item, servings: 1.0),
    ];
    final ok = await logWithUndo(
      context,
      ref,
      portions,
      slot: planned ? widget.targets.planSlot! : widget.targets.logSlot,
      planned: planned,
      place: widget.place,
    );
    if (ok && mounted) setState(_plate.clear);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final prefs = ref.watch(prefsProvider);
    final favs = ref.watch(favoritesProvider).valueOrNull ?? const [];
    final favIds = {for (final f in favs) f.recipeId ?? f.id};
    final hasMine = prefs.diets.isNotEmpty || prefs.avoid.isNotEmpty;
    final allTags = {
      for (final g in widget.groups)
        for (final i in g.items) ...i.tags,
    };
    final dietPills = [
      for (final d in Diet.requirable)
        if (d.satisfiedBy(allTags) || _diets.contains(d)) d,
    ];
    final anyProtein = widget.groups.any(
      (g) => g.items.any((i) => (i.proteinG ?? 0) >= highProteinG),
    );

    final groups = [
      for (final g in widget.groups)
        (
          name: g.name,
          items: [
            for (final i in g.items)
              if (_passes(i, prefs.diets, prefs.avoid)) i,
          ],
        ),
    ].where((g) => g.items.isNotEmpty).toList();
    final filtering = _filters.isNotEmpty || _diets.isNotEmpty;
    final hasItems = widget.groups.any((g) => g.items.isNotEmpty);

    final pills = <Widget>[
      if (hasMine)
        FilterPill(
          label: 'My filters',
          selected: _filters.contains(_Filter.mine),
          onTap: () => setState(() {
            if (!_filters.remove(_Filter.mine)) _filters.add(_Filter.mine);
          }),
        ),
      if (anyProtein || _filters.contains(_Filter.highProtein))
        FilterPill(
          label: 'High protein',
          selected: _filters.contains(_Filter.highProtein),
          onTap: () => setState(() {
            if (!_filters.remove(_Filter.highProtein)) {
              _filters.add(_Filter.highProtein);
            }
          }),
        ),
      for (final d in dietPills)
        FilterPill(
          label: d.label,
          selected: _diets.contains(d),
          onTap: () => setState(() {
            if (!_diets.remove(d)) _diets.add(d);
          }),
        ),
    ];

    final list = CustomScrollView(
      slivers: [
        ...widget.header,
        if (hasItems && pills.isNotEmpty)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(
                  Space.lg,
                  Space.md,
                  Space.lg,
                  4,
                ),
                itemCount: pills.length,
                separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
                itemBuilder: (_, i) => pills[i],
              ),
            ),
          ),
        if (!hasItems)
          SliverToBoxAdapter(
            child: EmptyState(title: widget.emptyTitle, body: widget.emptyBody),
          )
        else if (groups.isEmpty && filtering)
          SliverToBoxAdapter(
            child: EmptyState(
              title: 'Nothing matches',
              body: 'No items here fit those filters.',
              action: TextButton(
                onPressed: () => setState(() {
                  _filters.clear();
                  _diets.clear();
                }),
                child: const Text('Clear filters'),
              ),
            ),
          ),
        if (hasItems && !_building)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.lg + 4,
                Space.sm,
                Space.lg,
                0,
              ),
              child: Text(
                'Swipe right to log a serving. Press and hold to build a plate.',
                style: CcType.caption.copyWith(color: c.inkFaint),
              ),
            ),
          ),
        for (final g in groups)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg),
            sliver: SliverList.list(
              children: [
                SectionLabel(
                  g.name,
                  bullet: true,
                  trailing:
                      '${g.items.length} ${g.items.length == 1 ? 'item' : 'items'}',
                ),
                CcCard(
                  children: [
                    for (final item in g.items)
                      _row(context, g.name, item, prefs, favIds),
                  ],
                ),
              ],
            ),
          ),
        SliverToBoxAdapter(
          child: SizedBox(height: _building ? 160 : Space.xxxl),
        ),
      ],
    );

    return Stack(
      children: [
        Positioned.fill(child: list),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedSwitcher(
            duration: Motion.medium,
            switchInCurve: Motion.standard,
            transitionBuilder: (child, a) => SlideTransition(
              position: Tween(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
            child: _building
                ? PlateBar(
                    key: const ValueKey('plate'),
                    items: [for (final (i, _) in _plate.values) i],
                    hideCalories: prefs.hideCalories,
                    planLabel: widget.targets.planSlot?.label,
                    onLog: () => _logPlate(planned: false),
                    onPlan: widget.targets.planSlot == null
                        ? null
                        : () => _logPlate(planned: true),
                    onClear: () => setState(_plate.clear),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    String group,
    MenuItem item,
    Prefs prefs,
    Set<String> favIds,
  ) {
    final c = context.cc;
    final hits = allergenHits(item.allergens, prefs.avoid);
    final selected = _plate.containsKey(_key(group, item));
    final row = ItemRow(
      name: item.name,
      calories: item.calories,
      proteinG: item.proteinG,
      tags: item.tags,
      allergenHits: hits,
      hideCalories: prefs.hideCalories,
      favorite: favIds.contains(item.id),
      selected: selected,
      onTap: _building
          ? () => _toggle(group, item)
          : () => showItemSheet(
              context,
              item: item,
              place: widget.place,
              targets: widget.targets,
              station: group,
            ),
      onLongPress: () => _toggle(group, item),
    );
    if (_building) return row;
    return Dismissible(
      key: ValueKey('swipe-${_key(group, item)}'),
      direction: DismissDirection.startToEnd,
      dismissThresholds: const {DismissDirection.startToEnd: 0.3},
      confirmDismiss: (_) async {
        await logWithUndo(
          context,
          ref,
          [(item: item, servings: 1)],
          slot: widget.targets.logSlot,
          planned: false,
          place: widget.place,
        );
        return false; // The row stays; the menu never jumps.
      },
      background: Container(
        color: c.accent,
        padding: const EdgeInsets.symmetric(horizontal: Space.xl),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            const Diamond(color: Colors.white, size: 14),
            const SizedBox(width: Space.sm),
            Text(
              'Log 1 serving',
              style: CcType.button.copyWith(color: Brand.nightGround),
            ),
          ],
        ),
      ),
      child: row,
    );
  }
}

/// The running totals bar while building a plate.
class PlateBar extends StatelessWidget {
  const PlateBar({
    super.key,
    required this.items,
    required this.hideCalories,
    required this.onLog,
    required this.onClear,
    this.onPlan,
    this.planLabel,
  });

  final List<MenuItem> items;
  final bool hideCalories;
  final VoidCallback onLog, onClear;
  final VoidCallback? onPlan;
  final String? planLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    double? sum(double? Function(MenuItem) f) {
      final vs = items.map(f).toList();
      return vs.any((v) => v == null)
          ? null
          : vs.fold<double>(0, (a, v) => a + v!);
    }

    final kcal = sum((i) => i.calories);
    final p = sum((i) => i.proteinG);
    final cb = sum((i) => i.carbsG);
    final f = sum((i) => i.fatG);
    return Material(
      color: c.surface,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Corners.lg)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            Space.md,
            Space.sm,
            Space.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Your plate · ${items.length} '
                      '${items.length == 1 ? 'item' : 'items'}',
                      style: CcType.title.copyWith(fontSize: 18, color: c.ink),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Clear plate',
                    onPressed: onClear,
                    icon: Icon(Icons.close, color: c.inkMuted),
                  ),
                ],
              ),
              MacroChips(
                calories: kcal,
                proteinG: p,
                carbsG: cb,
                fatG: f,
                hideCalories: hideCalories,
              ),
              const SizedBox(height: Space.md),
              Padding(
                padding: const EdgeInsets.only(right: Space.md),
                child: Row(
                  children: [
                    if (onPlan != null) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onPlan,
                          child: Text('Plan for $planLabel'),
                        ),
                      ),
                      const SizedBox(width: Space.md),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: onLog,
                        child: const Text('Log all'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

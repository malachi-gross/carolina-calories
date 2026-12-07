import 'package:flutter/foundation.dart';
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
import '../../domain/picks/smart_picks.dart';
import '../../domain/picks/station_badges.dart';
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
    this.groupNoun = 'station',
    this.emptyTitle = 'No menu posted',
    this.emptyBody = 'This spot is open but doesn’t publish its menu.',
  });

  final List<MenuGroup> groups;
  final LogPlace place;
  final LogTargets targets;

  /// Slivers above the filters (meal tabs, source notes).
  final List<Widget> header;

  /// What a group is called in "6 stations": "station", "section".
  final String groupNoun;
  final String emptyTitle, emptyBody;

  @override
  ConsumerState<MenuBody> createState() => _MenuBodyState();
}

class _MenuBodyState extends ConsumerState<MenuBody> {
  final _filters = <_Filter>{};
  final _diets = <Diet>{};

  /// Stations opened or closed by hand (or by Expand all) since the meal or
  /// the filters last changed. Everything else follows the default: open
  /// while filtering, otherwise open only where a favorite is served.
  final _manual = <String, bool>{};

  /// Plate selection, keyed by group and item id (one dish can sit at two
  /// stations).
  final _plate = <String, (MenuItem, String)>{};
  bool get _building => _plate.isNotEmpty;

  @override
  void didUpdateWidget(MenuBody old) {
    super.didUpdateWidget(old);
    // Switching meals clears the plate: a lunch plate can't hold dinner.
    // Compared by station, not identity: the list is rebuilt whenever the
    // screen is (the clock ticking, a log landing), and that mustn't close
    // what the person opened or empty their plate.
    if (!listEquals(_names(old.groups), _names(widget.groups))) {
      _plate.clear();
      _manual.clear();
    }
  }

  static List<String> _names(List<MenuGroup> gs) => [
    for (final g in gs) g.name,
  ];

  String _key(String group, MenuItem i) => '$group|${i.id}';

  /// Changes the filters; stations then reopen to show every match.
  void _filter(VoidCallback change) => setState(() {
    change();
    _manual.clear();
  });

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
    final favNames = {for (final f in favs) nameKey(f.name)};
    bool isFav(MenuItem i) =>
        favIds.contains(i.id) || favNames.contains(nameKey(i.name));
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
    bool isOpen(MenuGroup g) =>
        _manual[g.name] ?? (filtering || g.items.any(isFav));
    final allOpen = groups.isNotEmpty && groups.every(isOpen);
    final hasItems = widget.groups.any((g) => g.items.isNotEmpty);

    final pills = <Widget>[
      if (hasMine)
        FilterPill(
          label: 'My filters',
          selected: _filters.contains(_Filter.mine),
          onTap: () => _filter(() {
            if (!_filters.remove(_Filter.mine)) _filters.add(_Filter.mine);
          }),
        ),
      if (anyProtein || _filters.contains(_Filter.highProtein))
        FilterPill(
          label: 'High protein',
          selected: _filters.contains(_Filter.highProtein),
          onTap: () => _filter(() {
            if (!_filters.remove(_Filter.highProtein)) {
              _filters.add(_Filter.highProtein);
            }
          }),
        ),
      for (final d in dietPills)
        FilterPill(
          label: d.label,
          selected: _diets.contains(d),
          onTap: () => _filter(() {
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
                onPressed: () => _filter(() {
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
        if (groups.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.lg + 4, 0, Space.sm, 0),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${groups.length} ${widget.groupNoun}'
                      '${groups.length == 1 ? '' : 's'}',
                      style: CcType.caption.copyWith(color: c.inkMuted),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      for (final g in groups) {
                        _manual[g.name] = !allOpen;
                      }
                    }),
                    child: Text(allOpen ? 'Collapse all' : 'Expand all'),
                  ),
                ],
              ),
            ),
          ),
        for (final g in groups)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.sm),
            sliver: SliverToBoxAdapter(
              child: CcCard(
                children: [
                  CollapsibleSection(
                    key: ValueKey('group-${g.name}'),
                    title: g.name,
                    trailing:
                        '${g.items.length} ${g.items.length == 1 ? 'item' : 'items'}',
                    expanded: isOpen(g),
                    onToggle: () {
                      HapticFeedback.selectionClick();
                      setState(() => _manual[g.name] = !isOpen(g));
                    },
                    badges: [
                      for (final b in stationBadges(
                        [for (final i in g.items) _candidate(i, g.name)],
                        favoriteIds: favIds,
                        favoriteNames: favNames,
                        diets: prefs.diets,
                        avoid: prefs.avoid,
                        emphasis: prefs.leanings,
                      ))
                        (label: b.label, tone: _tone(b.kind)),
                    ],
                    children: [
                      for (final item in g.items)
                        _row(context, g.name, item, prefs, isFav),
                    ],
                  ),
                ],
              ),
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
            duration: Motion.of(context, Motion.medium),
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

  static PickCandidate _candidate(MenuItem i, String station) => PickCandidate(
    id: i.id,
    name: i.name,
    location: '',
    station: station,
    calories: i.calories,
    proteinG: i.proteinG,
    carbsG: i.carbsG,
    fatG: i.fatG,
    tags: i.tags,
    allergens: i.allergens,
  );

  static BadgeTone _tone(StationBadgeKind k) => switch (k) {
    StationBadgeKind.favorite => BadgeTone.favorite,
    StationBadgeKind.diet => BadgeTone.diet,
    StationBadgeKind.picks => BadgeTone.plain,
  };

  Widget _row(
    BuildContext context,
    String group,
    MenuItem item,
    Prefs prefs,
    bool Function(MenuItem) isFav,
  ) {
    final c = context.cc;
    final hits = allergenHits(item.allergens, prefs.avoid);
    final selected = _plate.containsKey(_key(group, item));
    final row = Builder(
      builder: (rowContext) => ItemRow(
        name: item.name,
        calories: item.calories,
        proteinG: item.proteinG,
        tags: item.tags,
        allergenHits: hits,
        hideCalories: prefs.hideCalories,
        favorite: isFav(item),
        selected: selected,
        onTap: _building
            ? () => _toggle(group, item)
            : () => showItemSheet(
                context,
                item: item,
                place: widget.place,
                targets: widget.targets,
                station: group,
                origin: rowContext,
              ),
        onLongPress: () => _toggle(group, item),
      ),
    );
    if (_building) return row;
    return SwipeAction(
      dismissKey: ValueKey('swipe-${_key(group, item)}'),
      label: 'Log 1 serving',
      diamond: true,
      color: c.accent,
      onColor: Brand.nightGround,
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

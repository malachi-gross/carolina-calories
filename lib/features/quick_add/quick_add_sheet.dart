import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../data/models/dining.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/meals.dart';
import '../../domain/time/day_key.dart';
import '../dining/chain_screen.dart';
import '../dining/dining_providers.dart';
import '../dining/item_sheet.dart';
import '../log/log_actions.dart';
import 'custom_food_screen.dart';
import 'quick_add_data.dart';
import 'quick_add_widgets.dart';
import 'scan_screen.dart';

/// The diamond "+" sheet: search everything, scan, enter a custom food, or
/// log a recent or favorite food in one tap.
Future<void> showQuickAdd(BuildContext context) {
  // A lingering "Logged…" bar would sit under the sheet.
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  return showModalBottomSheet<void>(
    context: context,
    // Above the tab bar, not inside the shell.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const QuickAddSheet(),
  );
}

enum _Mode { home, search, chains }

class QuickAddSheet extends ConsumerStatefulWidget {
  const QuickAddSheet({super.key});

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  /// The meal picked on the chip; until then, the meal for the time.
  MealSlot? _chosen;
  MealSlot get _slot =>
      _chosen ??
      MealSlot.at(ref.read(nowProvider).valueOrNull ?? DateTime.now());
  _Mode _mode = _Mode.home;
  final _query = TextEditingController();
  String? _prefix;
  Timer? _debounce;
  SearchScope _scope = SearchScope.all;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onQuery(String q) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _prefix = indexPrefix(queryWords(q)));
    });
  }

  DayKey get _day => ref.read(todayProvider).valueOrNull ?? DayKey.today();

  MealSlot? get _defaultPlan =>
      nextSlotAfter(ref.read(nowProvider).valueOrNull ?? DateTime.now());

  /// Opens the item sheet over this one; closes this one if it logged.
  Future<void> _open(
    MenuItem item,
    LogPlace place, {
    Recipe? recipe,
    String? station,
    MealSlot? planSlot,
  }) async {
    final nav = Navigator.of(context);
    final logged = await showItemSheet(
      context,
      item: item,
      place: place,
      targets: LogTargets(logSlot: _slot, planSlot: planSlot ?? _defaultPlan),
      station: station,
      recipe: recipe,
    );
    if (logged == true && mounted) nav.pop();
  }

  /// One-tap logging: the sheet closes so the "Logged" bar and its Undo
  /// are in view.
  void _quick(Future<bool> Function() log) {
    final nav = Navigator.of(context);
    final done = log();
    nav.pop();
    unawaited(done);
  }

  Future<void> _push(Widget screen) async {
    final nav = Navigator.of(context);
    final logged = await nav.push<bool>(
      MaterialPageRoute(builder: (_) => screen),
    );
    if (logged == true && mounted) nav.pop();
  }

  void _openOnToday(OnToday t) => _open(
    t.item,
    t.place,
    station: t.station,
    planSlot: t.onNow ? null : MealSlot.fromName(t.meal.name),
  );

  void _openChain(ChainItem c) => _open(
    c.item,
    LogPlace(
      location: c.menu.location,
      locationName: c.menu.locationName,
      source: 'static',
    ),
  );

  void _openCustom(CustomFood f) => _open(
    customItem(f),
    const LogPlace(location: '', locationName: 'My food', source: 'custom'),
    recipe: customRecipe(f),
  );

  void _openRecipe(Recipe r, {String? where}) => _open(
    recipeItem(r),
    LogPlace(location: '', locationName: where ?? 'Not on today'),
    recipe: r,
  );

  @override
  Widget build(BuildContext context) {
    ref.watch(nowProvider);
    final height = MediaQuery.sizeOf(context).height * 0.88;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: SizedBox(
        height: height - inset * 0.25,
        child: switch (_mode) {
          _Mode.home => _home(context),
          _Mode.search => _search(context),
          _Mode.chains => _chains(context),
        },
      ),
    );
  }

  // ---- Home ----------------------------------------------------------------

  Widget _home(BuildContext context) {
    final c = context.cc;
    final prefs = ref.watch(prefsProvider);
    final recent = ref.watch(recentFoodsProvider).valueOrNull ?? const [];
    final favs = ref.watch(favoriteFoodsProvider);
    final names = ref.watch(placeNamesProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Space.gutter,
        0,
        Space.gutter,
        Space.xxl,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: CapScale(
                max: CapScale.headline,
                child: Semantics(
                  header: true,
                  child: Text(
                    'Add food',
                    style: CcType.headline.copyWith(color: c.ink),
                  ),
                ),
              ),
            ),
            MealChip(
              slot: _slot,
              onChanged: (s) => setState(() => _chosen = s),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        _SearchLink(onTap: () => setState(() => _mode = _Mode.search)),
        const SizedBox(height: Space.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Tile(
                key: const Key('tile-scan'),
                icon: Icons.photo_camera_outlined,
                label: 'Scan a meal',
                strong: true,
                onTap: () => _push(ScanScreen(slot: _slot)),
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: _Tile(
                key: const Key('tile-custom'),
                icon: Icons.edit_outlined,
                label: 'Custom food',
                onTap: () => _push(CustomFoodScreen(slot: _slot)),
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: _Tile(
                key: const Key('tile-chains'),
                icon: Icons.storefront_outlined,
                label: 'Chains',
                onTap: () => setState(() => _mode = _Mode.chains),
              ),
            ),
          ],
        ),
        SectionLabel(
          'Recent',
          trailing: recent.isEmpty ? null : 'Tap + to log it again',
        ),
        if (recent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Foods you log show up here, ready to log again in one tap.',
              style: CcType.callout.copyWith(color: c.inkMuted),
            ),
          )
        else
          CcCard(
            children: [
              for (final f in recent)
                QuickRow(
                  key: Key('recent-${f.key}'),
                  name: f.last.name,
                  meta: _recentMeta(f, names),
                  calories: f.last.calories * f.usualServings,
                  proteinG: _times(
                    f.last.nutrients['protein_g'],
                    f.usualServings,
                  ),
                  hideCalories: prefs.hideCalories,
                  addLabel: f.usualServings == 1
                      ? 'Log ${f.last.name} to ${_slot.label}'
                      : 'Log ${formatServings(f.usualServings)} of '
                            '${f.last.name} to ${_slot.label}',
                  onTap: () => _open(
                    entryItem(f.last),
                    LogPlace(
                      location: f.last.location ?? '',
                      locationName: _placeOf(f.last, names),
                      source: f.last.source ?? 'quick',
                    ),
                    recipe: entryRecipe(f.last),
                  ),
                  onAdd: () => _quick(
                    () => logEntriesWithUndo(context, ref, [
                      f.again(slot: _slot, day: _day),
                    ]),
                  ),
                ),
            ],
          ),
        if (favs.isNotEmpty) ...[
          const SectionLabel('Favorites'),
          CcCard(
            children: [
              for (final f in favs) _favoriteRow(f, prefs.hideCalories),
            ],
          ),
        ],
      ],
    );
  }

  static double? _times(double? v, double by) => v == null ? null : v * by;

  String _placeOf(Entry e, Map<String, String> names) => switch (e.source) {
    'custom' => 'My food',
    'ai' => 'Photo estimate',
    _ => names[e.location] ?? '',
  };

  String _recentMeta(RecentFood f, Map<String, String> names) {
    final where = _placeOf(f.last, names);
    final how = f.usualServings != 1
        ? 'usually ${formatServings(f.usualServings)}'
        : f.count > 1
        ? 'logged ${f.count} times'
        : f.last.servingSize;
    return [if (where.isNotEmpty) where, ?how].join(' · ');
  }

  Widget _favoriteRow(FavoriteFood f, bool hideCalories) {
    final c = context.cc;
    final t = f.today;
    final ch = f.chain;
    final item = t?.item ?? ch?.item;
    return QuickRow(
      key: Key('fav-${f.id}'),
      name: f.favorite.name,
      meta: t != null
          ? 'On at ${t.when}'
          : ch != null
          ? ch.menu.locationName
          : 'Not on today',
      metaColor: t != null ? c.open : null,
      calories: item?.calories,
      proteinG: item?.proteinG,
      hideCalories: hideCalories,
      addLabel: 'Log ${f.favorite.name} to ${_slot.label}',
      onTap: () async {
        if (t != null) return _openOnToday(t);
        if (ch != null) return _openChain(ch);
        // Not served today: show its recipe so it can still be logged.
        final id = f.id;
        final r = await ref
            .read(recipeProvider(id).future)
            .catchError((_) => null);
        if (!mounted) return;
        if (r == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Couldn’t load that dish right now.')),
          );
          return;
        }
        _openRecipe(r);
      },
      onAdd: t != null
          ? () => _quick(
              () => logWithUndo(
                context,
                ref,
                [(item: t.item, servings: 1)],
                slot: _slot,
                planned: false,
                place: t.place,
              ),
            )
          : ch != null
          ? () => _quick(
              () => logWithUndo(
                context,
                ref,
                [(item: ch.item, servings: 1)],
                slot: _slot,
                planned: false,
                place: LogPlace(
                  location: ch.menu.location,
                  locationName: ch.menu.locationName,
                  source: 'static',
                ),
              ),
            )
          : null,
    );
  }

  // ---- Search --------------------------------------------------------------

  Widget _search(BuildContext context) {
    final c = context.cc;
    final prefs = ref.watch(prefsProvider);
    final prefix = _prefix;
    final results = searchFoods(
      _query.text,
      scope: _scope,
      today: ref.watch(todaysItemsProvider),
      mine: ref.watch(customFoodsProvider).valueOrNull ?? const [],
      chains: ref.watch(chainItemsProvider),
      recipes: prefix == null ? null : ref.watch(recipeSearchProvider(prefix)),
    );
    final typed = queryWords(_query.text).isNotEmpty;

    Widget section(String title, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title),
        CcCard(children: rows),
      ],
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.gutter, 0, Space.md, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('quick-search-field'),
                  controller: _query,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQuery,
                  decoration: InputDecoration(
                    hintText: 'Search halls, chains and your foods',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.cancel),
                            onPressed: () {
                              _query.clear();
                              _onQuery('');
                            },
                          ),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _mode = _Mode.home;
                  _query.clear();
                  _prefix = null;
                }),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.sm),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            children: [
              for (final (s, label) in const [
                (SearchScope.all, 'All'),
                (SearchScope.halls, 'Halls'),
                (SearchScope.chains, 'Chains'),
                (SearchScope.mine, 'My foods'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Center(
                    child: FilterPill(
                      label: label,
                      selected: _scope == s,
                      onTap: () => setState(() => _scope = s),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              Space.gutter,
              0,
              Space.gutter,
              Space.xxl,
            ),
            children: [
              if (results.onToday.isNotEmpty)
                section('On today', [
                  for (final t in results.onToday)
                    QuickRow(
                      name: t.item.name,
                      meta: t.when,
                      metaColor: t.onNow ? c.open : null,
                      calories: t.item.calories,
                      proteinG: t.item.proteinG,
                      hideCalories: prefs.hideCalories,
                      addLabel: '',
                      onTap: () => _openOnToday(t),
                    ),
                ]),
              if (results.mine.isNotEmpty || results.chains.isNotEmpty)
                section(
                  _scope == SearchScope.chains
                      ? 'Chains'
                      : _scope == SearchScope.mine
                      ? 'My foods'
                      : 'My foods & chains',
                  [
                    for (final f in results.mine)
                      QuickRow(
                        name: f.name,
                        meta: ['My food', ?f.servingSize].join(' · '),
                        calories: f.calories,
                        proteinG: f.nutrients['protein_g'],
                        hideCalories: prefs.hideCalories,
                        addLabel: '',
                        onTap: () => _openCustom(f),
                      ),
                    for (final ch in results.chains)
                      QuickRow(
                        name: ch.item.name,
                        meta:
                            NutritionTrust.of(ch.menu) ==
                                NutritionTrust.official
                            ? ch.menu.locationName
                            : '${ch.menu.locationName} · '
                                  '${NutritionTrust.of(ch.menu).label(ch.menu).split(' ').first}',
                        calories: ch.item.calories,
                        proteinG: ch.item.proteinG,
                        hideCalories: prefs.hideCalories,
                        addLabel: '',
                        onTap: () => _openChain(ch),
                      ),
                  ],
                ),
              if (results.notToday.isNotEmpty)
                section('Not on today', [
                  for (final r in results.notToday)
                    QuickRow(
                      name: r.name,
                      meta: 'Not on today’s menus',
                      calories: r.calories,
                      proteinG: r.nutrients['protein_g'],
                      hideCalories: prefs.hideCalories,
                      addLabel: '',
                      onTap: () => _openRecipe(r),
                    ),
                ]),
              if (results.notTodayLoading)
                const Padding(
                  padding: EdgeInsets.all(Space.lg),
                  child: Center(child: DiamondLoader()),
                ),
              if (typed && results.isEmpty && !results.notTodayLoading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.lg),
                  child: Text(
                    'Nothing matches “${_query.text.trim()}”.',
                    style: CcType.callout.copyWith(color: c.inkMuted),
                  ),
                ),
              if (typed) ...[
                const SizedBox(height: Space.lg),
                _NotHere(
                  onScan: () => _push(ScanScreen(slot: _slot)),
                  onCustom: () => _push(
                    CustomFoodScreen(
                      slot: _slot,
                      initialName: _query.text.trim(),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ---- Chains ----------------------------------------------------------------

  Widget _chains(BuildContext context) {
    final c = context.cc;
    final menus = ref.watch(staticMenusProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.gutter, Space.xxl),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back),
              onPressed: () => setState(() => _mode = _Mode.home),
            ),
            Text('Chains', style: CcType.title.copyWith(color: c.ink)),
          ],
        ),
        const SizedBox(height: Space.sm),
        Padding(
          padding: const EdgeInsets.only(left: Space.sm),
          child: menus.when(
            loading: () => const Center(child: DiamondLoader()),
            error: (e, _) => LoadError(
              what: 'chain menus',
              error: e,
              onRetry: () => ref.invalidate(staticMenusProvider),
            ),
            data: (ms) => CcCard(
              children: [
                for (final m in ms)
                  ListTile(
                    key: Key('chain-${m.location}'),
                    minTileHeight: 56,
                    title: Text(
                      m.locationName,
                      style: CcType.subtitle.copyWith(color: c.ink),
                    ),
                    subtitle: Text(
                      NutritionTrust.of(m).label(m),
                      style: CcType.caption.copyWith(color: c.inkMuted),
                    ),
                    trailing: Icon(Icons.chevron_right, color: c.inkMuted),
                    onTap: () {
                      final router = GoRouter.of(context);
                      Navigator.of(context).pop();
                      router.go(Routes.chain(m.location));
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Looks like a search field; opens search.
class _SearchLink extends StatelessWidget {
  const _SearchLink({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Semantics(
      button: true,
      label: 'Search halls, chains and your foods',
      excludeSemantics: true,
      child: Material(
        key: const Key('quick-search'),
        color: c.raised,
        borderRadius: Corners.mdAll,
        child: InkWell(
          borderRadius: Corners.mdAll,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(Icons.search, color: c.ink),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(
                    'Search halls, chains and your foods',
                    style: CcType.callout.copyWith(color: c.inkMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.strong = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Navy fill for the main tile (Scan).
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final fg = strong ? c.heroInk : c.ink;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: strong ? c.heroGround : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Corners.mdAll,
          side: strong ? BorderSide.none : BorderSide(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 92),
            padding: const EdgeInsets.all(Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: strong ? c.accent : fg, size: 26),
                const SizedBox(height: Space.md),
                Text(
                  label,
                  style: CcType.subtitle.copyWith(fontSize: 15, color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotHere extends StatelessWidget {
  const _NotHere({required this.onScan, required this.onCustom});
  final VoidCallback onScan;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return CcCard(
      dashed: true,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, Space.sm, Space.sm, Space.sm),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Space.sm,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Not here? ',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    const TextSpan(text: 'Scan it or enter it yourself.'),
                  ],
                ),
                style: CcType.callout.copyWith(color: c.ink),
              ),
              TextButton(onPressed: onScan, child: const Text('Scan')),
              TextButton(onPressed: onCustom, child: const Text('Custom')),
            ],
          ),
        ),
      ],
    );
  }
}

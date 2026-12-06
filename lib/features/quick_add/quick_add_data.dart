import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/dining.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components/format.dart';
import '../../domain/food/meals.dart';
import '../../domain/time/day_key.dart';
import '../dining/dining_providers.dart';
import '../log/log_actions.dart';

// ---- Recent ------------------------------------------------------------------

/// A food the person has eaten lately, ready to log again in one tap.
class RecentFood {
  const RecentFood({
    required this.last,
    required this.count,
    required this.usualServings,
  });

  /// The latest entry: its per-serving nutrition is what gets logged.
  final Entry last;

  /// Times eaten in the window.
  final int count;

  /// The serving count used most often (the latest wins a tie).
  final double usualServings;

  String get key => foodKey(last);

  /// A fresh entry for [slot] today, eaten unless [planned].
  Entry again({
    required MealSlot slot,
    required DayKey day,
    bool planned = false,
  }) => last.copyWith(
    id: '',
    date: day.id,
    meal: slot.label,
    servings: usualServings,
    planned: planned,
    loggedAt: null,
  );
}

/// One food across entries: the recipe when there is one, else its name.
String foodKey(Entry e) => e.recipeId ?? 'name:${e.name.trim().toLowerCase()}';

/// Foods eaten in [entries], most recent first. Planned entries don't count.
List<RecentFood> recentFoods(Iterable<Entry> entries, {int limit = 5}) {
  final groups = <String, List<Entry>>{};
  for (final e in entries) {
    if (e.planned) continue;
    (groups[foodKey(e)] ??= []).add(e);
  }
  DateTime at(Entry e) =>
      e.loggedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  final foods = [
    for (final g in groups.values)
      () {
        g.sort((a, b) => at(b).compareTo(at(a)));
        final tally = <double, int>{};
        for (final e in g) {
          tally[e.servings] = (tally[e.servings] ?? 0) + 1;
        }
        var usual = g.first.servings;
        for (final MapEntry(:key, :value) in tally.entries) {
          if (value > tally[usual]!) usual = key;
        }
        return RecentFood(last: g.first, count: g.length, usualServings: usual);
      }(),
  ]..sort((a, b) => at(b.last).compareTo(at(a.last)));
  return foods.take(limit).toList();
}

/// The last 30 days of eating, as foods to log again.
final recentFoodsProvider = StreamProvider<List<RecentFood>>((ref) {
  if (ref.watch(uidProvider) == null) return Stream.value(const []);
  final day = ref.watch(todayProvider).valueOrNull ?? DayKey.today();
  return ref
      .watch(entriesRepositoryProvider)
      .watchRange(day.addDays(-30), day)
      .map(recentFoods);
});

// ---- Places ----------------------------------------------------------------

/// Display names for location slugs (halls and chains).
final placeNamesProvider = Provider<Map<String, String>>((ref) {
  final halls = ref.watch(hallsProvider).valueOrNull ?? const [];
  final chains = ref.watch(staticMenusProvider).valueOrNull ?? const [];
  return {
    for (final c in chains) c.location: c.locationName,
    for (final h in halls) h.slug: h.name,
  };
});

// ---- On today ----------------------------------------------------------------

/// A dish on a hall menu later today (or now).
class OnToday {
  const OnToday({
    required this.item,
    required this.hall,
    required this.meal,
    required this.onNow,
    this.station,
  });

  final MenuItem item;
  final HallSummary hall;
  final Meal meal;
  final bool onNow;
  final String? station;

  LogPlace get place => LogPlace(location: hall.slug, locationName: hall.name);

  /// "Chase · now", "Chase · Dinner at 5:00".
  String get when {
    final start = meal.startsAt;
    if (onNow || start == null) return '${hall.name} · now';
    return '${hall.name} · ${meal.name} at ${formatClock(CampusTime.local(start), withPeriod: false)}';
  }
}

/// Every dish still to come today, by recipe id. A dish served in several
/// places or meals keeps the soonest: on now first, then the next to start.
Map<String, OnToday> todaysItems(List<HallSummary> halls, DateTime now) {
  final out = <String, OnToday>{};
  for (final h in halls) {
    final menu = h.menu;
    if (menu == null || menu.closed) continue;
    for (final meal in menu.meals) {
      final end = meal.endsAt;
      if (end != null && !end.isAfter(now)) continue;
      final onNow = meal.isOnAt(now);
      for (final st in meal.stations) {
        for (final item in st.items) {
          final seen = out[item.id];
          final better =
              seen == null ||
              (onNow && !seen.onNow) ||
              (!seen.onNow &&
                  !onNow &&
                  meal.startsAt != null &&
                  seen.meal.startsAt != null &&
                  meal.startsAt!.isBefore(seen.meal.startsAt!));
          if (better) {
            out[item.id] = OnToday(
              item: item,
              hall: h,
              meal: meal,
              onNow: onNow,
              station: st.name,
            );
          }
        }
      }
    }
  }
  return out;
}

final todaysItemsProvider = Provider<Map<String, OnToday>>((ref) {
  final halls = ref.watch(hallsProvider).valueOrNull ?? const [];
  final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
  return todaysItems(halls, now);
});

/// A chain's dish, with its menu.
typedef ChainItem = ({MenuItem item, StaticMenu menu});

final chainItemsProvider = Provider<List<ChainItem>>((ref) {
  final menus = ref.watch(staticMenusProvider).valueOrNull ?? const [];
  return [
    for (final m in menus)
      for (final s in m.sections)
        for (final i in s.items) (item: i, menu: m),
  ];
});

// ---- My foods ------------------------------------------------------------------

final customFoodsProvider = StreamProvider<List<CustomFood>>((ref) {
  if (ref.watch(uidProvider) == null) return Stream.value(const []);
  return ref
      .watch(customFoodsRepositoryProvider)
      .watch()
      .map((fs) => fs..sort((a, b) => a.name.compareTo(b.name)));
});

/// A custom food as the item sheet shows it.
MenuItem customItem(CustomFood f) => MenuItem(
  id: 'custom:${f.id}',
  name: f.name,
  calories: f.calories,
  proteinG: f.nutrients['protein_g'],
  carbsG: f.nutrients['carbs_g'],
  fatG: f.nutrients['fat_g'],
  servingSize: f.servingSize,
);

/// Its full nutrition, so the sheet and the log skip `recipes/`.
Recipe customRecipe(CustomFood f) => Recipe(
  id: 'custom:${f.id}',
  name: f.name,
  source: 'custom',
  calories: f.calories,
  nutrients: f.nutrients,
  servingSize: f.servingSize,
);

/// A past entry as the item sheet shows it (Recent rows).
MenuItem entryItem(Entry e) => MenuItem(
  id: e.recipeId ?? 'entry:${e.id}',
  name: e.name,
  calories: e.calories,
  proteinG: e.nutrients['protein_g'],
  carbsG: e.nutrients['carbs_g'],
  fatG: e.nutrients['fat_g'],
  servingSize: e.servingSize,
);

Recipe entryRecipe(Entry e) => Recipe(
  id: e.recipeId ?? 'entry:${e.id}',
  name: e.name,
  calories: e.calories,
  nutrients: e.nutrients,
  servingSize: e.servingSize,
);

/// A recipe as a menu row (favorites and dishes not on today).
MenuItem recipeItem(Recipe r) => MenuItem(
  id: r.id,
  name: r.name,
  calories: r.calories,
  proteinG: r.nutrients['protein_g'],
  carbsG: r.nutrients['carbs_g'],
  fatG: r.nutrients['fat_g'],
  servingSize: r.servingSize,
  allergens: r.allergens,
  tags: r.tags,
);

// ---- Favorites ---------------------------------------------------------------

/// A favorite, with where it can be had today.
class FavoriteFood {
  const FavoriteFood({required this.favorite, this.today, this.chain});
  final Favorite favorite;
  final OnToday? today;
  final ChainItem? chain;

  String get id => favorite.recipeId ?? favorite.id;
  bool get available => today != null || chain != null;
}

final favoriteFoodsProvider = Provider<List<FavoriteFood>>((ref) {
  final favs = ref.watch(favoritesProvider).valueOrNull ?? const [];
  final today = ref.watch(todaysItemsProvider);
  final chains = {for (final c in ref.watch(chainItemsProvider)) c.item.id: c};
  final out = [
    for (final f in favs)
      FavoriteFood(
        favorite: f,
        today: today[f.recipeId ?? f.id],
        chain: chains[f.recipeId ?? f.id],
      ),
  ];
  // What can be had today comes first.
  out.sort((a, b) {
    if (a.available != b.available) return a.available ? -1 : 1;
    return a.favorite.name.compareTo(b.favorite.name);
  });
  return out;
});

// ---- Search ------------------------------------------------------------------

final _word = RegExp('[a-z0-9]+');

List<String> queryWords(String q) =>
    _word.allMatches(q.toLowerCase()).map((m) => m.group(0)!).toList();

/// True when every query word starts a word of [name] ("chick sand" finds
/// "Grilled Chicken Sandwich").
bool matchesQuery(String name, List<String> words) {
  if (words.isEmpty) return false;
  final have = queryWords(name);
  return words.every((w) => have.any((h) => h.startsWith(w)));
}

/// The word to ask Firestore for: the longest, cut to the 15 characters the
/// search index stores. Null when no word reaches the index's 2.
String? indexPrefix(List<String> words) {
  final usable = words.where((w) => w.length >= 2).toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  if (usable.isEmpty) return null;
  final w = usable.first;
  return w.length > 15 ? w.substring(0, 15) : w;
}

final recipeSearchProvider = FutureProvider.autoDispose
    .family<List<Recipe>, String>(
      (ref, prefix) =>
          ref.watch(diningRepositoryProvider).search(prefix, limit: 40),
    );

enum SearchScope { all, halls, chains, mine }

class SearchResults {
  const SearchResults({
    this.onToday = const [],
    this.mine = const [],
    this.chains = const [],
    this.notToday = const [],
    this.notTodayLoading = false,
  });

  final List<OnToday> onToday;
  final List<CustomFood> mine;
  final List<ChainItem> chains;
  final List<Recipe> notToday;
  final bool notTodayLoading;

  bool get isEmpty =>
      onToday.isEmpty && mine.isEmpty && chains.isEmpty && notToday.isEmpty;
}

/// Everything matching [query] in [scope]: today's hall menus, the
/// person's own foods, chain menus, and other hall dishes from the recipe
/// index.
SearchResults searchFoods(
  String query, {
  required SearchScope scope,
  required Map<String, OnToday> today,
  required List<CustomFood> mine,
  required List<ChainItem> chains,
  required AsyncValue<List<Recipe>>? recipes,
}) {
  final words = queryWords(query);
  if (words.isEmpty) return const SearchResults();
  bool want(SearchScope s) => scope == SearchScope.all || scope == s;

  final onToday = !want(SearchScope.halls)
      ? <OnToday>[]
      : (today.values.where((t) => matchesQuery(t.item.name, words)).toList()
          ..sort((a, b) {
            if (a.onNow != b.onNow) return a.onNow ? -1 : 1;
            return a.item.name.compareTo(b.item.name);
          }));
  final seenNames = {for (final t in onToday) t.item.name.toLowerCase()};
  final notToday = <Recipe>[];
  if (want(SearchScope.halls)) {
    for (final r in recipes?.valueOrNull ?? const <Recipe>[]) {
      if (r.source == 'static' || today.containsKey(r.id)) continue;
      if (!matchesQuery(r.name, words)) continue;
      if (seenNames.add(r.name.toLowerCase())) notToday.add(r);
    }
    notToday.sort((a, b) => a.name.compareTo(b.name));
  }

  return SearchResults(
    onToday: onToday.take(20).toList(),
    mine: want(SearchScope.mine)
        ? [
            for (final f in mine)
              if (matchesQuery(f.name, words)) f,
          ]
        : const [],
    chains: want(SearchScope.chains)
        ? [
            for (final c in chains)
              if (matchesQuery(c.item.name, words)) c,
          ].take(20).toList()
        : const [],
    notToday: notToday.take(15).toList(),
    notTodayLoading: want(SearchScope.halls) && (recipes?.isLoading ?? false),
  );
}

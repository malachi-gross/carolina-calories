import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/dining.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../domain/dining/hours.dart';
import '../../domain/dining/places.dart';
import '../../domain/food/meals.dart';
import '../../domain/picks/smart_picks.dart';
import '../../domain/time/day_key.dart';

final hoursProvider = StreamProvider.family<HoursDay?, DayKey>(
  (ref, day) => ref.watch(diningRepositoryProvider).watchHours(day),
);

/// Whether today's dining data is only what's saved on the phone. Starts
/// false so a normal launch never flashes an offline notice.
final diningOfflineProvider = StreamProvider.family<bool, DayKey>(
  (ref, day) => ref.watch(diningRepositoryProvider).watchHoursFromCache(day),
);

final menusProvider = StreamProvider.family<List<Menu>, DayKey>(
  (ref, day) => ref.watch(diningRepositoryProvider).watchMenus(day),
);

final menuProvider = StreamProvider.family<Menu?, (String, DayKey)>(
  (ref, key) => ref.watch(diningRepositoryProvider).watchMenu(key.$1, key.$2),
);

/// A place to eat as the Dining tab shows it: a dining hall, café or chain.
class HallSummary {
  const HallSummary({
    required this.slug,
    required this.name,
    required this.state,
    this.menu,
    this.venue = '',
    this.shortName,
    this.chain,
    this.hoursKnown = true,
  });

  final String slug;

  /// Unique across campus ("Mediterranean Deli · The Beach Cafe" when two
  /// buildings have one), for places shown outside their building.
  final String name;

  /// The plain name ("Mediterranean Deli"), for rows inside the building.
  final String? shortName;
  final HallState state;
  final Menu? menu;

  /// The building as the dining site writes it ("Chase Hall",
  /// "Brinkhous-Bullitt Building: The Beach Cafe").
  final String venue;

  /// A chain's fixed menu (Subway, Chick-fil-A…); same every day.
  final StaticMenu? chain;

  /// False when the hours page doesn't list the place today.
  final bool hoursKnown;

  String get rowName => shortName ?? name;

  /// Whether tapping opens a menu.
  bool get hasMenu => chain != null || (menu != null && !menu!.closed);

  /// "Dinner until 8:00", or "No hours posted today" for a chain the hours
  /// page leaves out.
  String get detail => hoursKnown ? state.detail : 'No hours posted today';

  HallSummary copyWith({String? name, StaticMenu? chain}) => HallSummary(
    slug: slug,
    name: name ?? this.name,
    state: state,
    menu: menu,
    venue: venue,
    shortName: shortName,
    chain: chain ?? this.chain,
    hoursKnown: hoursKnown,
  );

  /// The meal on now, else the next one, else the last one.
  Meal? mealAt(DateTime now) {
    final meals = menu?.meals ?? const [];
    if (meals.isEmpty) return null;
    for (final m in meals) {
      if (m.isOnAt(now)) return m;
    }
    for (final m in meals) {
      if (m.startsAt != null && m.startsAt!.isAfter(now)) return m;
    }
    return meals.last;
  }

  /// Stations in the meal that's on ("Brunch until 3:00 · 19 stations"),
  /// or the most any meal has when the hours name a period the menu doesn't
  /// ("Open until 3:00").
  int? get stationCount {
    final meals = menu?.meals ?? const <Meal>[];
    final on = state.current?.name;
    final match = meals.where((m) => m.name == on);
    final n = match.isNotEmpty
        ? match.first.stations.length
        : meals.fold<int>(
            0,
            (a, m) => a > m.stations.length ? a : m.stations.length,
          );
    return n == 0 ? null : n;
  }
}

/// "The Beach Cafe" from "Brinkhous-Bullitt Building: The Beach Cafe".
/// Footnotes the dining site appends ("Off-Campus *Flex payments only…")
/// are dropped: a header names a place, it doesn't carry fine print.
String buildingName(String venue) {
  var v = venue.contains(':') ? venue.split(':').last : venue;
  final star = v.indexOf('*');
  if (star >= 0) v = v.substring(0, star);
  v = v.trim();
  return v.isEmpty ? 'Around campus' : v;
}

/// A building and the places inside it.
class Building {
  const Building(this.name, this.places);
  final String name;

  /// Sorted open first, then by name.
  final List<HallSummary> places;

  /// The best status inside: a building is "open" if anything in it is.
  HallStatus get status => places
      .map((p) => p.state.status)
      .reduce((a, b) => a.index <= b.index ? a : b);

  int get openCount => places.where((p) => p.state.status.index <= 1).length;

  /// Nothing open right now: opening later today, or done for the day.
  bool get closedNow => status.index >= HallStatus.later.index;

  /// A closed building's one-line note: "Opens 5:00 pm" (its earliest
  /// opening later today), "Closed for the day", or "No hours posted today".
  String get closedNote {
    final opens = [
      for (final p in places)
        if (p.state.status == HallStatus.later) ?p.state.next?.startsAt,
    ]..sort();
    if (opens.isNotEmpty) return 'Opens ${clock(opens.first, period: true)}';
    if (places.every((p) => !p.hoursKnown)) return 'No hours posted today';
    return 'Closed for the day';
  }
}

/// Places grouped by building. Buildings with something open come first,
/// then ones opening later, then closed; ties go alphabetically.
List<Building> groupByBuilding(List<HallSummary> places) {
  final by = <String, List<HallSummary>>{};
  for (final p in places) {
    by.putIfAbsent(buildingName(p.venue), () => []).add(p);
  }
  int byStatus(HallSummary a, HallSummary b) {
    final s = a.state.status.index.compareTo(b.state.status.index);
    return s != 0 ? s : a.rowName.compareTo(b.rowName);
  }

  final out = [
    for (final e in by.entries) Building(e.key, e.value..sort(byStatus)),
  ];
  out.sort((a, b) {
    final s = a.status.index.compareTo(b.status.index);
    return s != 0 ? s : a.name.compareTo(b.name);
  });
  return out;
}

List<OpenPeriod> _periods(HoursLocation? h, Menu? m) {
  final fromHours = [
    for (final p in h?.periods ?? const <Period>[])
      if (p.startsAt != null && p.endsAt != null)
        OpenPeriod(p.name, p.startsAt!, p.endsAt!),
  ];
  if (fromHours.isNotEmpty) return fromHours;
  return [
    for (final meal in m?.meals ?? const <Meal>[])
      if (meal.startsAt != null && meal.endsAt != null)
        OpenPeriod(meal.name, meal.startsAt!, meal.endsAt!),
  ];
}

/// Places for [day], merged from hours, menus and the chains' fixed menus,
/// sorted by status then name. A chain gets its hours from the hours page
/// (the backend matches its row by building and name); one the page leaves
/// out today is shown closed, with "No hours posted today".
List<HallSummary> buildHalls(
  HoursDay? hours,
  List<Menu> menus,
  DateTime now, {
  List<StaticMenu> chains = const [],
}) {
  final bySlug = {for (final m in menus) m.location: m};
  final out = <String, HallSummary>{};
  for (final h in hours?.locations ?? const <HoursLocation>[]) {
    final slug = h.slug;
    if (slug == null) continue;
    final menu = bySlug[slug];
    final name = menu?.locationName.isNotEmpty == true
        ? menu!.locationName
        : h.name;
    out[slug] = HallSummary(
      slug: slug,
      name: name,
      shortName: name,
      venue: h.venue.isNotEmpty ? h.venue : menu?.venue ?? '',
      state: hallState(_periods(h, menu), now),
      menu: menu,
    );
  }
  for (final m in menus) {
    final name = m.locationName.isEmpty ? m.location : m.locationName;
    out.putIfAbsent(
      m.location,
      () => HallSummary(
        slug: m.location,
        name: name,
        shortName: name,
        venue: m.venue,
        state: hallState(_periods(null, m), now),
        menu: m,
      ),
    );
  }
  for (final c in chains) {
    final known = out[c.location];
    if (known != null) {
      out[c.location] = known.copyWith(chain: c);
    } else {
      final name = c.locationName.isEmpty ? c.location : c.locationName;
      out[c.location] = HallSummary(
        slug: c.location,
        name: name,
        shortName: name,
        venue: c.venue,
        state: const HallState(HallStatus.closed),
        chain: c,
        hoursKnown: false,
      );
    }
  }
  // Two places can share a name (Mediterranean Deli in Lenoir and at the
  // Beach Cafe); outside their building they carry its name too.
  final counts = <String, int>{};
  for (final h in out.values) {
    counts[h.name] = (counts[h.name] ?? 0) + 1;
  }
  for (final e in out.entries.toList()) {
    final venue = e.value.venue;
    if ((counts[e.value.name] ?? 0) > 1 && venue.isNotEmpty) {
      out[e.key] = e.value.copyWith(
        name: '${e.value.name} · ${buildingName(venue)}',
      );
    }
  }
  final list = out.values.toList()
    ..sort((a, b) {
      final s = a.state.status.index.compareTo(b.state.status.index);
      return s != 0 ? s : a.name.compareTo(b.name);
    });
  return list;
}

final hallsProvider = Provider<AsyncValue<List<HallSummary>>>((ref) {
  final day = ref.watch(todayProvider).valueOrNull ?? DayKey.today();
  final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
  final hours = ref.watch(hoursProvider(day));
  final menus = ref.watch(menusProvider(day));
  // Chains change rarely and are cached; never hold the list for them.
  final chains = ref.watch(staticMenusProvider).valueOrNull ?? const [];
  if (hours.hasError) return AsyncError(hours.error!, hours.stackTrace!);
  if (menus.hasError) return AsyncError(menus.error!, menus.stackTrace!);
  if (!hours.hasValue || !menus.hasValue) return const AsyncLoading();
  return AsyncData(buildHalls(hours.value, menus.value!, now, chains: chains));
});

/// The Dining list: places grouped into their buildings.
final buildingsProvider = Provider<AsyncValue<List<Building>>>(
  (ref) => ref.watch(hallsProvider).whenData(groupByBuilding),
);

final staticMenusProvider = StreamProvider<List<StaticMenu>>(
  (ref) => ref
      .watch(diningRepositoryProvider)
      .watchStaticMenus()
      .map(
        (ms) => ms..sort((a, b) => a.locationName.compareTo(b.locationName)),
      ),
);

/// The meal picks are for: the first open hall's current meal, else the
/// clock.
MealSlot picksSlot(List<HallSummary> halls, DateTime now) {
  for (final h in halls) {
    if (h.state.status.index > 1) continue;
    final name = h.state.current?.name;
    if (name != null && name.toLowerCase() != 'open') {
      return slotForLogging(name, now);
    }
  }
  return MealSlot.at(now);
}

/// Calories left for [slot]: today's target minus what's been eaten, shared
/// among the meals still to come. Null when there's no calorie target or
/// calories are hidden (picks then rank by protein and balance).
double? picksBudget({
  required UserProfile? profile,
  required List<Entry> today,
  required MealSlot slot,
}) {
  final goal = profile?.goals?.calories;
  if (goal == null || goal <= 0 || (profile?.prefs.hideCalories ?? false)) {
    return null;
  }
  final eaten = today.where((e) => !e.planned).toList();
  final kcal = eaten.fold<double>(0, (a, e) => a + e.totalCalories);
  return mealBudget(
    remainingKcal: goal - kcal,
    meal: slot,
    alreadyEaten: {for (final e in eaten) MealSlot.fromName(e.meal)},
  );
}

/// What a pick card's diamonds are measured against: a typical meal for
/// this person (their targets × the meal's share).
final picksReferenceProvider = Provider<MealReference>((ref) {
  final halls = ref.watch(hallsProvider).valueOrNull ?? const [];
  final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
  final goals = ref.watch(profileProvider).valueOrNull?.goals;
  return MealReference.of(
    picksSlot(halls, now),
    kcal: goals?.calories,
    proteinG: goals?.proteinG,
    carbsG: goals?.carbsG,
    fatG: goals?.fatG,
  );
});

/// Picks across halls that are open (or open later) for their current
/// meal, fitted to what's left of today's budget.
final picksProvider = Provider<SmartPicks>((ref) {
  final halls = ref.watch(hallsProvider).valueOrNull ?? const [];
  final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
  final prefs = ref.watch(prefsProvider);
  final profile = ref.watch(profileProvider).valueOrNull;
  final today = ref.watch(todayEntriesProvider).valueOrNull ?? const [];
  final favs = ref.watch(favoritesProvider).valueOrNull ?? const [];
  final recent = ref.watch(recentRecipeIdsProvider).valueOrNull ?? const {};
  final candidates = <PickCandidate>[];
  for (final h in halls) {
    if (h.state.status == HallStatus.closed) continue;
    final meal = h.mealAt(now);
    if (meal == null) continue;
    for (final s in meal.stations) {
      for (final i in s.items) {
        candidates.add(
          PickCandidate(
            id: i.id,
            name: i.name,
            location: h.slug,
            locationName: h.name,
            station: s.name,
            calories: i.calories,
            proteinG: i.proteinG,
            carbsG: i.carbsG,
            fatG: i.fatG,
            tags: i.tags,
            allergens: i.allergens,
          ),
        );
      }
    }
  }
  return smartPicks(
    candidates,
    PickProfile(
      diets: prefs.diets,
      avoid: prefs.avoid,
      emphasis: prefs.leanings,
      hideCalories: prefs.hideCalories,
      favoriteIds: {for (final f in favs) f.recipeId ?? f.id},
      favoriteNames: {for (final f in favs) nameKey(f.name)},
      recentIds: recent,
    ),
    mealBudgetKcal: picksBudget(
      profile: profile,
      today: today,
      slot: picksSlot(halls, now),
    ),
  );
});

/// The "You're at …" pin: which dining building the person is standing in,
/// once they've turned it on. Read when the app starts and each time it comes
/// back to the foreground, never on a timer. The position is matched against
/// [campusPlaces] here and dropped; it never leaves the phone.
final hereProvider = StreamProvider<HereState>((ref) {
  if (!ref.watch(prefsProvider.select((p) => p.locationHints))) {
    return Stream.value(const HereState.off());
  }
  final location = ref.watch(locationServiceProvider);
  final controller = StreamController<HereState>();
  // A check asked for mid-check (say, a resume as a permission prompt
  // closes) runs once more after it, so a stale answer never sticks.
  var checking = false;
  var again = false;
  Future<void> check() async {
    if (checking) {
      again = true;
      return;
    }
    checking = true;
    try {
      do {
        again = false;
        final access = await location.access();
        final fix = access == LocationAccess.granted
            ? await location.current()
            : null;
        if (controller.isClosed) return;
        controller.add(resolveHere(enabled: true, access: access, fix: fix));
      } while (again);
    } finally {
      checking = false;
    }
  }

  controller.add(const HereState.checking());
  unawaited(check());
  final lifecycle = AppLifecycleListener(onResume: () => unawaited(check()));
  ref.onDispose(() {
    lifecycle.dispose();
    controller.close();
  });
  return controller.stream;
});

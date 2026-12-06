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

final menusProvider = StreamProvider.family<List<Menu>, DayKey>(
  (ref, day) => ref.watch(diningRepositoryProvider).watchMenus(day),
);

final menuProvider = StreamProvider.family<Menu?, (String, DayKey)>(
  (ref, key) => ref.watch(diningRepositoryProvider).watchMenu(key.$1, key.$2),
);

/// A hall as the Dining tab shows it.
class HallSummary {
  const HallSummary({
    required this.slug,
    required this.name,
    required this.state,
    this.menu,
  });

  final String slug;
  final String name;
  final HallState state;
  final Menu? menu;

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

  int? get stationCount {
    final n = menu?.meals.fold<int>(
      0,
      (a, m) => a > m.stations.length ? a : m.stations.length,
    );
    return (n == null || n == 0) ? null : n;
  }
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

/// Halls for [day], merged from hours and menus, sorted by status then name.
List<HallSummary> buildHalls(HoursDay? hours, List<Menu> menus, DateTime now) {
  final bySlug = {for (final m in menus) m.location: m};
  final out = <String, HallSummary>{};
  for (final h in hours?.locations ?? const <HoursLocation>[]) {
    final slug = h.slug;
    if (slug == null) continue;
    final menu = bySlug[slug];
    out[slug] = HallSummary(
      slug: slug,
      name: menu?.locationName.isNotEmpty == true ? menu!.locationName : h.name,
      state: hallState(_periods(h, menu), now),
      menu: menu,
    );
  }
  for (final m in menus) {
    out.putIfAbsent(
      m.location,
      () => HallSummary(
        slug: m.location,
        name: m.locationName.isEmpty ? m.location : m.locationName,
        state: hallState(_periods(null, m), now),
        menu: m,
      ),
    );
  }
  // Two places can share a name (Mediterranean Deli in Lenoir and at the
  // Beach Cafe); add the venue so they're distinguishable.
  final counts = <String, int>{};
  for (final h in out.values) {
    counts[h.name] = (counts[h.name] ?? 0) + 1;
  }
  final venues = {
    for (final h in hours?.locations ?? const <HoursLocation>[])
      if (h.slug != null) h.slug!: h.venue,
    for (final m in menus) m.location: m.venue,
  };
  for (final e in out.entries.toList()) {
    final venue = venues[e.key] ?? '';
    if ((counts[e.value.name] ?? 0) > 1 && venue.isNotEmpty) {
      final short = venue.contains(':') ? venue.split(':').last.trim() : venue;
      out[e.key] = HallSummary(
        slug: e.value.slug,
        name: '${e.value.name} · $short',
        state: e.value.state,
        menu: e.value.menu,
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
  if (hours.hasError) return AsyncError(hours.error!, hours.stackTrace!);
  if (menus.hasError) return AsyncError(menus.error!, menus.stackTrace!);
  if (!hours.hasValue || !menus.hasValue) return const AsyncLoading();
  return AsyncData(buildHalls(hours.value, menus.value!, now));
});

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

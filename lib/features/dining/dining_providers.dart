import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/dining.dart';
import '../../data/providers.dart';
import '../../domain/dining/hours.dart';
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

/// Picks across halls that are open (or open later) for their current meal.
/// Budget-aware ranking arrives with goals; until then it ranks by protein
/// and balance.
final picksProvider = Provider<SmartPicks>((ref) {
  final halls = ref.watch(hallsProvider).valueOrNull ?? const [];
  final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
  final prefs = ref.watch(prefsProvider);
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
    ),
  );
});

import 'dart:math' as math;

import '../food/dietary.dart';

/// A menu item that could be picked.
class PickCandidate {
  const PickCandidate({
    required this.id,
    required this.name,
    required this.location,
    required this.station,
    this.locationName,
    this.calories,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.tags = const [],
    this.allergens = const [],
  });

  final String id;
  final String name;
  final String location;
  final String? locationName;
  final String station;
  final double? calories, proteinG, carbsG, fatG;
  final List<String> tags;
  final List<String> allergens;

  /// Calories, or estimated from macros when only those are known.
  double? get energy {
    if (calories != null) return calories;
    if (proteinG == null || carbsG == null || fatG == null) return null;
    return proteinG! * 4 + carbsG! * 4 + fatG! * 9;
  }
}

class PickProfile {
  const PickProfile({
    this.diets = const [],
    this.avoid = const [],
    this.hideCalories = false,
    this.favoriteIds = const {},
    this.favoriteNames = const {},
    this.recentIds = const {},
    this.emphasis = const [],
  });

  final List<Diet> diets;

  /// What to lean toward (more protein, lower fat...). Soft: it re-ranks,
  /// it never filters.
  final List<Emphasis> emphasis;
  final List<Allergen> avoid;
  final bool hideCalories;

  /// Recipe ids and normalized names (see [nameKey]) the person favorited.
  final Set<String> favoriteIds;
  final Set<String> favoriteNames;

  /// Recipe ids eaten in the last two days.
  final Set<String> recentIds;
}

class ScoredPick {
  const ScoredPick(this.item, this.score, {this.favorite = false});
  final PickCandidate item;
  final double score;
  final bool favorite;
}

class Plate {
  const Plate(this.items, this.score);
  final List<PickCandidate> items;
  final double score;

  String get location => items.first.location;
  double get calories => items.fold(0, (a, i) => a + (i.energy ?? 0));
  double get proteinG => items.fold(0, (a, i) => a + (i.proteinG ?? 0));
  double get carbsG => items.fold(0, (a, i) => a + (i.carbsG ?? 0));
  double get fatG => items.fold(0, (a, i) => a + (i.fatG ?? 0));
}

class SmartPicks {
  const SmartPicks({required this.items, required this.plates});
  static const none = SmartPicks(items: [], plates: []);
  final List<ScoredPick> items;
  final List<Plate> plates;
}

/// Same normalization as functions/users/favorites.py `name_key`, so
/// favorites match across days when recipe ids change.
String nameKey(String name) {
  final stripped = name.replaceAll(RegExp('[™®©\'’]'), '').toLowerCase();
  return RegExp('[a-z0-9]+').allMatches(stripped).map((m) => m[0]).join(' ');
}

/// Items smaller than this are condiments and sides of sauce, not picks.
const minPickKcal = 40.0;

/// Plate target when there is no calorie budget (calories hidden, no goal).
const defaultPlateKcal = 650.0;

/// Smart picks for one meal.
///
/// 1. Hard filter: required diets, avoided allergens, condiment-sized items.
/// 2. Score: fit to the meal budget, protein density, favorites up, things
///    eaten in the last two days down. With calories hidden (or no budget)
///    fit is replaced by macro balance.
/// 3. Plates: greedy 2–3 items from different stations in one hall, landing
///    within ±10% of the budget.
SmartPicks smartPicks(
  List<PickCandidate> candidates,
  PickProfile profile, {
  double? mealBudgetKcal,
  int maxItems = 8,
  int maxPlates = 3,
}) {
  final budget = (mealBudgetKcal != null && mealBudgetKcal > 0)
      ? mealBudgetKcal
      : null;
  // No goal yet still means "a normal meal", so fit against a typical plate
  // rather than letting a 90-kcal side win on protein density.
  final fitTarget = budget ?? defaultPlateKcal;
  final useFit = !profile.hideCalories;

  final eligible = candidates.where((c) {
    if (!profile.diets.every((d) => d.satisfiedBy(c.tags))) return false;
    if (allergenHits(c.allergens, profile.avoid).isNotEmpty) return false;
    final e = c.energy;
    if (e == null && c.proteinG == null) return false;
    if (e != null && e < minPickKcal) return false;
    return true;
  }).toList();

  final scored = <ScoredPick>[];
  final seenNames = <String>{};
  for (final c in eligible) {
    final fav =
        profile.favoriteIds.contains(c.id) ||
        profile.favoriteNames.contains(nameKey(c.name));
    final s = scoreItem(
      c,
      budget: useFit ? fitTarget : null,
      favorite: fav,
      recent: profile.recentIds.contains(c.id),
      emphasis: profile.emphasis,
    );
    scored.add(ScoredPick(c, s, favorite: fav));
  }
  scored.sort((a, b) {
    final d = b.score.compareTo(a.score);
    return d != 0 ? d : a.item.id.compareTo(b.item.id);
  });

  // The same dish shows up at several halls; list it once.
  final items = <ScoredPick>[];
  for (final p in scored) {
    if (items.length >= maxItems) break;
    if (seenNames.add(nameKey(p.item.name))) items.add(p);
  }

  final plates = _plates(scored, target: fitTarget, maxPlates: maxPlates);
  return SmartPicks(items: items, plates: plates);
}

/// Score in roughly 0..1.3. Exposed for tests.
double scoreItem(
  PickCandidate c, {
  required double? budget,
  bool favorite = false,
  bool recent = false,
  List<Emphasis> emphasis = const [],
}) {
  final e = c.energy;
  final p = c.proteinG;

  // Share of energy from protein; 40% or more scores full.
  final density = (e != null && e > 0 && p != null)
      ? math.min(1.0, (p * 4 / e) / 0.40)
      : 0.0;

  double score;
  if (budget != null) {
    // A single item is best around 45% of the meal's budget (the main of a
    // plate); a bell curve so nothing falls off a cliff.
    final fit = e == null
        ? 0.3
        : math.exp(-math.pow((e / budget - 0.45) / 0.30, 2));
    score = 0.50 * fit + 0.35 * density;
    if (e != null && e > budget * 1.15) score *= 0.4;
  } else {
    // Calories hidden: protein and balance, with a nudge toward meal-sized
    // items so condiment-scale sides don't lead.
    final size = e == null ? 0.5 : math.min(1.0, e / 300);
    score = 0.50 * density + 0.30 * _balance(c) + 0.20 * size;
  }
  score += emphasisBonus(c, emphasis);
  if (favorite) score += 0.25;
  if (recent) score -= 0.30;
  return score;
}

/// Up to [emphasisWeight] per emphasis the item suits. Items whose macros
/// aren't posted get nothing: no guessing them into or out of a lean.
double emphasisBonus(PickCandidate c, List<Emphasis> emphasis) {
  var bonus = 0.0;
  for (final x in emphasis) {
    bonus += emphasisWeight * emphasisCredit(c, x);
  }
  return bonus;
}

/// How well [c] suits [x], from 0 to 1. A macro that isn't posted earns 0.
double emphasisCredit(PickCandidate c, Emphasis x) {
  final e = c.energy;
  if (e == null || e <= 0) return 0;
  double share(double? grams, double kcalPerG) =>
      grams == null ? double.nan : grams * kcalPerG / e;
  double clamp01(double v) => v.isNaN ? 0 : v.clamp(0.0, 1.0);
  return switch (x) {
    // 40% of energy from protein or more earns it all.
    Emphasis.protein => clamp01(share(c.proteinG, 4) / 0.40),
    // Fat-free earns it all, 35% of energy from fat or more nothing.
    Emphasis.lowFat => clamp01(1 - share(c.fatG, 9) / 0.35),
    // Carb-free earns it all, 40% of energy from carbs nothing.
    Emphasis.lowCarb => clamp01(1 - share(c.carbsG, 4) / 0.40),
    // 60% of energy from carbs or more earns it all.
    Emphasis.highCarb => clamp01(share(c.carbsG, 4) / 0.60),
  };
}

/// Most an emphasis adds to a score: about a favorite's boost, so a strong
/// lean reorders picks without overruling fit to the budget.
const emphasisWeight = 0.20;

/// 1 when energy splits near 30/45/25 protein/carbs/fat.
double _balance(PickCandidate c) {
  final p = c.proteinG, cb = c.carbsG, f = c.fatG;
  if (p == null || cb == null || f == null) return 0.3;
  final total = p * 4 + cb * 4 + f * 9;
  if (total <= 0) return 0;
  final d =
      (p * 4 / total - 0.30).abs() +
      (cb * 4 / total - 0.45).abs() +
      (f * 9 / total - 0.25).abs();
  return math.max(0, 1 - d / 1.2);
}

List<Plate> _plates(
  List<ScoredPick> ranked, {
  required double target,
  required int maxPlates,
}) {
  final withEnergy = ranked.where((s) => s.item.energy != null).toList();
  final plates = <Plate>[];
  final usedAnchors = <String>{};
  final perLocation = <String, int>{};

  // First pass: one plate per hall. Second pass: fill up from any hall.
  for (final perHall in [1, maxPlates]) {
    for (final anchor in withEnergy) {
      if (plates.length >= maxPlates) break;
      final a = anchor.item;
      // Anchors are mains: real protein, not over the budget alone.
      if ((a.proteinG ?? 0) < 15 || a.energy! > target * 1.1) continue;
      if (usedAnchors.contains(nameKey(a.name))) continue;
      if ((perLocation[a.location] ?? 0) >= perHall) continue;

      final plate = _buildPlate(anchor, withEnergy, target);
      if (plate != null) {
        plates.add(plate);
        usedAnchors.add(nameKey(a.name));
        perLocation[a.location] = (perLocation[a.location] ?? 0) + 1;
      }
    }
  }
  plates.sort((x, y) => y.score.compareTo(x.score));
  return plates;
}

Plate? _buildPlate(ScoredPick anchor, List<ScoredPick> pool, double target) {
  final a = anchor.item;
  final plate = [a];
  var total = a.energy!;
  var score = anchor.score;
  while (plate.length < 3 && total < target * 0.9) {
    ScoredPick? best;
    var bestValue = double.negativeInfinity;
    for (final s in pool) {
      final c = s.item;
      if (c.location != a.location) continue;
      if (plate.any((x) => x.station == c.station || x.id == c.id)) continue;
      final next = total + c.energy!;
      if (next > target * 1.1) continue;
      // Prefer whatever closes the gap, then the better-scored item.
      final value = 1 - (target - next).abs() / target + 0.5 * s.score;
      if (value > bestValue) {
        bestValue = value;
        best = s;
      }
    }
    if (best == null) break;
    plate.add(best.item);
    total += best.item.energy!;
    score += best.score;
  }
  if (plate.length < 2 || (total - target).abs() > target * 0.10) return null;
  return Plate(plate, score / plate.length);
}

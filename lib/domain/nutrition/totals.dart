/// Totals over entries. Mirrors functions/users/days.py: nutrients are per
/// serving and multiplied by servings; a nutrient an entry doesn't report is
/// unknown, so the total is listed in [Totals.partial] ("at least"), never
/// silently zero.
library;

abstract interface class NutritionSource {
  double get servings;

  /// Per serving.
  double get calories;

  /// Per serving. A missing key means unknown.
  Map<String, double> get nutrients;
}

class Totals {
  const Totals({
    required this.calories,
    required this.nutrients,
    required this.partial,
    required this.count,
  });

  static const empty = Totals(
    calories: 0,
    nutrients: {},
    partial: {},
    count: 0,
  );

  final double calories;
  final Map<String, double> nutrients;

  /// Keys some entries didn't report: their totals are lower bounds.
  final Set<String> partial;
  final int count;

  /// The total for [key]. Nothing eaten is a known zero; a missing value among eaten items is
  /// unknown (null, shown as "—").
  double? operator [](String key) => nutrients[key] ?? (count == 0 ? 0 : null);

  double? get proteinG => this['protein_g'];
  double? get carbsG => this['carbs_g'];
  double? get fatG => this['fat_g'];

  bool isPartial(String key) => partial.contains(key);
}

Totals sumTotals(Iterable<NutritionSource> items) {
  var calories = 0.0;
  var count = 0;
  final sums = <String, double>{};
  final seen = <String, int>{};
  for (final e in items) {
    count++;
    calories += e.calories * e.servings;
    e.nutrients.forEach((k, v) {
      sums[k] = (sums[k] ?? 0) + v * e.servings;
      seen[k] = (seen[k] ?? 0) + 1;
    });
  }
  return Totals(
    calories: calories,
    nutrients: sums,
    partial: {
      for (final e in seen.entries)
        if (e.value < count) e.key,
    },
    count: count,
  );
}

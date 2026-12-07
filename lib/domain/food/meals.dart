import '../time/day_key.dart';

/// The four slots the Today log is grouped by. Hall meal names map onto them.
enum MealSlot {
  breakfast('Breakfast', 0.25),
  lunch('Lunch', 0.35),
  dinner('Dinner', 0.35),
  snack('Snack', 0.05);

  const MealSlot(this.label, this.share);
  final String label;

  /// Default share of the day's calories.
  final double share;

  /// Maps a hall meal ("Continental", "Late Lunch", "Brunch"…) or a stored
  /// entry meal to a slot.
  static MealSlot fromName(String name) {
    final n = name.toLowerCase();
    if (n.contains('breakfast') || n.contains('continental')) return breakfast;
    if (n.contains('brunch') || n.contains('lunch')) return lunch;
    if (n.contains('dinner') || n.contains('supper')) return dinner;
    return snack;
  }

  /// The slot for a moment in campus time: before 10:30 breakfast, before
  /// 4:00 pm lunch, before 9:00 pm dinner, otherwise snack.
  static MealSlot at(DateTime instant) {
    final t = CampusTime.local(instant);
    final m = t.hour * 60 + t.minute;
    if (m < 10 * 60 + 30) return breakfast;
    if (m < 16 * 60) return lunch;
    if (m < 21 * 60) return dinner;
    return snack;
  }
}

/// Calories for [meal] out of what's left today, shared among the meals not
/// eaten yet in proportion to their default shares.
double mealBudget({
  required double remainingKcal,
  required MealSlot meal,
  Set<MealSlot> alreadyEaten = const {},
}) {
  if (remainingKcal <= 0) return 0;
  final open = MealSlot.values
      .where((s) => s == meal || !alreadyEaten.contains(s))
      // Earlier meals that were skipped don't keep a claim on the budget.
      .where((s) => s.index >= meal.index || s == MealSlot.snack)
      .toList();
  final total = open.fold<double>(0, (a, s) => a + s.share);
  return remainingKcal * meal.share / total;
}

/// The slot to log into right now. A hall's current meal wins ("Late Lunch"
/// at 4:30 is still lunch); a café's generic "Open" falls back to the clock.
MealSlot slotForLogging(String? hallMeal, DateTime now) {
  if (hallMeal != null) {
    final s = MealSlot.fromName(hallMeal);
    if (s != MealSlot.snack || hallMeal.toLowerCase().contains('snack')) {
      return s;
    }
  }
  return MealSlot.at(now);
}

/// The next main meal after [now] today, for "Plan for Dinner" at places
/// with no meal schedule (chains). Null after dinner.
MealSlot? nextSlotAfter(DateTime now) => switch (MealSlot.at(now)) {
  MealSlot.breakfast => MealSlot.lunch,
  MealSlot.lunch => MealSlot.dinner,
  _ => null,
};

/// What one meal looks like for this person: their daily targets times the
/// meal's share of the day. Pick cards fill their diamonds against it, so
/// "half a diamond" means half a typical lunch *for you*. A target that
/// isn't set falls back to a 2,000-calorie day (the Daily Value basis).
class MealReference {
  const MealReference({
    required this.slot,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.personal,
  });

  /// The meal it describes; late-night snacks are measured as a full meal,
  /// since a hall visit is a meal whatever the hour.
  final MealSlot slot;
  final double kcal, proteinG, carbsG, fatG;

  /// True when it comes from the person's own calorie target.
  final bool personal;

  /// The Daily Value reference day.
  static const defaultDay = (kcal: 2000.0, p: 100.0, c: 275.0, f: 78.0);

  /// Share of the day this meal takes.
  double get share => slot.share;

  factory MealReference.of(
    MealSlot slot, {
    double? kcal,
    double? proteinG,
    double? carbsG,
    double? fatG,
  }) {
    final s = slot == MealSlot.snack ? MealSlot.lunch : slot;
    double pick(double? goal, double fallback) =>
        (goal != null && goal > 0 ? goal : fallback) * s.share;
    const d = defaultDay;
    return MealReference(
      slot: s,
      kcal: pick(kcal, d.kcal),
      proteinG: pick(proteinG, d.p),
      carbsG: pick(carbsG, d.c),
      fatG: pick(fatG, d.f),
      personal: kcal != null && kcal > 0,
    );
  }

  /// "Diamonds fill against a typical lunch for you: 35% of your daily
  /// targets." Says what the meter on a pick card is measured against.
  String caption({required bool hideCalories}) {
    final pct = '${(share * 100).round()}%';
    final meal = slot.label.toLowerCase();
    if (personal) {
      return 'Diamonds fill against a typical $meal for you: $pct of your '
          'daily targets.';
    }
    return hideCalories
        ? 'Diamonds fill against a typical $meal: $pct of standard daily '
              'values.'
        : 'Diamonds fill against a typical $meal: $pct of a 2,000-calorie '
              'day. Set a goal in Me to make it yours.';
  }
}

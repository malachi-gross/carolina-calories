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

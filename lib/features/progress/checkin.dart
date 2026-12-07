import '../../data/models/user.dart';
import '../../domain/nutrition/adaptive.dart';
import '../../domain/nutrition/goals.dart';
import '../../domain/time/day_key.dart';
import '../log/day_data.dart';

/// Smaller moves than this aren't worth asking about.
const checkInMinChange = 50;

/// Ask at most once a week after an update.
const checkInInterval = Duration(days: 7);

/// What the weekly check-in card shows.
sealed class CheckInState {
  const CheckInState();
}

/// Not enough data yet; [loggedDays] and [weighIns] count the current window.
class CheckInWaiting extends CheckInState {
  const CheckInWaiting({required this.loggedDays, required this.weighIns});
  final int loggedDays, weighIns;
}

/// A new maintenance estimate worth offering, with the targets it implies.
class CheckInDue extends CheckInState {
  const CheckInDue({
    required this.estimate,
    required this.current,
    required this.goals,
  });
  final AdaptiveEstimate estimate;
  final int current;
  final GoalResult goals;
}

/// Up to date (or nothing to suggest).
class CheckInQuiet extends CheckInState {
  const CheckInQuiet();
}

/// The goal inputs stored on the profile, at [weightKg]. Null when the
/// person never entered body stats (browsing only).
GoalInput? goalInputFor(UserProfile p, double weightKg, {double? maintenance}) {
  final h = p.heightCm, b = p.birthYear, g = p.goals;
  if (h == null || b == null || g == null) return null;
  return GoalInput(
    weightKg: weightKg,
    heightCm: h,
    birthYear: b,
    sex: p.sexValue,
    activity: p.activity,
    mode: g.goalMode,
    rateKgPerWeek: g.rateKgPerWeek ?? 0,
    maintenanceOverride: maintenance,
  );
}

CheckInState checkInFor(
  UserProfile? profile,
  History history, {
  required DateTime now,
}) {
  if (profile == null) return const CheckInQuiet();
  final latest = history.latestWeight;
  final previous = profile.tdee?.estimate;
  // Today is still in progress; only completed days say what maintenance is.
  final intake = {
    for (final e in history.intakeByDay.entries)
      if (e.key.isBefore(history.end)) e.key: e.value,
  };
  final result = estimateMaintenance(
    intakeByDay: intake,
    weighIns: history.weighIns,
    end: history.end,
    previous: profile.tdee?.source == 'adaptive' ? previous : null,
  );
  final value = result.value;
  if (value == null) {
    final start = history.end.addDays(-(adaptiveWindowDays - 1));
    bool inWindow(DayKey d) => !d.isBefore(start) && !d.isAfter(history.end);
    return CheckInWaiting(
      loggedDays: intake.entries
          .where((e) => inWindow(e.key) && e.value >= 800)
          .length,
      weighIns: history.weighIns.keys.where(inWindow).length,
    );
  }
  final updated = profile.tdee?.updatedAt;
  final recent =
      profile.tdee?.source == 'adaptive' &&
      updated != null &&
      now.difference(updated) < checkInInterval;
  final current = (previous ?? value.estimate).round();
  if (recent || (value.estimate - current).abs() < checkInMinChange) {
    return const CheckInQuiet();
  }
  final input = latest == null
      ? null
      : goalInputFor(
          profile,
          latest.kg,
          maintenance: value.estimate.toDouble(),
        );
  if (input == null) return const CheckInQuiet();
  return CheckInDue(
    estimate: value,
    current: current,
    goals: computeGoals(input, currentYear: CampusTime.now(now).year),
  );
}

/// The profile fields to write when the person accepts [due].
Map<String, Object?> acceptCheckIn(CheckInDue due, Goals? old) {
  final g = due.goals;
  return {
    'goals': Goals(
      mode: g.mode.name,
      calories: g.calories.toDouble(),
      proteinG: g.proteinG.toDouble(),
      carbsG: g.carbsG.toDouble(),
      fatG: g.fatG.toDouble(),
      rateKgPerWeek: g.rateKgPerWeek,
      weightKg: old?.weightKg,
    ).toJson(),
    'tdee': {
      'estimate': due.estimate.estimate.toDouble(),
      'source': 'adaptive',
      'updated_at': DateTime.now(),
    },
  };
}

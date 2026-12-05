import '../time/day_key.dart';
import 'energy.dart';
import 'trend.dart';

/// Why there is no adaptive estimate yet.
enum AdaptiveGap { notEnoughLoggedDays, notEnoughWeighIns, tooShortSpan }

class AdaptiveEstimate {
  const AdaptiveEstimate({
    required this.estimate,
    required this.raw,
    required this.averageIntake,
    required this.trendKgPerWeek,
    required this.loggedDays,
    required this.weighIns,
  });

  /// What to show and store: blended with the previous estimate and moved at
  /// most ±[maxStep] per check-in.
  final int estimate;

  /// This window's own number before blending.
  final double raw;
  final double averageIntake;

  /// Smoothed weight change per week (negative = losing).
  final double trendKgPerWeek;
  final int loggedDays;
  final int weighIns;
}

class AdaptiveResult {
  const AdaptiveResult.ready(AdaptiveEstimate this.value) : gap = null;
  const AdaptiveResult.waiting(AdaptiveGap this.gap) : value = null;
  final AdaptiveEstimate? value;
  final AdaptiveGap? gap;
}

const adaptiveWindowDays = 21;
const minLoggedDays = 10;
const minWeighIns = 4;
const maxStep = 150.0;

/// Maintenance learned from what was eaten and how the weight trend moved:
///
///   maintenance ≈ average intake − (trend change per day × 7700 kcal/kg)
///
/// over the [adaptiveWindowDays] ending at [end]. Days logged under
/// [minDayKcal] are treated as incomplete and left out, so a forgotten
/// dinner doesn't read as a 900-kcal day.
AdaptiveResult estimateMaintenance({
  required Map<DayKey, double> intakeByDay,
  required Map<DayKey, double> weighIns,
  required DayKey end,
  double? previous,
  int windowDays = adaptiveWindowDays,
  double minDayKcal = 800,
}) {
  final start = end.addDays(-(windowDays - 1));
  bool inWindow(DayKey d) => !d.isBefore(start) && !d.isAfter(end);

  final days = [
    for (final e in intakeByDay.entries)
      if (inWindow(e.key) && e.value >= minDayKcal) e.value,
  ];
  if (days.length < minLoggedDays) {
    return const AdaptiveResult.waiting(AdaptiveGap.notEnoughLoggedDays);
  }

  // Smooth over everything up to the end (earlier weigh-ins warm the trend
  // up), then read it at the first and last weigh-in inside the window.
  final trend = weightTrend({
    for (final e in weighIns.entries)
      if (!e.key.isAfter(end)) e.key: e.value,
  });
  final inside = trend.where((p) => inWindow(p.day)).toList();
  if (inside.length < minWeighIns) {
    return const AdaptiveResult.waiting(AdaptiveGap.notEnoughWeighIns);
  }
  final span = inside.first.day.daysUntil(inside.last.day);
  if (span < 7) return const AdaptiveResult.waiting(AdaptiveGap.tooShortSpan);

  final perDay = (inside.last.trendKg - inside.first.trendKg) / span;
  final avg = days.reduce((a, b) => a + b) / days.length;
  final raw = avg - perDay * kcalPerKg;

  final double blended;
  if (previous == null) {
    blended = raw;
  } else {
    final step = ((raw - previous) * 0.5).clamp(-maxStep, maxStep);
    blended = previous + step;
  }
  final clamped = blended.clamp(800.0, 6000.0);

  return AdaptiveResult.ready(
    AdaptiveEstimate(
      estimate: (clamped / 10).round() * 10,
      raw: raw,
      averageIntake: avg,
      trendKgPerWeek: perDay * 7,
      loggedDays: days.length,
      weighIns: inside.length,
    ),
  );
}

/// Average over logged days only (days with no food logged are not zeros).
double? averageOfLoggedDays(Iterable<double?> values) {
  final v = values.whereType<double>().toList();
  if (v.isEmpty) return null;
  return v.reduce((a, b) => a + b) / v.length;
}

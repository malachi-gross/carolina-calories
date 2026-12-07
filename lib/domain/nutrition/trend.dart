import 'dart:math' as math;

import '../time/day_key.dart';

/// One smoothed weight point.
class TrendPoint {
  const TrendPoint(this.day, this.weightKg, this.trendKg);
  final DayKey day;

  /// The scale reading that day.
  final double weightKg;

  /// The exponentially smoothed trend.
  final double trendKg;
}

/// Exponentially weighted moving average of weigh-ins, by calendar date
/// (not by list index). [alphaPerDay] of 0.1 is the classic 10%-a-day
/// smoothing; a gap of n days applies 1 − (1 − α)ⁿ so sparse logging
/// doesn't make the trend jumpy.
List<TrendPoint> weightTrend(
  Map<DayKey, double> weighIns, {
  double alphaPerDay = 0.1,
}) {
  final days = weighIns.keys.toList()..sort();
  final out = <TrendPoint>[];
  double? trend;
  DayKey? prev;
  for (final d in days) {
    final w = weighIns[d]!;
    if (trend == null || prev == null) {
      trend = w;
    } else {
      final gap = prev.daysUntil(d);
      final a = 1 - math.pow(1 - alphaPerDay, gap).toDouble();
      trend = trend + a * (w - trend);
    }
    out.add(TrendPoint(d, w, trend));
    prev = d;
  }
  return out;
}

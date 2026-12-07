import 'package:carolina_calories/domain/nutrition/nutrition.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:flutter_test/flutter_test.dart';

final d0 = DayKey.parse('2026-11-01');

void main() {
  group('weightTrend', () {
    test('smooths by date, not index', () {
      final t = weightTrend({d0: 80, d0.addDays(1): 81});
      expect(t.first.trendKg, 80);
      expect(t.last.trendKg, closeTo(80.1, 1e-9));
    });

    test('a gap moves the trend further than one day would', () {
      final daily = weightTrend({d0: 80, d0.addDays(1): 78});
      final gap = weightTrend({d0: 80, d0.addDays(10): 78});
      expect(gap.last.trendKg, lessThan(daily.last.trendKg));
      // 1 − 0.9¹⁰ ≈ 0.651
      expect(gap.last.trendKg, closeTo(80 - 2 * 0.6513, 1e-3));
    });

    test('sorts input and keeps raw readings', () {
      final t = weightTrend({d0.addDays(2): 79, d0: 80});
      expect(t.map((p) => p.day), [d0, d0.addDays(2)]);
      expect(t.last.weightKg, 79);
    });
  });

  group('estimateMaintenance', () {
    Map<DayKey, double> intake(double kcal, {int days = 21, int skip = 0}) => {
      for (var i = skip; i < days; i++) d0.addDays(i): kcal,
    };

    test('stable weight means maintenance equals intake', () {
      final r = estimateMaintenance(
        intakeByDay: intake(2300),
        weighIns: {for (var i = 0; i < 21; i += 3) d0.addDays(i): 75},
        end: d0.addDays(20),
      );
      expect(r.value!.estimate, 2300);
      expect(r.value!.trendKgPerWeek, closeTo(0, 1e-9));
    });

    test('losing weight on 2000 means maintenance is higher', () {
      // Lose 0.1 kg/day steadily, with weigh-ins going back a month so the
      // trend has caught up.
      final weights = {
        for (var i = -30; i < 21; i++) d0.addDays(i): 80 - 0.1 * i,
      };
      final r = estimateMaintenance(
        intakeByDay: intake(2000),
        weighIns: weights,
        end: d0.addDays(20),
      );
      // 0.1 kg/day × 7700 = 770 kcal/day deficit → ≈ 2770.
      expect(r.value!.raw, closeTo(2770, 40));
      expect(r.value!.trendKgPerWeek, closeTo(-0.7, 0.05));
    });

    test('blends with the previous estimate and caps the step', () {
      final r = estimateMaintenance(
        intakeByDay: intake(3000),
        weighIns: {for (var i = 0; i < 21; i += 3) d0.addDays(i): 75},
        end: d0.addDays(20),
        previous: 2200,
      );
      expect(r.value!.estimate, 2200 + 150);
    });

    test('needs 10 complete logged days', () {
      final r = estimateMaintenance(
        intakeByDay: intake(2300, days: 9),
        weighIns: {for (var i = 0; i < 21; i += 3) d0.addDays(i): 75},
        end: d0.addDays(20),
      );
      expect(r.gap, AdaptiveGap.notEnoughLoggedDays);
    });

    test('incomplete days (under 800) do not count', () {
      final days = {
        ...intake(2300, days: 9),
        d0.addDays(15): 500.0,
        d0.addDays(16): 300.0,
      };
      final r = estimateMaintenance(
        intakeByDay: days,
        weighIns: {for (var i = 0; i < 21; i += 3) d0.addDays(i): 75},
        end: d0.addDays(20),
      );
      expect(r.gap, AdaptiveGap.notEnoughLoggedDays);
    });

    test('needs 4 weigh-ins spanning a week', () {
      expect(
        estimateMaintenance(
          intakeByDay: intake(2300),
          weighIns: {d0: 75, d0.addDays(5): 75, d0.addDays(10): 75},
          end: d0.addDays(20),
        ).gap,
        AdaptiveGap.notEnoughWeighIns,
      );
      expect(
        estimateMaintenance(
          intakeByDay: intake(2300),
          weighIns: {for (var i = 14; i < 19; i++) d0.addDays(i): 75},
          end: d0.addDays(20),
        ).gap,
        AdaptiveGap.tooShortSpan,
      );
    });
  });

  test('averageOfLoggedDays ignores unlogged days', () {
    expect(averageOfLoggedDays([2000, null, 2400, null]), 2200);
    expect(averageOfLoggedDays([null]), isNull);
  });
}

import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DayKey', () {
    test('uses campus time, not the phone or UTC', () {
      // 03:30 UTC on Dec 6 is 10:30 pm Dec 5 in Chapel Hill.
      expect(DayKey.of(DateTime.utc(2026, 12, 6, 3, 30)).id, '2026-12-05');
      expect(DayKey.of(DateTime.utc(2026, 12, 6, 5, 0)).id, '2026-12-06');
      // Summer (EDT, UTC-4).
      expect(DayKey.of(DateTime.utc(2026, 7, 1, 3, 59)).id, '2026-06-30');
      expect(DayKey.of(DateTime.utc(2026, 7, 1, 4, 0)).id, '2026-07-01');
    });

    test('parses, formats and rejects junk', () {
      expect(DayKey.parse('2026-03-08'), const DayKey(2026, 3, 8));
      expect(const DayKey(2026, 1, 5).id, '2026-01-05');
      expect(DayKey.tryParse('2026-3-8'), isNull);
      expect(DayKey.tryParse(null), isNull);
      expect(() => DayKey.parse('yesterday'), throwsFormatException);
    });

    test('calendar arithmetic is safe across DST and month ends', () {
      // DST starts 2026-03-08 and ends 2026-11-01 in New York.
      expect(DayKey.parse('2026-03-08').addDays(1).id, '2026-03-09');
      expect(DayKey.parse('2026-11-01').addDays(-1).id, '2026-10-31');
      expect(DayKey.parse('2026-12-31').addDays(1).id, '2027-01-01');
      expect(DayKey.parse('2028-02-28').addDays(1).id, '2028-02-29');
      expect(
        DayKey.parse('2026-03-01').daysUntil(DayKey.parse('2026-03-15')),
        14,
      );
      expect(
        DayKey.parse('2026-03-15').daysUntil(DayKey.parse('2026-03-01')),
        -14,
      );
    });

    test('start and end are campus midnights; DST days are 23 or 25 hours', () {
      final spring = DayKey.parse('2026-03-08');
      expect(spring.end.difference(spring.start), const Duration(hours: 23));
      final fall = DayKey.parse('2026-11-01');
      expect(fall.end.difference(fall.start), const Duration(hours: 25));
      expect(spring.start.toUtc(), DateTime.utc(2026, 3, 8, 5));
    });

    test('rollover counts down to campus midnight', () {
      final now = DateTime.utc(2026, 12, 6, 4, 50); // 11:50 pm ET
      expect(DayKey.untilRollover(now), const Duration(minutes: 10));
    });

    test('orders and ranges', () {
      final a = DayKey.parse('2026-12-30');
      final b = DayKey.parse('2027-01-02');
      expect(a.isBefore(b), isTrue);
      expect(DayKey.range(a, b).map((d) => d.id), [
        '2026-12-30',
        '2026-12-31',
        '2027-01-01',
        '2027-01-02',
      ]);
      expect({a: 1}[DayKey.parse('2026-12-30')], 1);
    });
  });
}

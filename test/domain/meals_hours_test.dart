import 'package:carolina_calories/domain/dining/hours.dart';
import 'package:carolina_calories/domain/food/meals.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-12-05 in Chapel Hill (EST, UTC-5).
DateTime et(int h, [int m = 0]) => DateTime.utc(2026, 12, 5, h + 5, m);

void main() {
  group('MealSlot', () {
    test('maps hall meal names', () {
      expect(MealSlot.fromName('Continental'), MealSlot.breakfast);
      expect(MealSlot.fromName('Brunch'), MealSlot.lunch);
      expect(MealSlot.fromName('Late Lunch'), MealSlot.lunch);
      expect(MealSlot.fromName('Dinner'), MealSlot.dinner);
      expect(MealSlot.fromName('Late Night'), MealSlot.snack);
    });

    test('picks the slot from campus time', () {
      expect(MealSlot.at(et(8)), MealSlot.breakfast);
      expect(MealSlot.at(et(12, 30)), MealSlot.lunch);
      expect(MealSlot.at(et(18)), MealSlot.dinner);
      expect(MealSlot.at(et(22)), MealSlot.snack);
    });

    test('meal budget shares what is left among meals still to come', () {
      // Lunch with dinner and a snack still ahead: 0.35 / 0.75 of 1500.
      expect(
        mealBudget(remainingKcal: 1500, meal: MealSlot.lunch),
        closeTo(700, 0.01),
      );
      // Dinner, everything else done: dinner and snack share it.
      expect(
        mealBudget(
          remainingKcal: 800,
          meal: MealSlot.dinner,
          alreadyEaten: {MealSlot.breakfast, MealSlot.lunch},
        ),
        closeTo(800 * 0.35 / 0.40, 0.01),
      );
      expect(mealBudget(remainingKcal: -50, meal: MealSlot.dinner), 0);
    });
  });

  group('hallState', () {
    final day = [
      OpenPeriod('Breakfast', et(7), et(10)),
      OpenPeriod('Lunch', et(11), et(15)),
      OpenPeriod('Late Lunch', et(15), et(17)),
      OpenPeriod('Dinner', et(17), et(20)),
    ];

    test('open with the current period', () {
      final s = hallState(day, et(18));
      expect(s.status, HallStatus.open);
      expect(s.detail, 'Dinner until 8:00');
    });

    test('closing soon in the last 30 minutes', () {
      final s = hallState(day, et(19, 32));
      expect(s.status, HallStatus.closingSoon);
      expect(s.detail, 'Dinner until 8:00 · closes in 28 min');
    });

    test('back-to-back periods are not closing', () {
      expect(hallState(day, et(14, 45)).status, HallStatus.open);
    });

    test('between periods: later today', () {
      final s = hallState(day, et(10, 30));
      expect(s.status, HallStatus.later);
      expect(s.detail, 'Lunch at 11:00 am');
    });

    test('closed after the last period, and with no periods', () {
      expect(hallState(day, et(21)).status, HallStatus.closed);
      expect(hallState(const [], et(12)).detail, 'Closed for the day');
    });

    test('generic "Open" periods read naturally', () {
      final s = hallState([OpenPeriod('Open', et(11), et(22))], et(9));
      expect(s.detail, 'Opens at 11:00 am');
    });
  });
}

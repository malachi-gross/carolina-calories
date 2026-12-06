import 'package:carolina_calories/domain/food/dietary.dart';
import 'package:carolina_calories/domain/food/meals.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MealReference', () {
    test('scales the person’s own targets by the meal’s share', () {
      final r = MealReference.of(
        MealSlot.lunch,
        kcal: 2400,
        proteinG: 160,
        carbsG: 250,
        fatG: 80,
      );
      expect(r.personal, isTrue);
      expect(r.kcal, closeTo(840, 1e-9));
      expect(r.proteinG, closeTo(56, 1e-9));
      expect(r.carbsG, closeTo(87.5, 1e-9));
      expect(r.fatG, closeTo(28, 1e-9));
      expect(r.caption(hideCalories: false), contains('typical lunch for you'));
      expect(r.caption(hideCalories: false), contains('35%'));
    });

    test('a bigger goal makes a bigger typical meal', () {
      final small = MealReference.of(MealSlot.dinner, kcal: 1800);
      final big = MealReference.of(MealSlot.dinner, kcal: 3000);
      expect(big.kcal, greaterThan(small.kcal));
    });

    test('falls back to a 2,000-calorie day without goals', () {
      final r = MealReference.of(MealSlot.breakfast);
      expect(r.personal, isFalse);
      expect(r.kcal, 500);
      expect(r.proteinG, 25);
      expect(r.caption(hideCalories: false), contains('2,000-calorie day'));
      expect(r.caption(hideCalories: true), isNot(contains('calorie')));
    });

    test('missing macro targets fall back one by one', () {
      final r = MealReference.of(MealSlot.lunch, kcal: 2400, proteinG: 0);
      expect(r.proteinG, closeTo(35, 1e-9));
      expect(r.kcal, closeTo(840, 1e-9));
    });

    test('a late snack at a hall is measured as a full meal', () {
      final r = MealReference.of(MealSlot.snack, kcal: 2000);
      expect(r.slot, MealSlot.lunch);
      expect(r.kcal, closeTo(700, 1e-9));
    });
  });

  test('"Made without gluten" explains cross-contact, not a promise', () {
    expect(Diet.madeWithoutGluten.label, 'Made without gluten');
    expect(Diet.madeWithoutGluten.note, contains('Not a gluten-free promise'));
    expect(Diet.vegan.note, isNull);
  });
}

import 'package:carolina_calories/domain/nutrition/nutrition.dart';
import 'package:flutter_test/flutter_test.dart';

GoalInput input({
  double weightKg = 70,
  double heightCm = 175,
  int birthYear = 2005,
  Sex sex = Sex.male,
  ActivityLevel activity = ActivityLevel.moderate,
  GoalMode mode = GoalMode.maintain,
  double rate = 0,
  double? override,
  double? manualCalories,
}) => GoalInput(
  weightKg: weightKg,
  heightCm: heightCm,
  birthYear: birthYear,
  sex: sex,
  activity: activity,
  mode: mode,
  rateKgPerWeek: rate,
  maintenanceOverride: override,
  manualCalories: manualCalories,
);

void main() {
  group('Mifflin-St Jeor', () {
    test('matches the published equation', () {
      // 10×70 + 6.25×175 − 5×21 + 5 = 1693.75
      expect(
        bmrMifflinStJeor(weightKg: 70, heightCm: 175, age: 21, sex: Sex.male),
        closeTo(1693.75, 0.01),
      );
      // 10×60 + 6.25×165 − 5×20 − 161 = 1370.25
      expect(
        bmrMifflinStJeor(weightKg: 60, heightCm: 165, age: 20, sex: Sex.female),
        closeTo(1370.25, 0.01),
      );
    });

    test('other and unspecified sit halfway between', () {
      final m = bmrMifflinStJeor(
        weightKg: 65,
        heightCm: 170,
        age: 22,
        sex: Sex.male,
      );
      final f = bmrMifflinStJeor(
        weightKg: 65,
        heightCm: 170,
        age: 22,
        sex: Sex.female,
      );
      final o = bmrMifflinStJeor(
        weightKg: 65,
        heightCm: 170,
        age: 22,
        sex: Sex.unspecified,
      );
      expect(o, closeTo((m + f) / 2, 0.01));
    });

    test('activity factors and key parsing', () {
      expect(ActivityLevel.fromKey('very_active'), ActivityLevel.veryActive);
      expect(ActivityLevel.fromKey('nonsense'), ActivityLevel.light);
      expect(Sex.fromKey(null), Sex.unspecified);
      expect(
        formulaTdee(
          weightKg: 70,
          heightCm: 175,
          age: 21,
          sex: Sex.male,
          activity: ActivityLevel.moderate,
        ),
        closeTo(1693.75 * 1.55, 0.01),
      );
    });
  });

  group('computeGoals', () {
    test('maintain uses formula maintenance', () {
      final r = computeGoals(input(), currentYear: 2026);
      expect(r.maintenance, (1693.75 * 1.55).round());
      expect(r.calories, closeTo(1693.75 * 1.55, 10));
      expect(r.mode, GoalMode.maintain);
      expect(r.floorApplied, isFalse);
    });

    test('loss rate is capped at 1% of body weight per week', () {
      final r = computeGoals(
        input(mode: GoalMode.lose, rate: 1.0),
        currentYear: 2026,
      );
      expect(r.rateCapped, isTrue);
      expect(r.rateKgPerWeek, closeTo(-0.7, 1e-9));
      // 0.7 kg/wk × 7700 / 7 = 770 kcal/day deficit.
      expect(r.calories, closeTo(r.maintenance - 770, 10));
    });

    test('a sign mistake in the rate still means lose', () {
      final r = computeGoals(
        input(mode: GoalMode.lose, rate: 0.25),
        currentYear: 2026,
      );
      expect(r.rateKgPerWeek, -0.25);
    });

    test('gain is capped at 0.5% per week', () {
      final r = computeGoals(
        input(mode: GoalMode.gain, rate: 1),
        currentYear: 2026,
      );
      expect(r.rateKgPerWeek, closeTo(0.35, 1e-9));
      expect(r.rateCapped, isTrue);
    });

    test('never below max(BMR, 1200/1500) and says so', () {
      final r = computeGoals(
        input(
          weightKg: 50,
          heightCm: 155,
          sex: Sex.female,
          activity: ActivityLevel.sedentary,
          mode: GoalMode.lose,
          rate: 0.5,
        ),
        currentYear: 2026,
      );
      expect(r.floorApplied, isTrue);
      expect(r.calories, greaterThanOrEqualTo(r.floor));
      expect(r.floor, greaterThanOrEqualTo(r.bmr));
      expect(r.floor, greaterThanOrEqualTo(1200));
      expect(calorieFloor(Sex.male, 1300), 1500);
      expect(calorieFloor(Sex.unspecified, 1300), 1500);
      expect(calorieFloor(Sex.female, 1300), 1300);
    });

    test('under-18s get maintenance only', () {
      final r = computeGoals(
        input(birthYear: 2010, mode: GoalMode.lose, rate: 0.5),
        currentYear: 2026,
      );
      expect(r.minor, isTrue);
      expect(r.mode, GoalMode.maintain);
      expect(r.calories, closeTo(r.maintenance, 10));
    });

    test('adaptive estimate replaces the formula', () {
      final r = computeGoals(input(override: 2600), currentYear: 2026);
      expect(r.maintenance, 2600);
      expect(r.calories, 2600);
    });

    test('manual targets pass through and flag a low number', () {
      final r = computeGoals(
        input(mode: GoalMode.manual, manualCalories: 1100),
        currentYear: 2026,
      );
      expect(r.calories, 1100);
      expect(r.belowFloor, isTrue);
      expect(r.floorApplied, isFalse);
    });
  });

  group('splitMacros', () {
    test('protein per kg by mode, fat 30%, carbs the rest', () {
      final m = splitMacros(
        calories: 2000,
        weightKg: 70,
        heightCm: 175,
        mode: GoalMode.lose,
      );
      expect(m.proteinG, closeTo(126, 0.01));
      expect(m.fatG, closeTo(2000 * 0.3 / 9, 0.01));
      expect(m.proteinG * 4 + m.carbsG * 4 + m.fatG * 9, closeTo(2000, 0.01));
      expect(
        splitMacros(
          calories: 2000,
          weightKg: 70,
          heightCm: 175,
          mode: GoalMode.maintain,
        ).proteinG,
        closeTo(84, 0.01),
      );
    });

    test('carbs never go negative, fat never under 25%', () {
      final m = splitMacros(
        calories: 1200,
        weightKg: 140,
        heightCm: 200,
        mode: GoalMode.lose,
      );
      expect(m.carbsG, greaterThanOrEqualTo(0));
      expect(m.fatG * 9 / 1200, greaterThanOrEqualTo(0.25 - 1e-9));
      expect(m.proteinG * 4 + m.carbsG * 4 + m.fatG * 9, closeTo(1200, 0.01));
    });

    test('high BMI uses a reference weight for protein', () {
      // 120 kg at 170 cm is BMI 41.5; reference is 27.5 × 1.7² ≈ 79.5 kg.
      final m = splitMacros(
        calories: 2400,
        weightKg: 120,
        heightCm: 170,
        mode: GoalMode.lose,
      );
      expect(m.proteinG, closeTo(1.8 * 27.5 * 1.7 * 1.7, 0.01));
    });
  });

  group('units', () {
    test('round trips', () {
      expect(kgToLb(lbToKg(165)), closeTo(165, 1e-9));
      expect(feetInchesToCm(5, 10), closeTo(177.8, 1e-9));
      expect(cmToFeetInches(177.8), (5, 10));
    });
  });
}

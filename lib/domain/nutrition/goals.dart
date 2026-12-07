import 'dart:math' as math;

import 'energy.dart';

enum GoalMode {
  maintain,
  lose,
  gain,
  manual;

  static GoalMode fromKey(String? key) =>
      values.firstWhere((m) => m.name == key, orElse: () => maintain);
}

class GoalInput {
  const GoalInput({
    required this.weightKg,
    required this.heightCm,
    required this.birthYear,
    required this.sex,
    required this.activity,
    required this.mode,
    this.rateKgPerWeek = 0,
    this.maintenanceOverride,
    this.manualCalories,
    this.manualProteinG,
    this.manualCarbsG,
    this.manualFatG,
  });

  final double weightKg;
  final double heightCm;
  final int birthYear;
  final Sex sex;
  final ActivityLevel activity;
  final GoalMode mode;

  /// Signed weekly change the person asked for: negative to lose.
  final double rateKgPerWeek;

  /// An adaptive estimate to use instead of the formula, when there is one.
  final double? maintenanceOverride;

  final double? manualCalories, manualProteinG, manualCarbsG, manualFatG;
}

class GoalResult {
  const GoalResult({
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.maintenance,
    required this.bmr,
    required this.floor,
    required this.mode,
    required this.rateKgPerWeek,
    this.floorApplied = false,
    this.rateCapped = false,
    this.minor = false,
    this.belowFloor = false,
  });

  final int calories, proteinG, carbsG, fatG;
  final int maintenance, bmr, floor;

  /// The mode actually used (a minor asking to lose gets maintain).
  final GoalMode mode;

  /// The rate actually used after capping.
  final double rateKgPerWeek;

  /// Calories were raised to the floor. Shown to the person, never hidden.
  final bool floorApplied;

  /// The requested rate was faster than 1% (loss) / 0.5% (gain) of body
  /// weight per week and was slowed down.
  final bool rateCapped;

  /// Under 18: maintenance only.
  final bool minor;

  /// A manual target sits under the floor (allowed, but flagged).
  final bool belowFloor;
}

/// Maximum weekly loss as a fraction of body weight.
const maxLossFraction = 0.01;

/// Maximum weekly gain as a fraction of body weight.
const maxGainFraction = 0.005;

/// Lowest daily target we will suggest: never under BMR, and never under
/// 1200 (female) / 1500 (male, other, unspecified).
double calorieFloor(Sex sex, double bmr) =>
    math.max(bmr, sex == Sex.female ? 1200.0 : 1500.0);

GoalResult computeGoals(GoalInput input, {required int currentYear}) {
  final age = ageFromBirthYear(input.birthYear, currentYear: currentYear);
  final bmr = bmrMifflinStJeor(
    weightKg: input.weightKg,
    heightCm: input.heightCm,
    age: age,
    sex: input.sex,
  );
  final maintenance = input.maintenanceOverride ?? bmr * input.activity.factor;
  final floor = calorieFloor(input.sex, bmr);
  final minor = age < 18;

  var mode = input.mode;
  if (minor && mode != GoalMode.maintain) mode = GoalMode.maintain;

  if (mode == GoalMode.manual) {
    final kcal = input.manualCalories ?? maintenance;
    final macros = splitMacros(
      calories: kcal,
      weightKg: input.weightKg,
      heightCm: input.heightCm,
      mode: GoalMode.maintain,
    );
    return GoalResult(
      calories: kcal.round(),
      proteinG: (input.manualProteinG ?? macros.proteinG).round(),
      carbsG: (input.manualCarbsG ?? macros.carbsG).round(),
      fatG: (input.manualFatG ?? macros.fatG).round(),
      maintenance: maintenance.round(),
      bmr: bmr.round(),
      floor: floor.round(),
      mode: mode,
      rateKgPerWeek: 0,
      belowFloor: kcal < floor,
    );
  }

  var rate = switch (mode) {
    GoalMode.lose => -input.rateKgPerWeek.abs(),
    GoalMode.gain => input.rateKgPerWeek.abs(),
    _ => 0.0,
  };
  var capped = false;
  final limit = input.weightKg * (rate < 0 ? maxLossFraction : maxGainFraction);
  if (rate.abs() > limit) {
    rate = rate.sign * limit;
    capped = true;
  }

  var kcal = maintenance + rate * kcalPerKg / 7;
  var floorApplied = false;
  if (kcal < floor) {
    kcal = floor;
    floorApplied = true;
  }
  final macros = splitMacros(
    calories: kcal,
    weightKg: input.weightKg,
    heightCm: input.heightCm,
    mode: mode,
  );

  return GoalResult(
    // Round to 10, but never round a floored target back under the floor.
    calories: floorApplied ? (kcal / 10).ceil() * 10 : _round10(kcal),
    proteinG: macros.proteinG.round(),
    carbsG: macros.carbsG.round(),
    fatG: macros.fatG.round(),
    maintenance: maintenance.round(),
    bmr: bmr.round(),
    floor: floor.round(),
    mode: mode,
    rateKgPerWeek: rate,
    floorApplied: floorApplied,
    rateCapped: capped,
    minor: minor,
  );
}

int _round10(double v) => (v / 10).round() * 10;

class MacroSplit {
  const MacroSplit(this.proteinG, this.carbsG, this.fatG);
  final double proteinG, carbsG, fatG;
}

/// Protein per kg: 1.8 when losing (keeps muscle), 1.6 when gaining,
/// 1.2 at maintenance. Fat 30% of energy (never under 25%). Carbs get the
/// rest and are never negative.
///
/// For BMI over 30, protein uses the weight at BMI 27.5 so targets stay
/// sensible.
MacroSplit splitMacros({
  required double calories,
  required double weightKg,
  required double heightCm,
  required GoalMode mode,
}) {
  final perKg = switch (mode) {
    GoalMode.lose => 1.8,
    GoalMode.gain => 1.6,
    _ => 1.2,
  };
  final m = heightCm / 100;
  final bmi = weightKg / (m * m);
  final refKg = bmi > 30 ? 27.5 * m * m : weightKg;

  var protein = perKg * refKg;
  var fat = calories * 0.30 / 9;
  var carbs = (calories - protein * 4 - fat * 9) / 4;
  if (carbs < 0) {
    // Tight budget: drop fat to its 25% minimum, then trim protein.
    fat = calories * 0.25 / 9;
    carbs = (calories - protein * 4 - fat * 9) / 4;
    if (carbs < 0) {
      protein = (calories - fat * 9) / 4;
      carbs = 0;
    }
  }
  return MacroSplit(protein, carbs, fat);
}

/// Energy expenditure. Metric internally; convert at the edges (see units.dart).
library;

enum Sex {
  male,
  female,
  other,
  unspecified;

  static Sex fromKey(String? key) =>
      values.firstWhere((s) => s.name == key, orElse: () => unspecified);
}

enum ActivityLevel {
  sedentary('sedentary', 1.2, 'Mostly sitting'),
  light('light', 1.375, 'Walking to class, light exercise 1–3 days'),
  moderate('moderate', 1.55, 'Exercise 3–5 days'),
  active('active', 1.725, 'Hard exercise 6–7 days'),
  veryActive('very_active', 1.9, 'Athlete or physical job');

  const ActivityLevel(this.key, this.factor, this.description);
  final String key;
  final double factor;
  final String description;

  static ActivityLevel fromKey(String? key) =>
      values.firstWhere((a) => a.key == key, orElse: () => light);
}

/// Age in whole years from a birth year. Without a birthday this can be one
/// year high; that shifts BMR by 5 kcal, which is well inside the noise.
int ageFromBirthYear(int birthYear, {required int currentYear}) =>
    currentYear - birthYear;

/// Mifflin-St Jeor resting energy (kcal/day). For other/unspecified sex it
/// uses the mean of the two equations' constants (+5 and −161 → −78).
double bmrMifflinStJeor({
  required double weightKg,
  required double heightCm,
  required int age,
  required Sex sex,
}) {
  final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
  return base +
      switch (sex) {
        Sex.male => 5,
        Sex.female => -161,
        Sex.other || Sex.unspecified => -78,
      };
}

/// Formula maintenance: BMR × activity factor.
double formulaTdee({
  required double weightKg,
  required double heightCm,
  required int age,
  required Sex sex,
  required ActivityLevel activity,
}) =>
    bmrMifflinStJeor(
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
      sex: sex,
    ) *
    activity.factor;

/// kcal stored in 1 kg of body-weight change (mixed tissue).
const kcalPerKg = 7700.0;

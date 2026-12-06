import 'package:carolina_calories/data/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

/// The App Store update lands on users whose users/{uid} doc was written by
/// v3. v4 must read it without throwing and send them through onboarding.
void main() {
  test('a v3 profile reads as a fresh, not-onboarded v4 profile', () {
    final p = UserProfile.fromJson({
      'name': 'Alice',
      'age': 20,
      'weight': 150.0,
      'height': 66,
      'gender': 'female',
      'activityLevel': 'moderate',
      'goal': 'Lose Weight',
      'nutritionTargets': {'calories': 2000, 'protein': 150},
      'weightGoal': {'target': 140},
      'setupComplete': true,
      'accountSetup': true,
    });
    expect(p.onboarded, isFalse);
    expect(p.displayName, isNull);
    expect(p.goals, isNull);
    expect(p.prefs, const Prefs());
  });

  test('a v3 doc that v4 merged onto keeps the v4 fields', () {
    final p = UserProfile.fromJson({
      'name': 'Alice',
      'accountSetup': true,
      'display_name': 'Al',
      'intent': 'track',
      'onboarded': true,
    });
    expect(p.onboarded, isTrue);
    expect(p.displayName, 'Al');
  });
}

import 'dart:io';

import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/onboarding/onboarding_flow.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

final now = DateTime.now();
final year = CampusTime.now().year;

/// Top-level profile keys the security rules allow.
Set<String> allowedProfileKeys() {
  final rules = File('firestore.rules').readAsStringSync();
  final at = rules.indexOf('function validProfile');
  final list = RegExp(
    r'hasOnly\(\[([^\]]*)\]',
  ).firstMatch(rules.substring(at))!;
  return RegExp(r"'([a-z_]+)'").allMatches(list[1]!).map((m) => m[1]!).toSet();
}

Future<Map<String, dynamic>?> profile(FakeFirebaseFirestore db) async =>
    (await db.collection('users').doc(uid).get()).data();

Future<void> next(WidgetTester t) async {
  await t.tap(find.byKey(const Key('onboarding-next')));
  await t.pumpAndSettle();
}

Future<void> fillBody(
  WidgetTester t, {
  required int birthYear,
  String feet = '5',
  String inches = '10',
  String pounds = '180',
}) async {
  await t.enterText(find.byKey(const Key('birthYear')), '$birthYear');
  await t.enterText(find.byKey(const Key('feet')), feet);
  await t.enterText(find.byKey(const Key('inches')), inches);
  await t.enterText(find.byKey(const Key('weight')), pounds);
  await t.tap(find.text('Male'));
  await t.pumpAndSettle();
}

/// Taps Start. Saving shows a loader that never settles (the router would
/// move on in the app), so pump a fixed time.
Future<void> start(WidgetTester t) async {
  await t.tap(find.byKey(const Key('onboarding-next')));
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('browse: intent → diet → notifications → done saves prefs', (
    t,
  ) async {
    final db = FakeFirebaseFirestore();
    final notifications = FakeNotifications();
    await pumpScreen(
      t,
      const OnboardingFlow(),
      fakeApp(db, now: now, notifications: notifications),
    );

    // Can't continue without an answer.
    final nextButton = t.widget<FilledButton>(
      find.byKey(const Key('onboarding-next')),
    );
    expect(nextButton.onPressed, isNull);

    await t.tap(find.text('Browse menus'));
    await t.pump();
    await next(t);

    expect(find.text('Diet and allergens'), findsOneWidget);
    await t.tap(find.text('Vegan'));
    await t.tap(find.text('Peanut'));
    await t.pump();
    await t.ensureVisible(find.text('Lower carb'));
    await t.tap(find.text('Lower carb'));
    await t.pump();
    await t.tap(find.text('More carbs')); // replaces Lower carb
    await t.tap(find.text('More protein'));
    await t.pump();
    await next(t);

    expect(find.text('Know when a favorite is on'), findsOneWidget);
    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    expect(notifications.asked, 0);

    expect(find.text('You’re set.'), findsOneWidget);
    expect(find.byKey(const Key('goal-summary')), findsNothing);
    await start(t);

    final p = (await profile(db))!;
    expect(p['onboarded'], isTrue);
    expect(p['intent'], 'browse');
    expect(p.containsKey('goals'), isFalse);
    expect(p.containsKey('birth_year'), isFalse);
    expect(p['prefs'], containsPair('diet', ['vegan']));
    expect(p['prefs'], containsPair('allergens', ['peanut']));
    expect(p['prefs'], containsPair('emphasis', ['high_carb', 'protein']));
    expect(p['prefs'], containsPair('notify_favorites', false));
    expect(allowedProfileKeys(), containsAll(p.keys));
  });

  testWidgets('goal: body stats → lose 1 lb/week → targets saved', (t) async {
    final db = FakeFirebaseFirestore();
    await pumpScreen(t, const OnboardingFlow(), fakeApp(db, now: now));

    await t.tap(find.text('Reach a weight goal'));
    await t.pump();
    await next(t);

    expect(find.text('About you'), findsOneWidget);
    await fillBody(t, birthYear: year - 25);
    await next(t);

    expect(find.text('Your goal'), findsOneWidget);
    expect(find.byKey(const Key('goal-summary')), findsOneWidget);
    await t.tap(find.text('1 lb a week'));
    await t.pumpAndSettle();
    final kcalText = t.widget<Text>(find.byKey(const Key('goal-kcal'))).data!;
    await next(t); // → diet
    await next(t); // → notifications
    await t.tap(find.text('Turn on alerts'));
    await t.pumpAndSettle();
    expect(find.text('You’re set.'), findsOneWidget);
    expect(find.text(kcalText), findsOneWidget);
    await start(t);

    final p = (await profile(db))!;
    expect(p['intent'], 'goal');
    expect(p['birth_year'], year - 25);
    expect((p['height_cm'] as num).round(), 178);
    expect(p['sex'], 'male');
    final goals = p['goals'] as Map<String, dynamic>;
    expect(goals['mode'], 'lose');
    expect(goals['rate_kg_per_week'], closeTo(-0.4536, 0.001));
    expect(
      (goals['calories'] as num).toInt(),
      int.parse(kcalText.replaceAll(',', '')),
    );
    final tdee = p['tdee'] as Map<String, dynamic>;
    // A deficit of ~500/day for 1 lb a week.
    expect(
      (tdee['estimate'] as num) - (goals['calories'] as num),
      closeTo(500, 10),
    );
    expect(p['prefs'], containsPair('notify_favorites', true));
    expect(allowedProfileKeys(), containsAll(p.keys));

    final weight = await db
        .collection('users')
        .doc(uid)
        .collection('weights')
        .doc(DayKey.of(now).id)
        .get();
    expect((weight.data()!['kg'] as num), closeTo(81.6, 0.1));
  });

  testWidgets('under 18: maintenance only, with the reason shown', (t) async {
    final db = FakeFirebaseFirestore();
    await pumpScreen(t, const OnboardingFlow(), fakeApp(db, now: now));
    await t.tap(find.text('Reach a weight goal'));
    await t.pump();
    await next(t);
    await fillBody(t, birthYear: year - 16, pounds: '150');
    await next(t);

    expect(find.byKey(const Key('minor-note')), findsOneWidget);
    expect(find.text('Lose'), findsNothing);
    expect(
      find.text('Maintenance only while you’re under 18.'),
      findsOneWidget,
    );
    await next(t);
    await next(t);
    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    await start(t);

    final goals = (await profile(db))!['goals'] as Map<String, dynamic>;
    expect(goals['mode'], 'maintain');
    expect(goals['rate_kg_per_week'], 0);
  });

  testWidgets('a big deficit is floored and the floor is explained', (t) async {
    final db = FakeFirebaseFirestore();
    await pumpScreen(t, const OnboardingFlow(), fakeApp(db, now: now));
    await t.tap(find.text('Reach a weight goal'));
    await t.pump();
    await next(t);
    // Small, sedentary: maintenance is low, so a 1.5 lb/week cut hits 1500.
    await fillBody(t, birthYear: year - 30, inches: '2', pounds: '125');
    await t.tap(find.text('Sedentary'));
    await t.pumpAndSettle();
    await next(t);
    await t.tap(find.text('1.5 lb a week'));
    await t.pumpAndSettle();
    expect(find.textContaining('Kept at 1,500 kcal'), findsOneWidget);
    // The capped pace isn't quoted: the floor sets the real pace.
    expect(find.textContaining('Pace slowed to'), findsNothing);
    expect(find.textContaining('That’s about'), findsOneWidget);
  });

  testWidgets('under 13 cannot track; the reason points to browsing', (
    t,
  ) async {
    final db = FakeFirebaseFirestore();
    await pumpScreen(t, const OnboardingFlow(), fakeApp(db, now: now));
    await t.tap(find.text('Track what I eat'));
    await t.pump();
    await next(t);
    await fillBody(t, birthYear: year - 11, feet: '4', pounds: '80');
    await next(t);
    expect(find.byKey(const Key('onboarding-error')), findsOneWidget);
    expect(find.text('About you'), findsOneWidget);
    expect(await profile(db), isNull);
  });

  testWidgets('track: maintenance targets appear on the body step', (t) async {
    final db = FakeFirebaseFirestore();
    await pumpScreen(t, const OnboardingFlow(), fakeApp(db, now: now));
    await t.tap(find.text('Track what I eat'));
    await t.pump();
    await next(t);
    expect(find.byKey(const Key('goal-summary')), findsNothing);
    await fillBody(t, birthYear: year - 20);
    await t.scrollUntilVisible(
      find.byKey(const Key('goal-summary')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('goal-summary')), findsOneWidget);
    await next(t);
    expect(find.text('Diet and allergens'), findsOneWidget);
  });
}

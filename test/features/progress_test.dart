import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/progress/progress_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

final today = DayKey.today();
final now = today.start.add(const Duration(hours: 9));

const tracker = {
  'onboarded': true,
  'intent': 'track',
  'birth_year': 2000,
  'height_cm': 178.0,
  'sex': 'male',
  'activity_level': 'light',
  'goals': {
    'mode': 'maintain',
    'calories': 2800.0,
    'protein_g': 96.0,
    'carbs_g': 380.0,
    'fat_g': 80.0,
    'rate_kg_per_week': 0.0,
  },
  'tdee': {'estimate': 2800.0, 'source': 'formula'},
};

Future<FakeFirebaseFirestore> seed({
  Map<String, Object?> profile = tracker,
  int loggedDays = 0,
  double kcal = 2400,
  List<int> weighInDaysAgo = const [],
}) async {
  final db = FakeFirebaseFirestore();
  final user = db.collection('users').doc(uid);
  await user.set(profile);
  for (var i = 0; i < loggedDays; i++) {
    final d = today.addDays(-i - 1);
    await user.collection('entries').add({
      'date': d.id,
      'meal': 'Lunch',
      'name': 'Day $i',
      'servings': 1,
      'calories': kcal,
      'nutrients': {'protein_g': 100, 'carbs_g': 250, 'fat_g': 90},
      'planned': false,
      'logged_at': ts(d.start.add(const Duration(hours: 12))),
    });
  }
  for (final ago in weighInDaysAgo) {
    await user.collection('weights').doc(today.addDays(-ago).id).set({
      'kg': 80.0,
      'logged_at': ts(today.addDays(-ago).start),
    });
  }
  return db;
}

Future<void> pumpProgress(WidgetTester t, FakeFirebaseFirestore db) async {
  await pumpScreen(t, const ProgressScreen(), fakeApp(db, now: now));
  await t.pump(const Duration(milliseconds: 200));
}

Future<Map<String, dynamic>> profile(FakeFirebaseFirestore db) async =>
    (await db.collection('users').doc(uid).get()).data()!;

void main() {
  testWidgets('log a weigh-in; it lands on today', (t) async {
    final db = await seed();
    await pumpProgress(t, db);
    expect(find.text('Log weight'), findsOneWidget);
    await t.tap(find.byKey(const Key('log-weight')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('weight-input')), '176.4');
    await t.tap(find.byKey(const Key('save-weight')));
    await t.pumpAndSettle();
    final w = await db
        .collection('users')
        .doc(uid)
        .collection('weights')
        .doc(today.id)
        .get();
    expect((w.data()!['kg'] as num), closeTo(80.0, 0.05));
    expect(find.text('Edit today'), findsOneWidget);
    expect(find.text('Today: 176.4 lb'), findsOneWidget);
  });

  testWidgets('editing today selects the old value so typing replaces it', (
    t,
  ) async {
    final db = await seed(weighInDaysAgo: [0]);
    await pumpProgress(t, db);
    await t.tap(find.byKey(const Key('log-weight')));
    await t.pumpAndSettle();
    final field = t.widget<TextField>(find.byKey(const Key('weight-input')));
    final value = field.controller!.value;
    expect(value.text, '176.4');
    expect(
      value.selection,
      const TextSelection(baseOffset: 0, extentOffset: 5),
    );
  });

  testWidgets('trend chart appears after a couple of weigh-ins', (t) async {
    final db = await seed(weighInDaysAgo: [0, 3, 6]);
    await pumpProgress(t, db);
    expect(find.byType(WeightChart), findsOneWidget);
    expect(find.text('176.4 lb'), findsOneWidget);
  });

  testWidgets('check-in waits for enough data and says how far along', (
    t,
  ) async {
    final db = await seed(loggedDays: 4, weighInDaysAgo: [0, 2]);
    await pumpProgress(t, db);
    await t.scrollUntilVisible(
      find.byKey(const Key('checkin-progress')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('So far: 4 of 10 days · 2 of 4 weigh-ins'),
      findsOneWidget,
    );
  });

  testWidgets('check-in offers learned maintenance; accepting saves it', (
    t,
  ) async {
    final db = await seed(loggedDays: 14, weighInDaysAgo: [0, 4, 8, 12]);
    await pumpProgress(t, db);
    await t.scrollUntilVisible(
      find.byKey(const Key('checkin-accept')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Flat weight on 2,400 a day: maintenance is ~2,400, not 2,800.
    expect(find.text('Your maintenance looks like 2,400.'), findsOneWidget);
    // In the person's units, in words.
    expect(find.textContaining('your weight held steady'), findsOneWidget);
    expect(find.textContaining(' kg'), findsNothing);
    await t.tap(find.byKey(const Key('checkin-accept')));
    await t.pumpAndSettle();
    final p = await profile(db);
    final goals = p['goals'] as Map, tdee = p['tdee'] as Map;
    expect((goals['calories'] as num).round(), 2400);
    expect(goals['mode'], 'maintain');
    expect(tdee['source'], 'adaptive');
    expect((tdee['estimate'] as num).round(), 2400);
    expect(find.byKey(const Key('checkin-card')), findsNothing);
  });

  testWidgets('averages count logged days only', (t) async {
    final db = await seed(loggedDays: 3, kcal: 2100);
    await pumpProgress(t, db);
    await t.scrollUntilVisible(
      find.byKey(const Key('days-logged')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2,100'), findsOneWidget);
    expect(find.textContaining('over 3 logged days'), findsOneWidget);
    expect(find.text('Days logged: 3 of the last 30'), findsOneWidget);
  });

  testWidgets('hide weight and calories hides those sections', (t) async {
    final db = await seed(
      profile: {
        ...tracker,
        'prefs': {'hide_weight': true, 'hide_calories': true},
      },
      loggedDays: 14,
      weighInDaysAgo: [0, 4, 8, 12],
    );
    await pumpProgress(t, db);
    expect(find.byKey(const Key('log-weight')), findsNothing);
    expect(find.byKey(const Key('checkin-card')), findsNothing);
    expect(find.textContaining('kcal'), findsNothing);
    expect(find.byKey(const Key('averages-card')), findsOneWidget);
  });

  testWidgets('today in progress is left out of averages and check-in', (
    t,
  ) async {
    final db = await seed(loggedDays: 3, kcal: 2100);
    await db.collection('users').doc(uid).collection('entries').add({
      'date': today.id,
      'meal': 'Breakfast',
      'name': 'Coffee',
      'servings': 1,
      'calories': 5.0,
      'nutrients': {'protein_g': 0},
      'planned': false,
      'logged_at': ts(today.start.add(const Duration(hours: 8))),
    });
    await pumpProgress(t, db);
    await t.scrollUntilVisible(
      find.byKey(const Key('days-logged')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2,100'), findsOneWidget);
    expect(find.text('Days logged: 4 of the last 30'), findsOneWidget);
  });
}

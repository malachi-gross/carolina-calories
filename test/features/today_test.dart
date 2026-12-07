import 'package:carolina_calories/design/components.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/today/today_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

final day = DayKey.today();
final now = day.start.add(const Duration(hours: 13));

Future<FakeFirebaseFirestore> seedDay({Map<String, Object?>? profile}) async {
  final db = FakeFirebaseFirestore();
  await db
      .collection('users')
      .doc(uid)
      .set(
        profile ??
            {
              'onboarded': true,
              'goals': {
                'calories': 2000,
                'protein_g': 150,
                'carbs_g': 200,
                'fat_g': 65,
              },
            },
      );
  final col = db.collection('users').doc(uid).collection('entries');
  Future<void> add(
    String id,
    String name,
    String meal,
    int hour, {
    double kcal = 300,
    double p = 20,
    bool planned = false,
  }) => col.doc(id).set({
    'date': day.id,
    'meal': meal,
    'name': name,
    'servings': 1,
    'calories': kcal,
    'nutrients': {'protein_g': p, 'carbs_g': 30, 'fat_g': 10},
    'planned': planned,
    'source': 'menu',
    'logged_at': ts(day.start.add(Duration(hours: hour))),
  });
  await add('oats', 'Oatmeal', 'Breakfast', 8, kcal: 250, p: 8);
  await add('chk', 'Five-Spice Chicken', 'Lunch', 12, kcal: 240, p: 36);
  await add(
    'steak',
    'Flank Steak',
    'Dinner',
    12,
    kcal: 400,
    p: 40,
    planned: true,
  );
  return db;
}

Future<Map<String, dynamic>?> entry(
  FakeFirebaseFirestore db,
  String id,
) async =>
    (await db.collection('users').doc(uid).collection('entries').doc(id).get())
        .data();

Future<void> pumpToday(WidgetTester t, FakeFirebaseFirestore db) async {
  await pumpScreen(t, const TodayScreen(), fakeApp(db, now: now));
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('groups by meal, totals only what was eaten', (t) async {
    final db = await seedDay();
    await pumpToday(t, db);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('BREAKFAST'), findsOneWidget);
    expect(find.text('LUNCH'), findsOneWidget);
    // 250 + 240 eaten; the planned steak isn't counted.
    expect(
      find.text('490 of 2,000 kcal · 1,510 left · 400 planned'),
      findsOneWidget,
    );
    await t.scrollUntilVisible(
      find.text('Flank Steak'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('mark-eaten-steak')), findsOneWidget);
  });

  testWidgets('Mark eaten turns a plan into a log', (t) async {
    final db = await seedDay();
    await pumpToday(t, db);
    await t.scrollUntilVisible(
      find.byKey(const Key('mark-eaten-steak')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.byKey(const Key('mark-eaten-steak')));
    await t.pumpAndSettle();
    expect((await entry(db, 'steak'))!['planned'], isFalse);
    expect(find.byKey(const Key('mark-eaten-steak')), findsNothing);
    expect(find.textContaining('890 of 2,000 kcal'), findsOneWidget);
  });

  testWidgets('edit sheet changes servings and meal', (t) async {
    final db = await seedDay();
    await pumpToday(t, db);
    await t.tap(find.text('Oatmeal'));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('More servings'));
    await t.pump();
    await t.tap(find.widgetWithText(FilterPill, 'Snack'));
    await t.pump();
    await t.tap(find.byKey(const Key('entry-save')));
    await t.pumpAndSettle();
    final e = (await entry(db, 'oats'))!;
    expect(e['servings'], 1.5);
    expect(e['meal'], 'Snack');
    expect(find.text('SNACKS'), findsOneWidget);
  });

  testWidgets('swipe deletes with Undo', (t) async {
    final db = await seedDay();
    await pumpToday(t, db);
    await t.drag(find.text('Oatmeal'), const Offset(-500, 0));
    await t.pumpAndSettle();
    expect(await entry(db, 'oats'), isNull);
    expect(find.text('Oatmeal'), findsNothing);
    expect(find.text('Deleted Oatmeal'), findsOneWidget);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect((await entry(db, 'oats'))!['name'], 'Oatmeal');
    expect(find.text('Oatmeal'), findsOneWidget);
  });

  testWidgets('hide calories and goals: no kcal anywhere', (t) async {
    final db = await seedDay(
      profile: {
        'onboarded': true,
        'goals': {'calories': 2000},
        'prefs': {'hide_calories': true, 'hide_goals': true},
      },
    );
    await pumpToday(t, db);
    expect(find.byKey(const Key('today-summary')), findsNothing);
    expect(find.textContaining('kcal'), findsNothing);
    expect(find.text('36g P'), findsOneWidget);
  });

  testWidgets('empty day points to Dining; earlier days are browsable', (
    t,
  ) async {
    final db = FakeFirebaseFirestore();
    await pumpToday(t, db);
    expect(find.text('Nothing logged yet'), findsOneWidget);
    expect(find.text('Browse menus'), findsOneWidget);
    await t.tap(find.byTooltip('Previous day'));
    await t.pumpAndSettle();
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Nothing logged'), findsOneWidget);
  });
}

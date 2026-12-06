import 'package:carolina_calories/features/dining/dining_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'log_flow_test.dart' show now, seed;

void main() {
  testWidgets('no calorie goal: no plate fits a 650-kcal default here', (
    t,
  ) async {
    final db = await seed();
    await pumpScreen(t, const DiningScreen(), fakeApp(db, now: now));
    expect(find.text('Picks for you'), findsOneWidget);
    expect(find.text('Log plate'), findsNothing);
    // Without a goal the meter's reference says it's a standard day.
    expect(
      find.text(
        'Diamonds fill against a typical lunch: 35% of a 2,000-calorie day. '
        'Set a goal in Me to make it yours.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('picks offer Log plate; it logs every item into Lunch', (
    t,
  ) async {
    final db = await seed();
    await db.collection('users').doc(uid).set({
      'onboarded': true,
      // Lunch gets 0.35/0.75 of the day: ~760 kcal, which the chicken and
      // the burger (240 + 520) fill within ±10%.
      'goals': {'calories': 1630},
    });
    await pumpScreen(t, const DiningScreen(), fakeApp(db, now: now));

    expect(find.text('Picks for you'), findsOneWidget);
    expect(find.text('Lunch is on.'), findsOneWidget);
    expect(
      find.text(
        'Diamonds fill against a typical lunch for you: 35% of your daily '
        'targets.',
      ),
      findsOneWidget,
    );
    final logPlate = find.text('Log plate');
    expect(logPlate, findsWidgets);
    await t.tap(logPlate.first);
    await t.pumpAndSettle();

    final es = await entries(db);
    expect(es.map((e) => e['name']), {'Five-Spice Chicken', 'Cheeseburger'});
    expect(
      es.every((e) => e['meal'] == 'Lunch' && e['planned'] == false),
      isTrue,
    );
    expect(find.textContaining('Logged'), findsOneWidget);
  });

  testWidgets('chains are listed with their verification status', (t) async {
    final db = await seed();
    await db.collection('static_menus').doc('chick-fil-a').set({
      'location': 'chick-fil-a',
      'location_name': 'Chick-fil-A',
      'venue': 'Lenoir Hall',
      'source': {'name': 'Legacy data'},
      'sections': <Object>[],
    });
    await pumpScreen(t, const DiningScreen(), fakeApp(db, now: now));
    await t.scrollUntilVisible(
      find.text('Chick-fil-A'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Lenoir Hall · Unverified nutrition'), findsOneWidget);
  });

  testWidgets('“You’re at Chase” pins the hall when location hints are on', (
    t,
  ) async {
    final db = await seed();
    await db.collection('users').doc(uid).set({
      'onboarded': true,
      'prefs': {'location_hints': true},
    });
    await pumpScreen(
      t,
      const DiningScreen(),
      fakeApp(
        db,
        now: now,
        location: FakeLocation((lat: 35.90594, lng: -79.04559)),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('YOU’RE AT CHASE'), findsOneWidget);
    expect(find.text('Lunch menu'), findsOneWidget);
    expect(find.text('Pin the hall you’re in'), findsNothing);
  });

  testWidgets('no pin away from a hall, and the opt-in is offered when off', (
    t,
  ) async {
    final db = await seed();
    await pumpScreen(
      t,
      const DiningScreen(),
      fakeApp(db, now: now, location: FakeLocation((lat: 35.9, lng: -79.0))),
    );
    expect(find.textContaining('YOU’RE AT'), findsNothing);
    await t.scrollUntilVisible(
      find.text('Pin the hall you’re in'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pin the hall you’re in'), findsOneWidget);
  });
}

import 'package:carolina_calories/design/components.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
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

  testWidgets('places group by building; chains get their hours there', (
    t,
  ) async {
    final db = await seed();
    final open = now.subtract(const Duration(hours: 2));
    final day = DayKey.of(now).id;
    await db.collection('hours').doc(day).set({
      'date': day,
      'locations': [
        {
          'slug': 'chick-fil-a',
          'name': 'Chick-fil-A',
          'venue': 'Lenoir Hall',
          'periods': [
            {
              'name': 'Open',
              'starts_at': open,
              'ends_at': open.add(const Duration(hours: 10)),
            },
          ],
        },
      ],
    });
    for (final (slug, name, venue, source) in [
      ('chick-fil-a', 'Chick-fil-A', 'Lenoir Hall', {'name': 'Legacy data'}),
      (
        'subway',
        'Subway',
        'Chase Hall',
        {'name': 'Subway', 'url': 'https://s', 'as_of': '2026-10'},
      ),
      (
        'alpaca-peruvian-chicken',
        'Alpaca Peruvian Chicken',
        'Brinkhous-Bullitt Building: The Beach Cafe',
        {'name': 'Estimated', 'kind': 'estimate'},
      ),
    ]) {
      await db.collection('static_menus').doc(slug).set({
        'location': slug,
        'location_name': name,
        'venue': venue,
        'source': source,
        'sections': <Object>[],
      });
    }
    await pumpScreen(t, const DiningScreen(), fakeApp(db, now: now));
    // The vertical list (the picks carousel is a Scrollable too).
    final list = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );

    // No separate Chains section: each chain sits in its building.
    expect(find.text('Chains'), findsNothing);
    await t.scrollUntilVisible(find.text('LENOIR HALL'), 200, scrollable: list);
    final cfa = find.byKey(const ValueKey('place-chick-fil-a'));
    expect(t.widget<HallRow>(cfa).status, HallStatus.open);
    expect(t.widget<HallRow>(cfa).detail, startsWith('Open until'));
    expect(t.widget<HallRow>(cfa).detail, contains('Same menu every day'));
    expect(find.textContaining('Unverified nutrition'), findsOneWidget);
    // Subway shares Chase Hall's card with Chase.
    await t.scrollUntilVisible(find.text('CHASE HALL'), -200, scrollable: list);
    await t.scrollUntilVisible(find.text('Subway'), 200, scrollable: list);
    expect(
      find.text('No hours posted today · Same menu every day'),
      findsOneWidget,
    );
    // Alpaca has no hours today, so its building folds under Closed now.
    await t.scrollUntilVisible(
      find.text('The Beach Cafe'),
      200,
      scrollable: list,
    );
    expect(find.text('CLOSED NOW'), findsOneWidget);
    expect(find.text('No hours posted today'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('place-alpaca-peruvian-chicken')),
      findsNothing,
    );
    await t.tap(find.text('The Beach Cafe'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Same menu every day · Estimated nutrition'),
      findsOneWidget,
    );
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

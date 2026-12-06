import 'package:carolina_calories/data/models/dining.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/dining/chain_screen.dart';
import 'package:carolina_calories/features/dining/hall_screen.dart';
import 'package:carolina_calories/features/log/log_actions.dart'
    show undoWindow;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// Noon campus time today, so Lunch is on and Dinner is ahead.
final now = DayKey.today().start.add(const Duration(hours: 12));

Map<String, dynamic> item(
  String id,
  String name, {
  double? kcal,
  double? p,
  double? c,
  double? f,
  List<String> tags = const [],
  List<String> allergens = const [],
}) => {
  'id': id,
  'name': name,
  'calories': kcal,
  'protein_g': p,
  'carbs_g': c,
  'fat_g': f,
  'serving_size': '1 each',
  'tags': tags,
  'allergens': allergens,
};

Future<FakeFirebaseFirestore> seed() async {
  final db = FakeFirebaseFirestore();
  final day = DayKey.of(now);
  const h = Duration(hours: 1);
  await db.collection('menus').doc(Menu.docId('chase', day)).set({
    'location': 'chase',
    'location_name': 'Chase',
    'venue': 'Chase Hall',
    'date': day.id,
    'closed': false,
    'complete': true,
    'meals': [
      {
        'name': 'Lunch',
        'starts_at': ts(now.subtract(h)),
        'ends_at': ts(now.add(h * 2)),
        'stations': [
          {
            'name': 'The Kitchen Table',
            'items': [
              item('chk', 'Five-Spice Chicken', kcal: 240, p: 36, c: 4, f: 9),
              item(
                'rice',
                'Jasmine Rice',
                kcal: 200,
                p: 4,
                c: 44,
                f: 0,
                tags: ['vegan'],
              ),
            ],
          },
          {
            'name': 'Grill',
            'items': [
              item(
                'burger',
                'Cheeseburger',
                kcal: 520,
                p: 28,
                c: 38,
                f: 27,
                allergens: ['milk', 'wheat'],
              ),
            ],
          },
        ],
      },
      {
        'name': 'Dinner',
        'starts_at': ts(now.add(h * 5)),
        'ends_at': ts(now.add(h * 8)),
        'stations': [
          {
            'name': 'Grill',
            'items': [item('steak', 'Flank Steak', kcal: 300, p: 40)],
          },
        ],
      },
    ],
  });
  await db.collection('recipes').doc('chk').set({
    'name': 'Five-Spice Chicken',
    'source': 'unc',
    'serving_size': '4 oz',
    'calories': 240,
    'nutrients': {'protein_g': 36, 'carbs_g': 4, 'fat_g': 9, 'sodium_mg': 410},
    'ingredients': 'Chicken, five-spice, soy sauce',
    'allergens': ['soy'],
    'tags': <String>[],
  });
  return db;
}

/// The Chase menu with every station open (see collapsible_test for the
/// collapsed defaults).
Future<void> pumpHall(WidgetTester t, FakeFirebaseFirestore db) async {
  await pumpScreen(t, const HallScreen(slug: 'chase'), fakeApp(db, now: now));
  await expandAll(t);
}

void main() {
  testWidgets('swipe logs one serving into Lunch, and Undo removes it', (
    t,
  ) async {
    final db = await seed();
    await pumpHall(t, db);
    expect(find.text('Five-Spice Chicken'), findsOneWidget);

    await t.drag(find.text('Five-Spice Chicken'), const Offset(300, 0));
    await t.pumpAndSettle();

    var es = await entries(db);
    expect(es, hasLength(1));
    expect(es.single['name'], 'Five-Spice Chicken');
    expect(es.single['meal'], 'Lunch');
    expect(es.single['servings'], 1);
    expect(es.single['planned'], isFalse);
    expect(es.single['source'], 'menu');
    expect(es.single['location'], 'chase');
    // The full recipe came through, not just the summary.
    expect((es.single['nutrients'] as Map)['sodium_mg'], 410);
    // The row is still there: the menu never jumps.
    expect(find.text('Five-Spice Chicken'), findsOneWidget);

    expect(find.text('Logged Five-Spice Chicken'), findsOneWidget);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    es = await entries(db);
    expect(es, isEmpty);
  });

  testWidgets('the Undo bar times out and the log stays', (t) async {
    final db = await seed();
    await pumpHall(t, db);
    await t.drag(find.text('Five-Spice Chicken'), const Offset(300, 0));
    await t.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    expect(find.text('Undo'), findsOneWidget, reason: 'time to reach it');
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    expect(await entries(db), hasLength(1));
  });

  testWidgets('the Undo window grows with large text', (t) async {
    late Duration normal, large;
    Widget probe(double scale, void Function(Duration) out) => MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: Builder(
        builder: (c) {
          out(undoWindow(c));
          return const SizedBox();
        },
      ),
    );
    await t.pumpWidget(probe(1, (d) => normal = d));
    await t.pumpWidget(probe(2, (d) => large = d));
    expect(normal, const Duration(seconds: 8));
    expect(large, const Duration(seconds: 10));
  });

  testWidgets('item sheet: stepper scales, Plan for Dinner plans it', (
    t,
  ) async {
    final db = await seed();
    await pumpHall(t, db);

    await t.tap(find.text('Five-Spice Chicken'));
    await t.pumpAndSettle();
    expect(find.text('Serving: 4 oz'), findsOneWidget);
    expect(find.text('410 mg'), findsOneWidget); // sodium from recipes/
    await t.scrollUntilVisible(
      find.text('Chicken, five-spice, soy sauce'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Chicken, five-spice, soy sauce'), findsOneWidget);

    await t.tap(find.bySemanticsLabel('More servings'));
    await t.pump();
    expect(find.text('1½ servings'), findsOneWidget);
    expect(find.text('360'), findsWidgets); // 240 × 1.5, live

    await t.tap(find.text('Plan for Dinner'));
    await t.pumpAndSettle();

    final es = await entries(db);
    expect(es.single['planned'], isTrue);
    expect(es.single['meal'], 'Dinner');
    expect(es.single['servings'], 1.5);
    expect(find.text('Planned for Dinner: Five-Spice Chicken'), findsOneWidget);
  });

  testWidgets('long-press builds a plate with running totals; Log all', (
    t,
  ) async {
    final db = await seed();
    await pumpHall(t, db);

    await t.longPress(find.text('Five-Spice Chicken'));
    await t.pumpAndSettle();
    expect(find.text('Your plate · 1 item'), findsOneWidget);
    // While building, a tap adds instead of opening the sheet.
    await t.tap(find.text('Jasmine Rice'));
    await t.pumpAndSettle();
    expect(find.text('Your plate · 2 items'), findsOneWidget);
    expect(find.text('440'), findsOneWidget); // 240 + 200 kcal

    await t.tap(find.text('Log all'));
    await t.pumpAndSettle();
    final es = await entries(db);
    expect(es.map((e) => e['name']), {'Five-Spice Chicken', 'Jasmine Rice'});
    expect(
      es.every((e) => e['planned'] == false && e['meal'] == 'Lunch'),
      isTrue,
    );
    expect(find.textContaining('Your plate'), findsNothing);
  });

  testWidgets('plate can be planned for the next meal', (t) async {
    final db = await seed();
    await pumpHall(t, db);
    await t.longPress(find.text('Cheeseburger'));
    await t.pumpAndSettle();
    await t.tap(find.text('Plan for Dinner'));
    await t.pumpAndSettle();
    final es = await entries(db);
    expect(es.single['planned'], isTrue);
    expect(es.single['meal'], 'Dinner');
  });

  testWidgets('filter pills: high protein and diet tags', (t) async {
    final db = await seed();
    await pumpHall(t, db);

    await t.tap(find.text('High protein'));
    await t.pumpAndSettle();
    expect(find.text('Five-Spice Chicken'), findsOneWidget);
    expect(find.text('Cheeseburger'), findsOneWidget);
    expect(find.text('Jasmine Rice'), findsNothing);

    await t.tap(find.text('High protein'));
    await t.tap(find.text('Vegan'));
    await t.pumpAndSettle();
    expect(find.text('Jasmine Rice'), findsOneWidget);
    expect(find.text('Five-Spice Chicken'), findsNothing);
  });

  testWidgets('My filters hides my allergens when the person has some', (
    t,
  ) async {
    final db = await seed();
    await db.collection('users').doc(uid).set({
      'onboarded': true,
      'prefs': {
        'allergens': ['milk'],
      },
    });
    await pumpHall(t, db);
    // Flagged, not hidden, by default.
    expect(find.text('Contains milk'), findsOneWidget);
    await t.tap(find.text('My filters'));
    await t.pumpAndSettle();
    expect(find.text('Cheeseburger'), findsNothing);
  });

  testWidgets('switching meal tabs shows dinner', (t) async {
    final db = await seed();
    await pumpHall(t, db);
    await t.tap(find.text('Dinner'));
    await t.pumpAndSettle();
    // A new meal starts collapsed again.
    expect(find.text('Flank Steak'), findsNothing);
    await expandAll(t);
    expect(find.text('Flank Steak'), findsOneWidget);
    expect(find.text('Jasmine Rice'), findsNothing);
  });

  testWidgets('chain menu shows its source; Chick-fil-A is unverified', (
    t,
  ) async {
    final db = FakeFirebaseFirestore();
    await db.collection('static_menus').doc('chick-fil-a').set({
      'location': 'chick-fil-a',
      'location_name': 'Chick-fil-A',
      'venue': 'Lenoir Hall',
      'source': {'name': 'Legacy data, not yet re-verified', 'url': null},
      'notes': 'Re-verify before relying on them.',
      'sections': [
        {
          'name': 'Entrées',
          'items': [item('cfa-nuggets', 'Nuggets 8 ct', kcal: 250, p: 27)],
        },
      ],
    });
    await db.collection('static_menus').doc('subway').set({
      'location': 'subway',
      'location_name': 'Subway',
      'venue': 'Chase Hall',
      'source': {
        'name': 'Subway U.S. Nutrition Information',
        'url': 'https://www.subway.com',
        'as_of': '2026-10',
      },
      'sections': [
        {
          'name': '6" Subs',
          'items': [item('sub', 'Turkey 6" Sub', kcal: 270, p: 18)],
        },
      ],
    });

    await pumpScreen(
      t,
      const ChainScreen(slug: 'chick-fil-a'),
      fakeApp(db, now: now),
    );
    expect(find.text('Unverified nutrition'), findsOneWidget);
    expect(
      find.text('Source: Legacy data, not yet re-verified'),
      findsOneWidget,
    );
    expect(find.text('Re-verify before relying on them.'), findsOneWidget);

    await expandAll(t);
    await t.drag(find.text('Nuggets 8 ct'), const Offset(300, 0));
    await t.pumpAndSettle();
    final es = await entries(db);
    expect(es.single['source'], 'static');
    expect(es.single['location'], 'chick-fil-a');

    await pumpScreen(
      t,
      const ChainScreen(slug: 'subway'),
      fakeApp(db, now: now),
    );
    expect(find.text('Official nutrition · as of Oct 2026'), findsOneWidget);
  });
}

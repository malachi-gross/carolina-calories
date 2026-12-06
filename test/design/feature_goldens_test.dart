import 'package:carolina_calories/data/models/dining.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/domain/food/meals.dart';
import 'package:carolina_calories/domain/nutrition/energy.dart';
import 'package:carolina_calories/domain/nutrition/goals.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/dining/chain_screen.dart';
import 'package:carolina_calories/features/dining/item_sheet.dart';
import 'package:carolina_calories/features/dining/menu_body.dart';
import 'package:carolina_calories/features/log/log_actions.dart';
import 'package:carolina_calories/features/onboarding/onboarding_flow.dart';
import 'package:carolina_calories/features/progress/progress_screen.dart';
import 'package:carolina_calories/features/today/today_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/harness.dart';

const chicken = MenuItem(
  id: 'chk',
  name: 'Asian Five-Spice Chicken Breast',
  calories: 240,
  proteinG: 36,
  carbsG: 4,
  fatG: 9,
  servingSize: '4 oz',
  tags: ['halal', 'made-without-gluten'],
  allergens: ['soy'],
);

const rice = MenuItem(
  id: 'rice',
  name: 'Jasmine Rice',
  calories: 200,
  proteinG: 4,
  carbsG: 44,
  fatG: 0,
  tags: ['vegan'],
);

Future<void> shoot(
  WidgetTester t,
  Size size,
  ThemeData theme,
  Widget child, {
  List<Override> overrides = const [],
}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: Scaffold(body: child),
      ),
    ),
  );
  await t.pump(const Duration(seconds: 1));
}

final goldenDay = DayKey.of(DateTime(2026, 12, 5, 12));
final goldenNow = goldenDay.start.add(const Duration(hours: 13));

/// A day with breakfast and lunch eaten and dinner planned, plus three
/// weeks of history steady at 2,400 kcal with flat weigh-ins.
Future<FakeFirebaseFirestore> goldenDb() async {
  final db = FakeFirebaseFirestore();
  final user = db.collection('users').doc(uid);
  await user.set({
    'onboarded': true,
    'intent': 'track',
    'birth_year': 2000,
    'height_cm': 178.0,
    'sex': 'male',
    'activity_level': 'light',
    'goals': {
      'mode': 'maintain',
      'calories': 2800.0,
      'protein_g': 150.0,
      'carbs_g': 330.0,
      'fat_g': 90.0,
      'rate_kg_per_week': 0.0,
    },
    'tdee': {'estimate': 2800.0, 'source': 'formula'},
  });
  final entries = user.collection('entries');
  Future<void> add(
    String name,
    String meal,
    int hour,
    double kcal,
    double p, {
    bool planned = false,
    DayKey? day,
  }) {
    final d = day ?? goldenDay;
    return entries.add({
      'date': d.id,
      'meal': meal,
      'name': name,
      'servings': 1,
      'calories': kcal,
      'nutrients': {'protein_g': p, 'carbs_g': kcal / 8, 'fat_g': kcal / 40},
      'planned': planned,
      'source': 'menu',
      'location_name': 'Chase',
      'logged_at': ts(d.start.add(Duration(hours: hour))),
    });
  }

  await add('Steel-Cut Oatmeal', 'Breakfast', 8, 250, 8);
  await add('Scrambled Eggs', 'Breakfast', 8, 180, 12);
  await add('Asian Five-Spice Chicken Breast', 'Lunch', 12, 240, 36);
  await add('Jasmine Rice', 'Lunch', 12, 200, 4);
  await add('Flank Steak', 'Dinner', 18, 400, 40, planned: true);
  for (var i = 1; i < 21; i++) {
    await add('Day $i', 'Lunch', 12, 2400, 120, day: goldenDay.addDays(-i));
  }
  for (final ago in [0, 4, 8, 12, 16, 20]) {
    final d = goldenDay.addDays(-ago);
    await user.collection('weights').doc(d.id).set({
      'kg': 80.0 + (ago % 8 == 0 ? 0.3 : -0.2),
      'logged_at': ts(d.start),
    });
  }
  return db;
}

void main() {
  for (final (name, theme) in [
    ('light', CcTheme.light()),
    ('dark', CcTheme.dark()),
  ]) {
    group(name, () {
      testWidgets('item sheet', (t) async {
        final db = FakeFirebaseFirestore();
        await db.collection('recipes').doc('chk').set({
          'name': chicken.name,
          'calories': 240,
          'serving_size': '4 oz',
          'nutrients': {
            'protein_g': 36,
            'carbs_g': 4,
            'fat_g': 9,
            'saturated_fat_g': 2.5,
            'sodium_mg': 410,
            'cholesterol_mg': 95,
          },
          'allergens': ['soy'],
          'tags': ['halal'],
        });
        await db.collection('users').doc(uid).set({
          'prefs': {
            'allergens': ['soy'],
          },
        });
        await shoot(
          t,
          const Size(390, 760),
          theme,
          const ItemSheet(
            item: chicken,
            station: 'The Kitchen Table',
            place: LogPlace(location: 'chase', locationName: 'Chase'),
            targets: LogTargets(
              logSlot: MealSlot.lunch,
              planSlot: MealSlot.dinner,
            ),
          ),
          overrides: fakeApp(db, now: DateTime(2026, 12, 5, 12)),
        );
        await expectLater(
          find.byType(ItemSheet),
          matchesGoldenFile('goldens/item_sheet_$name.png'),
        );
      });

      testWidgets('plate bar', (t) async {
        await shoot(
          t,
          const Size(390, 220),
          theme,
          Align(
            alignment: Alignment.bottomCenter,
            child: PlateBar(
              items: const [chicken, rice],
              hideCalories: false,
              planLabel: 'Dinner',
              onLog: () {},
              onPlan: () {},
              onClear: () {},
            ),
          ),
        );
        await expectLater(
          find.byType(PlateBar),
          matchesGoldenFile('goldens/plate_bar_$name.png'),
        );
      });

      testWidgets('goal summary with floor and pace notes', (t) async {
        final result = computeGoals(
          const GoalInput(
            weightKg: 56,
            heightCm: 157,
            birthYear: 1996,
            sex: Sex.male,
            activity: ActivityLevel.sedentary,
            mode: GoalMode.lose,
            rateKgPerWeek: 0.68,
          ),
          currentYear: 2026,
        );
        expect(result.floorApplied, isTrue);
        expect(result.rateCapped, isTrue);
        await shoot(
          t,
          const Size(390, 360),
          theme,
          Padding(
            padding: const EdgeInsets.all(16),
            child: GoalSummary(result: result, metric: false),
          ),
        );
        await expectLater(
          find.byType(GoalSummary),
          matchesGoldenFile('goldens/goal_summary_$name.png'),
        );
      });

      testWidgets('chain source cards', (t) async {
        await shoot(
          t,
          const Size(390, 330),
          theme,
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                ChainSourceCard(
                  menu: StaticMenu(
                    location: 'subway',
                    locationName: 'Subway',
                    source: MenuSource(
                      name: 'Subway U.S. Nutrition Information (October 2026)',
                      url: 'https://www.subway.com',
                      asOf: '2026-10',
                    ),
                    notes: '6-inch values: a footlong is 2 servings.',
                  ),
                ),
                SizedBox(height: 12),
                ChainSourceCard(
                  menu: StaticMenu(
                    location: 'chick-fil-a',
                    locationName: 'Chick-fil-A',
                    source: MenuSource(
                      name: 'Legacy data, not yet re-verified',
                    ),
                    notes: 'Re-verify before relying on them.',
                  ),
                ),
              ],
            ),
          ),
        );
        await expectLater(
          find.byType(Column).first,
          matchesGoldenFile('goldens/chain_source_$name.png'),
        );
      });
      testWidgets('today: meter and entry rows', (t) async {
        final db = await goldenDb();
        await shoot(
          t,
          const Size(390, 1100),
          theme,
          const TodayScreen(),
          overrides: fakeApp(db, now: goldenNow),
        );
        // The first frame reads the real clock until the pinned one arrives;
        // let the day switch, the entries load and the meter fill settle.
        for (var i = 0; i < 5; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
        await expectLater(
          find.byType(TodayScreen),
          matchesGoldenFile('goldens/today_$name.png'),
        );
      });

      testWidgets('progress: check-in card', (t) async {
        final db = await goldenDb();
        await shoot(
          t,
          const Size(390, 1300),
          theme,
          const ProgressScreen(),
          overrides: fakeApp(db, now: goldenNow),
        );
        for (var i = 0; i < 5; i++) {
          await t.pump(const Duration(milliseconds: 200));
        }
        expect(find.byKey(const Key('checkin-card')), findsOneWidget);
        await expectLater(
          find.byKey(const Key('checkin-card')),
          matchesGoldenFile('goldens/checkin_$name.png'),
        );
        await expectLater(
          find.byType(ProgressScreen),
          matchesGoldenFile('goldens/progress_$name.png'),
        );
      });
    });
  }
}

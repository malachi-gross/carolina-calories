import 'package:carolina_calories/data/providers.dart';
import 'package:carolina_calories/design/components/cap_scale.dart';
import 'package:carolina_calories/domain/food/meals.dart';
import 'package:carolina_calories/features/dining/dining_screen.dart';
import 'package:carolina_calories/features/dining/hall_screen.dart';
import 'package:carolina_calories/features/dining/item_sheet.dart';
import 'package:carolina_calories/features/log/log_actions.dart';
import 'package:carolina_calories/features/me/me_screen.dart';
import 'package:carolina_calories/features/progress/progress_screen.dart';
import 'package:carolina_calories/features/today/today_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../design/feature_goldens_test.dart' show chicken, goldenDb, goldenNow;
import 'harness.dart';
import 'log_flow_test.dart' as dining;

/// iOS's largest accessibility size is about 3.1x. Every tab must lay out
/// without overflow there (overflow fails a widget test).
const largest = 3.1;

Future<void> pumpLarge(
  WidgetTester t,
  Widget screen,
  List<Override> overrides,
) async {
  t.platformDispatcher.textScaleFactorTestValue = largest;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  // The app clamps in MaterialApp.builder; mirror that here.
  await pumpScreen(t, CapScale(max: CapScale.app, child: screen), overrides);
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

/// Scrolls the whole screen so every row gets laid out at least once.
Future<void> scrollThrough(WidgetTester t) async {
  final list = find.byType(Scrollable).first;
  for (var i = 0; i < 12; i++) {
    await t.drag(list, const Offset(0, -400));
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('Today at the largest text size', (t) async {
    final db = await goldenDb();
    await pumpLarge(t, const TodayScreen(), fakeApp(db, now: goldenNow));
    await scrollThrough(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('Progress at the largest text size', (t) async {
    final db = await goldenDb();
    await pumpLarge(t, const ProgressScreen(), fakeApp(db, now: goldenNow));
    await scrollThrough(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('Me at the largest text size', (t) async {
    final db = await goldenDb();
    await pumpLarge(t, const MeScreen(), [
      ...fakeApp(db, now: goldenNow),
      authStateProvider.overrideWith((_) => Stream.value(null)),
    ]);
    await scrollThrough(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('Dining with picks at the largest text size', (t) async {
    final db = await dining.seed();
    await db.collection('users').doc(uid).set({
      'onboarded': true,
      'goals': {'calories': 1630},
    });
    await pumpLarge(t, const DiningScreen(), fakeApp(db, now: dining.now));
    // Pick-card buttons keep their label inside the button, on one line.
    final label = find.text('Log plate').first;
    final button = find.ancestor(
      of: label,
      matching: find.byType(FilledButton),
    );
    final inner = t.getRect(label), outer = t.getRect(button);
    expect(outer.contains(inner.topLeft), isTrue);
    expect(outer.contains(inner.bottomRight), isTrue);
    await scrollThrough(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('Hall menu at the largest text size', (t) async {
    final db = await dining.seed();
    await pumpLarge(
      t,
      const HallScreen(slug: 'chase'),
      fakeApp(db, now: dining.now),
    );
    await scrollThrough(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('Item sheet at the largest text size', (t) async {
    final db = await goldenDb();
    await pumpLarge(
      t,
      const Scaffold(
        body: ItemSheet(
          item: chicken,
          station: 'The Kitchen Table',
          place: LogPlace(location: 'chase', locationName: 'Chase'),
          targets: LogTargets(
            logSlot: MealSlot.lunch,
            planSlot: MealSlot.dinner,
          ),
        ),
      ),
      fakeApp(db, now: goldenNow),
    );
    expect(t.takeException(), isNull);
  });

  test('headline cap is below the app cap', () {
    expect(CapScale.headline, lessThan(CapScale.app));
    expect(CapScale.tabBar, lessThan(CapScale.headline));
  });
}

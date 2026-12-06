import 'package:carolina_calories/design/components.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/dining/dining_providers.dart';
import 'package:carolina_calories/features/dining/dining_screen.dart';
import 'package:carolina_calories/features/log/day_data.dart';
import 'package:carolina_calories/features/progress/progress_screen.dart';
import 'package:carolina_calories/features/today/today_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'log_flow_test.dart' show now, seed;

final offline = FirebaseException(
  plugin: 'cloud_firestore',
  code: 'unavailable',
);
final denied = FirebaseException(
  plugin: 'cloud_firestore',
  code: 'permission-denied',
);

void main() {
  test('offline errors are told apart from real failures', () {
    expect(isOfflineError(offline), isTrue);
    expect(isOfflineError(denied), isFalse);
    expect(isOfflineError(StateError('x')), isFalse);
    expect(failedText('save your weight', denied), contains('Couldn’t save'));
    expect(failedText('save your weight', offline), contains('offline'));
  });

  testWidgets('Dining: a failed load says so plainly and retries', (t) async {
    final db = await seed();
    var calls = 0;
    await pumpScreen(t, const DiningScreen(), [
      ...fakeApp(db, now: now),
      hoursProvider.overrideWith((ref, day) {
        calls++;
        return Stream.error(denied);
      }),
    ]);
    await t.pumpAndSettle();
    expect(find.text('Couldn’t load menus'), findsOneWidget);
    expect(find.textContaining('permission-denied'), findsNothing);
    await t.tap(find.byKey(const Key('retry')));
    await t.pumpAndSettle();
    expect(calls, 2);
  });

  testWidgets('Dining: offline with saved menus shows a quiet note', (t) async {
    final db = await seed();
    await pumpScreen(t, const DiningScreen(), [
      ...fakeApp(db, now: now),
      diningOfflineProvider.overrideWith((ref, day) => Stream.value(true)),
    ]);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('offline-note')), findsOneWidget);
  });

  testWidgets('Dining: offline with nothing saved', (t) async {
    final db = FakeFirebaseFirestore();
    await pumpScreen(t, const DiningScreen(), [
      ...fakeApp(db, now: now),
      diningOfflineProvider.overrideWith((ref, day) => Stream.value(true)),
    ]);
    await t.pumpAndSettle();
    expect(find.text('You’re offline'), findsOneWidget);
    expect(find.text('No menus yet today'), findsNothing);
  });

  testWidgets('Today: a log that won’t load isn’t "nothing logged"', (t) async {
    final db = await seed();
    await pumpScreen(t, const TodayScreen(), [
      ...fakeApp(db, now: now),
      entriesForDayProvider.overrideWith(
        (ref, DayKey day) => Stream.error(offline),
      ),
    ]);
    await t.pumpAndSettle();
    expect(find.text('You’re offline'), findsOneWidget);
    expect(find.text('Nothing logged yet'), findsNothing);
  });

  testWidgets('Progress: an error ends the spinner', (t) async {
    final db = await seed();
    await pumpScreen(t, const ProgressScreen(), [
      ...fakeApp(db, now: now),
      historyProvider.overrideWith((ref) => Stream.error(denied)),
    ]);
    await t.pumpAndSettle();
    expect(find.text('Couldn’t load your progress'), findsOneWidget);
    expect(find.byType(DiamondLoader), findsNothing);
  });
}

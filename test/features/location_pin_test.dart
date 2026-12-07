import 'package:carolina_calories/data/providers.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/domain/dining/places.dart';
import 'package:carolina_calories/features/dining/dining_screen.dart';
import 'package:carolina_calories/features/me/me_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'log_flow_test.dart' show now, seed;
import 'me_test.dart' show readProfile;

const atChase = (lat: 35.90594, lng: -79.04559);
const onPolkPlace = (lat: 35.9113, lng: -79.0510);

Future<FakeFirebaseFirestore> seedWithHints({bool on = true}) async {
  final db = await seed();
  await db.collection('users').doc(uid).set({
    'onboarded': true,
    'prefs': {'location_hints': on},
  });
  return db;
}

Future<void> pumpDining(
  WidgetTester t,
  FakeFirebaseFirestore db,
  FakeLocation location, {
  ThemeData? theme,
}) async {
  await pumpScreen(
    t,
    const DiningScreen(),
    fakeApp(db, now: now, location: location),
    theme: theme,
  );
  await t.pump(const Duration(milliseconds: 100));
}

/// The app goes to the background and comes back.
Future<void> backgroundAndResume(WidgetTester t) async {
  for (final s in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(s);
    await t.pump();
  }
  await t.pump(const Duration(milliseconds: 100));
}

Future<void> scrollToFind(WidgetTester t, Finder f) =>
    t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);

final pin = find.text('YOU’RE AT CHASE');

void main() {
  group('Dining', () {
    testWidgets('pins the hall you’re in, in light and dark', (t) async {
      for (final theme in [CcTheme.light(), CcTheme.dark()]) {
        final db = await seedWithHints();
        await pumpDining(t, db, FakeLocation(atChase), theme: theme);
        expect(pin, findsOneWidget);
        expect(find.text('Lunch menu'), findsOneWidget);
        expect(find.byKey(const Key('location-opt-in')), findsNothing);
        expect(find.byKey(const Key('location-blocked')), findsNothing);
        expect(t.takeException(), isNull);
      }
    });

    testWidgets('away from every hall: no pin and no nagging', (t) async {
      final db = await seedWithHints();
      await pumpDining(t, db, FakeLocation(onPolkPlace));
      expect(find.textContaining('YOU’RE AT'), findsNothing);
      await t.drag(find.byType(ListView).first, const Offset(0, -4000));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('location-opt-in')), findsNothing);
      expect(find.byKey(const Key('location-blocked')), findsNothing);
    });

    testWidgets('a rough reading at Chase pins nothing', (t) async {
      final db = await seedWithHints();
      await pumpDining(
        t,
        db,
        FakeLocation(atChase, LocationAccess.granted, 800),
      );
      expect(find.textContaining('YOU’RE AT'), findsNothing);
    });

    testWidgets('no reading at all pins nothing', (t) async {
      final db = await seedWithHints();
      await pumpDining(t, db, FakeLocation());
      expect(find.textContaining('YOU’RE AT'), findsNothing);
      expect(find.byKey(const Key('location-blocked')), findsNothing);
    });

    for (final (access, title) in [
      (LocationAccess.denied, 'Location is off for Carolina Calories'),
      (LocationAccess.servicesOff, 'Location Services are off'),
      (LocationAccess.reduced, 'Precise Location is off'),
    ]) {
      testWidgets('${access.name}: says so and opens Settings', (t) async {
        final db = await seedWithHints();
        final location = FakeLocation(atChase, access);
        await pumpDining(t, db, location);
        expect(pin, findsNothing);
        final card = find.byKey(const Key('location-blocked'));
        await scrollToFind(t, card);
        expect(find.text(title), findsOneWidget);
        expect(find.text('Open Settings'), findsOneWidget);
        await t.tap(card);
        await t.pump();
        expect(location.opened, [access]);
        // No reading is taken without full access.
        expect(location.reads, 0);
      });
    }

    testWidgets('never asked on this phone: the notice asks, then pins', (
      t,
    ) async {
      final db = await seedWithHints();
      final location = FakeLocation(atChase, LocationAccess.denied)
        ..answer = LocationAccess.granted;
      await pumpDining(t, db, location);
      final card = find.byKey(const Key('location-blocked'));
      await scrollToFind(t, card);
      await t.tap(card);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(location.opened, isEmpty);
      expect(card, findsNothing);
      await t.scrollUntilVisible(
        pin,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(pin, findsOneWidget);
    });

    testWidgets('rechecks on return to the foreground, never on a timer', (
      t,
    ) async {
      final db = await seedWithHints();
      final location = FakeLocation(onPolkPlace);
      await pumpDining(t, db, location);
      expect(pin, findsNothing);
      final first = location.reads;
      expect(first, 1);

      // Walk into Chase with the app open: nothing polls.
      location.position = atChase;
      await t.pump(const Duration(minutes: 10));
      expect(location.reads, first);
      expect(pin, findsNothing);

      // Open the app again inside: the pin appears.
      await backgroundAndResume(t);
      expect(location.reads, first + 1);
      expect(pin, findsOneWidget);

      // Leave and come back to the app: it's gone.
      location.position = onPolkPlace;
      await backgroundAndResume(t);
      expect(pin, findsNothing);
    });

    testWidgets('allowing location in Settings clears the notice on return', (
      t,
    ) async {
      final db = await seedWithHints();
      final location = FakeLocation(atChase, LocationAccess.denied);
      await pumpDining(t, db, location);
      expect(pin, findsNothing);
      location.accessNow = LocationAccess.granted;
      await backgroundAndResume(t);
      expect(pin, findsOneWidget);
      expect(find.byKey(const Key('location-blocked')), findsNothing);
    });

    testWidgets('opt-in turns the pin on when allowed', (t) async {
      final db = await seedWithHints(on: false);
      final location = FakeLocation(atChase, LocationAccess.denied)
        ..answer = LocationAccess.granted;
      await pumpDining(t, db, location);
      expect(pin, findsNothing);
      expect(location.reads, 0); // off means no location at all
      final optIn = find.byKey(const Key('location-opt-in'));
      await scrollToFind(t, optIn);
      await t.tap(optIn);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      final prefs = (await readProfile(db))['prefs'] as Map;
      expect(prefs['location_hints'], isTrue);
      await t.scrollUntilVisible(
        pin,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(pin, findsOneWidget);
    });

    testWidgets('opt-in refused: stays off and offers Settings', (t) async {
      final db = await seedWithHints(on: false);
      final location = FakeLocation(atChase, LocationAccess.denied);
      await pumpDining(t, db, location);
      final optIn = find.byKey(const Key('location-opt-in'));
      await scrollToFind(t, optIn);
      await t.tap(optIn);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(
        ((await readProfile(db))['prefs'] as Map)['location_hints'],
        isFalse,
      );
      expect(
        find.text('Location is off for Carolina Calories'),
        findsOneWidget,
      );
      await t.pump(const Duration(milliseconds: 750));
      await t.tap(find.text('Settings'));
      await t.pump();
      expect(location.opened, [LocationAccess.denied]);
    });
  });

  group('Me', () {
    Future<void> pumpMe(
      WidgetTester t,
      FakeLocation location, {
      bool on = true,
    }) async {
      final db = await seedWithHints(on: on);
      await pumpScreen(t, const MeScreen(), [
        ...fakeApp(db, now: now, location: location),
        authStateProvider.overrideWith((_) => Stream.value(null)),
      ]);
      await t.pump(const Duration(milliseconds: 200));
      await scrollToFind(t, find.byKey(const Key('location-hints')));
    }

    testWidgets('the toggle says where you are', (t) async {
      await pumpMe(t, FakeLocation(atChase));
      expect(find.textContaining('You’re at Chase now.'), findsOneWidget);
    });

    testWidgets('the toggle says when you’re not at a hall', (t) async {
      await pumpMe(t, FakeLocation(onPolkPlace));
      expect(
        find.textContaining('Not at a dining hall right now.'),
        findsOneWidget,
      );
    });

    testWidgets('the toggle names the blocking setting', (t) async {
      await pumpMe(t, FakeLocation(atChase, LocationAccess.servicesOff));
      expect(find.textContaining('Location Services are off.'), findsOneWidget);
    });

    testWidgets('off: plain description, and no location read', (t) async {
      final location = FakeLocation(atChase);
      await pumpMe(t, location, on: false);
      expect(
        find.textContaining('Pin the hall you’re in to the top of Dining.'),
        findsOneWidget,
      );
      expect(location.reads, 0);
    });
  });
}

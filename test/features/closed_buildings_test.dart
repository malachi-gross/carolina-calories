import 'dart:ui' show Tristate;

import 'package:carolina_calories/data/models/dining.dart';
import 'package:carolina_calories/design/components.dart';
import 'package:carolina_calories/design/components/cap_scale.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/domain/dining/hours.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/dining/dining_providers.dart';
import 'package:carolina_calories/features/dining/dining_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dynamic_type_test.dart' show largest;

final noon = DayKey.today().start.add(const Duration(hours: 12));

HallSummary later(String slug, String venue, int hours) {
  final at = noon.add(Duration(hours: hours));
  return HallSummary(
    slug: slug,
    name: slug,
    venue: venue,
    state: HallState(
      HallStatus.later,
      next: OpenPeriod('Dinner', at, at.add(const Duration(hours: 3))),
    ),
  );
}

HallSummary closed(String slug, String venue, {bool hoursKnown = true}) =>
    HallSummary(
      slug: slug,
      name: slug,
      venue: venue,
      hoursKnown: hoursKnown,
      state: const HallState(HallStatus.closed),
    );

Future<void> pump(
  WidgetTester t,
  List<Building> buildings, {
  bool dark = false,
  double text = 1,
}) async {
  t.view.physicalSize = const Size(390, 844) * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(
    MaterialApp(
      theme: dark ? CcTheme.dark() : CcTheme.light(),
      home: Scaffold(
        body: CapScale(
          max: CapScale.app,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [ClosedBuildings(buildings)],
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  group('closedNote', () {
    test('the earliest opening later today', () {
      final b = Building('Rams Head', [
        later('a', 'Rams Head', 5),
        later('b', 'Rams Head', 3),
        closed('c', 'Rams Head'),
      ]);
      expect(b.closedNow, isTrue);
      expect(
        b.closedNote,
        'Opens ${clock(noon.add(const Duration(hours: 3)), period: true)}',
      );
    });
    test('done for the day', () {
      expect(
        Building('Union', [closed('a', 'Union')]).closedNote,
        'Closed for the day',
      );
    });
    test('no hours posted anywhere in it', () {
      expect(
        Building('Beach', [closed('a', 'Beach', hoursKnown: false)]).closedNote,
        'No hours posted today',
      );
    });
    test('a building with something open is not closed', () {
      final b = Building('Chase Hall', [
        const HallSummary(
          slug: 'chase',
          name: 'Chase',
          state: HallState(HallStatus.closingSoon),
        ),
        closed('b', 'Chase Hall'),
      ]);
      expect(b.closedNow, isFalse);
    });
  });

  group('stationCount', () {
    List<Station> n(int k) => [for (var i = 0; i < k; i++) Station(name: '$i')];
    final menu = Menu(
      location: 'chase',
      date: '2026-12-06',
      meals: [
        Meal(name: 'Brunch', stations: n(19)),
        Meal(name: 'Dinner', stations: n(20)),
      ],
    );
    HallSummary on(String meal) => HallSummary(
      slug: 'chase',
      name: 'Chase',
      menu: menu,
      state: HallState(
        HallStatus.open,
        current: OpenPeriod(meal, noon, noon.add(const Duration(hours: 2))),
      ),
    );
    test('counts the meal that is on, not the biggest one', () {
      expect(on('Brunch').stationCount, 19);
      expect(placeDetail(on('Brunch')), endsWith('· 19 stations'));
    });
    test('the most any meal has when the hours name no menu meal', () {
      expect(on('Open').stationCount, 20);
    });
  });

  final buildings = [
    Building('Rams Head', [later('rams', 'Rams Head', 5)]),
    Building('Global Education Center', [
      closed('gec-cafe', 'Global Education Center'),
      closed('gec-deli', 'Global Education Center'),
    ]),
  ];

  testWidgets('closed buildings are one line each, with their diamond', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    await pump(t, buildings);
    expect(find.text('CLOSED NOW'), findsOneWidget);
    expect(find.text('Closed for the day'), findsOneWidget);
    expect(find.byType(StatusDiamond), findsNWidgets(2));
    expect(find.byType(HallRow), findsNothing);

    final header = find
        .descendant(
          of: find.byKey(const ValueKey('building-Global Education Center')),
          matching: find.byType(InkWell),
        )
        .first;
    var node = t.getSemantics(header);
    expect(node.label, 'Global Education Center, Closed for the day');
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.flagsCollection.isExpanded, Tristate.isFalse);

    await t.tap(header);
    await t.pumpAndSettle();
    expect(find.byType(HallRow), findsNWidgets(2));
    node = t.getSemantics(header);
    expect(node.flagsCollection.isExpanded, Tristate.isTrue);
    handle.dispose();
  });

  for (final dark in [false, true]) {
    testWidgets('largest text, ${dark ? 'dark' : 'light'}', (t) async {
      await pump(t, buildings, dark: dark, text: largest);
      await t.tap(find.text('Global Education Center'));
      await t.pumpAndSettle();
      expect(find.byType(HallRow), findsNWidgets(2));
      expect(t.takeException(), isNull);
    });
  }
}

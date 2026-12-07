import 'dart:ui' show Tristate;

import 'package:carolina_calories/data/models/dining.dart';
import 'package:carolina_calories/design/components.dart';
import 'package:carolina_calories/design/components/cap_scale.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/domain/food/meals.dart';
import 'package:carolina_calories/features/dining/hall_screen.dart';
import 'package:carolina_calories/features/dining/item_sheet.dart';
import 'package:carolina_calories/features/dining/menu_body.dart';
import 'package:carolina_calories/features/log/log_actions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dynamic_type_test.dart' show largest;
import 'harness.dart';
import 'log_flow_test.dart' show now, seed;

/// Halal, leaning toward protein, with a favorite at The Kitchen Table.
Future<FakeFirebaseFirestore> seedPerson({bool favorite = true}) async {
  final db = await seed();
  final user = db.collection('users').doc(uid);
  await user.set({
    'onboarded': true,
    'prefs': {
      'diet': ['vegan'],
      'emphasis': ['protein'],
    },
  });
  if (favorite) {
    await user.collection('favorites').doc('chk').set({
      'name': 'Five-Spice Chicken',
      'recipeId': 'chk',
    });
  }
  return db;
}

Future<void> pumpChase(
  WidgetTester t,
  FakeFirebaseFirestore db, {
  ThemeData? theme,
  bool reduceMotion = false,
}) async {
  Widget screen = const HallScreen(slug: 'chase');
  if (reduceMotion) {
    screen = Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: const HallScreen(slug: 'chase'),
      ),
    );
  }
  await pumpScreen(t, screen, fakeApp(db, now: now), theme: theme);
  await t.pumpAndSettle();
}

Finder section(String station) => find.byKey(ValueKey('group-$station'));

/// The tappable header of a station (its first InkWell; rows come after).
Finder header(String station) =>
    find.descendant(of: section(station), matching: find.byType(InkWell)).first;

SemanticsNode headerNode(WidgetTester t, String station) =>
    t.getSemantics(header(station));

/// Rebuilds its MenuBody with a fresh but equal list of stations, the way
/// the hall screen does every time the clock ticks or a log lands.
class _Rebuilds extends StatefulWidget {
  const _Rebuilds({super.key});
  @override
  State<_Rebuilds> createState() => _RebuildsState();
}

class _RebuildsState extends State<_Rebuilds> {
  void rebuild() => setState(() {});

  /// A new list each build, as the hall screen makes.
  List<MenuGroup> groups() => List.of(const <MenuGroup>[
    (
      name: 'Grill',
      items: [
        MenuItem(id: 'burger', name: 'Cheeseburger', calories: 520),
        MenuItem(id: 'fries', name: 'Fries', calories: 300),
      ],
    ),
    (
      name: 'Salad Bar',
      items: [MenuItem(id: 'kale', name: 'Kale', calories: 40)],
    ),
  ]);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: MenuBody(
      groups: groups(),
      place: const LogPlace(location: 'chase', locationName: 'Chase'),
      targets: const LogTargets(logSlot: MealSlot.lunch),
    ),
  );
}

void main() {
  testWidgets('stations start collapsed; a favorite’s station starts open', (
    t,
  ) async {
    final db = await seedPerson();
    await pumpChase(t, db);
    expect(find.text('Five-Spice Chicken'), findsOneWidget);
    expect(find.text('Jasmine Rice'), findsOneWidget);
    expect(find.text('Cheeseburger'), findsNothing);
    expect(find.text('2 stations'), findsOneWidget);
    expect(find.text('Expand all'), findsOneWidget);
  });

  testWidgets('with no favorite, every station starts collapsed', (t) async {
    final db = await seedPerson(favorite: false);
    await pumpChase(t, db);
    expect(find.text('Five-Spice Chicken'), findsNothing);
    expect(find.text('Cheeseburger'), findsNothing);
    // Collapsed: the diet and picks badges show; allergens never do.
    expect(find.text('Vegan option'), findsOneWidget);
    expect(find.text('High protein'), findsWidgets);
    expect(find.textContaining('Milk'), findsNothing);
  });

  testWidgets('a collapsed favorite station shows the favorite first', (
    t,
  ) async {
    final db = await seedPerson();
    await pumpChase(t, db);
    await t.tap(header('The Kitchen Table'));
    await t.pumpAndSettle();
    expect(find.text('Jasmine Rice'), findsNothing);
    final badges = find.descendant(
      of: section('The Kitchen Table'),
      matching: find.byType(Wrap),
    );
    final labels = t
        .widgetList<Text>(
          find.descendant(of: badges, matching: find.byType(Text)),
        )
        .map((w) => w.data)
        .toList();
    expect(labels, ['Five-Spice Chicken', 'Vegan option']);
  });

  testWidgets('headers are buttons that say whether they are open', (t) async {
    final handle = t.ensureSemantics();
    final db = await seedPerson();
    await pumpChase(t, db);

    var grill = headerNode(t, 'Grill');
    expect(grill.label, startsWith('Grill, 1 item'));
    expect(grill.flagsCollection.isButton, isTrue);
    expect(grill.flagsCollection.isExpanded, isNot(Tristate.none));
    expect(grill.flagsCollection.isExpanded, Tristate.isFalse);

    await t.tap(header('Grill'));
    await t.pumpAndSettle();
    grill = headerNode(t, 'Grill');
    expect(grill.flagsCollection.isExpanded, Tristate.isTrue);
    expect(find.text('Cheeseburger'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('Expand all, then Collapse all', (t) async {
    final db = await seedPerson();
    await pumpChase(t, db);
    await t.tap(find.text('Expand all'));
    await t.pumpAndSettle();
    expect(find.text('Cheeseburger'), findsOneWidget);
    expect(find.text('Collapse all'), findsOneWidget);
    await t.tap(find.text('Collapse all'));
    await t.pumpAndSettle();
    expect(find.text('Cheeseburger'), findsNothing);
    expect(find.text('Jasmine Rice'), findsNothing);
  });

  testWidgets('a filter opens every matching station until it changes', (
    t,
  ) async {
    final db = await seedPerson();
    await pumpChase(t, db);
    await t.tap(find.widgetWithText(FilterPill, 'High protein'));
    await t.pumpAndSettle();
    expect(find.text('Cheeseburger'), findsOneWidget);
    expect(find.text('Five-Spice Chicken'), findsOneWidget);

    // Closed by hand: stays closed while the filter is on.
    await t.tap(header('Grill'));
    await t.pumpAndSettle();
    expect(find.text('Cheeseburger'), findsNothing);

    // Changing the filters reopens the matches.
    await t.tap(find.widgetWithText(FilterPill, 'High protein'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilterPill, 'High protein'));
    await t.pumpAndSettle();
    expect(find.text('Cheeseburger'), findsOneWidget);
  });

  testWidgets('Reduce Motion opens a station without animating', (t) async {
    final db = await seedPerson();
    await pumpChase(t, db, reduceMotion: true);
    await t.tap(header('Grill'));
    await t.pump();
    expect(find.text('Cheeseburger'), findsOneWidget);
    expect(find.byType(AnimatedSize), findsNothing);
  });

  testWidgets('it animates otherwise', (t) async {
    final db = await seedPerson();
    await pumpChase(t, db);
    expect(find.byType(AnimatedSize), findsWidgets);
  });

  for (final dark in [false, true]) {
    testWidgets(
      'collapsed stations at the largest text size (${dark ? 'dark' : 'light'})',
      (t) async {
        t.platformDispatcher.textScaleFactorTestValue = largest;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final db = await seedPerson(favorite: false);
        await pumpScreen(
          t,
          const CapScale(
            max: CapScale.app,
            child: HallScreen(slug: 'chase'),
          ),
          fakeApp(db, now: now),
          theme: dark ? CcTheme.dark() : CcTheme.light(),
        );
        await t.pumpAndSettle();
        expect(find.text('Vegan option'), findsOneWidget);
        await t.tap(find.text('Expand all'));
        await t.pumpAndSettle();
        expect(find.text('Cheeseburger'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('a rebuild keeps what was opened and the plate', (t) async {
    final db = await seedPerson(favorite: false);
    final key = GlobalKey<_RebuildsState>();
    await pumpScreen(t, _Rebuilds(key: key), fakeApp(db, now: now));
    await t.pumpAndSettle();
    await t.tap(header('Grill'));
    await t.pumpAndSettle();
    await t.longPress(find.text('Cheeseburger'));
    await t.pumpAndSettle();
    expect(find.text('Your plate · 1 item'), findsOneWidget);

    key.currentState!.rebuild();
    await t.pumpAndSettle();
    expect(find.text('Fries'), findsOneWidget);
    expect(find.text('Your plate · 1 item'), findsOneWidget);
  });
}

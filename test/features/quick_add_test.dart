import 'dart:async';
import 'dart:typed_data';

import 'package:carolina_calories/data/models/user.dart';
import 'package:carolina_calories/data/providers.dart';
import 'package:carolina_calories/data/repositories/user_repositories.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/domain/food/meals.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/quick_add/quick_add_data.dart';
import 'package:carolina_calories/features/quick_add/quick_add_sheet.dart';
import 'package:carolina_calories/features/quick_add/scan_screen.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'log_flow_test.dart' show now, seed;

// ---- Fakes ---------------------------------------------------------------------

class FakePhotos implements PhotoSource {
  int picks = 0;
  @override
  Future<({Uint8List bytes, String mimeType})?> pick({
    required bool camera,
  }) async {
    picks++;
    // A 1×1 transparent PNG.
    return (
      bytes: Uint8List.fromList(const [
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, //
        0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00,
        0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63,
        0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4,
        0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60,
        0x82,
      ]),
      mimeType: 'image/png',
    );
  }
}

class FakeScans implements ScanRepository {
  FakeScans({this.error, this.usage = const ScanUsage(used: 2, limit: 20)});
  final Object? error;
  final ScanUsage usage;
  String? lastNote;

  @override
  String get uid => 'u1';

  @override
  Stream<ScanUsage> watchUsage(DayKey today) => Stream.value(usage);

  @override
  Future<Map<String, dynamic>> estimate({
    required String imageBase64,
    required String mimeType,
    String? note,
  }) async {
    lastNote = note;
    if (error != null) throw error!;
    return {
      'name': 'Chicken, rice and broccoli',
      'remaining': 17,
      'items': [
        {
          'name': 'Grilled chicken breast',
          'portion': 'about 5 oz',
          'calories': 230,
          'nutrients': {'protein_g': 43, 'carbs_g': 0, 'fat_g': 5},
        },
        {
          'name': 'White rice',
          'portion': 'about 1/2 cup',
          'calories': 110,
          'nutrients': {'protein_g': 2, 'carbs_g': 24},
          'note': 'Halved, from your note',
        },
        {
          'name': 'Steamed broccoli',
          'portion': 'about 1 cup',
          'calories': 30,
          'nutrients': {'protein_g': 3, 'carbs_g': 5, 'fat_g': 0.5},
        },
      ],
    };
  }
}

// ---- Helpers -------------------------------------------------------------------

final _day = DayKey.of(now);

Future<void> _addEntry(
  FakeFirebaseFirestore db, {
  required String name,
  double servings = 1,
  String? recipeId,
  String source = 'menu',
  String? location = 'chase',
  bool planned = false,
  required DateTime at,
}) => db.collection('users').doc(uid).collection('entries').add({
  'date': DayKey.of(at).id,
  'meal': 'Lunch',
  'name': name,
  'servings': servings,
  'calories': 210,
  'nutrients': {'protein_g': 5, 'carbs_g': 40},
  'recipe_id': ?recipeId,
  'location': ?location,
  'serving_size': '1/2 cup',
  'planned': planned,
  'source': source,
  'logged_at': ts(at),
});

/// A screen with a button that opens the sheet, as the tab bar's "+" does.
Future<void> pumpQuickAdd(
  WidgetTester t,
  FakeFirebaseFirestore db, {
  FakeScans? scans,
  FakePhotos? photos,
  ThemeData? theme,
}) async {
  await pumpScreen(
    t,
    Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => showQuickAdd(context),
            child: const Text('open'),
          ),
        ),
      ),
    ),
    [
      ...fakeApp(db, now: now),
      scanRepositoryProvider.overrideWithValue(scans ?? FakeScans()),
      photoSourceProvider.overrideWithValue(photos ?? FakePhotos()),
    ],
    theme: theme,
  );
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

Entry _entry(
  String name, {
  double servings = 1,
  bool planned = false,
  String? recipeId,
  required DateTime at,
}) => Entry(
  id: '$name-${at.millisecondsSinceEpoch}',
  date: DayKey.of(at).id,
  meal: 'Lunch',
  name: name,
  servings: servings,
  calories: 100,
  recipeId: recipeId,
  planned: planned,
  loggedAt: at,
);

void main() {
  group('recent foods', () {
    test('group by food, newest first, with the usual serving', () {
      final d = DateTime.utc(2026, 12, 1, 17);
      final foods = recentFoods([
        _entry('Wild Rice Pilaf', servings: 1.5, recipeId: 'rice', at: d),
        _entry(
          'Wild Rice Pilaf',
          servings: 1.5,
          recipeId: 'rice',
          at: d.add(const Duration(days: 1)),
        ),
        _entry(
          'Wild Rice Pilaf',
          recipeId: 'rice',
          at: d.add(const Duration(days: 2)),
        ),
        _entry("Mom's wrap", at: d.add(const Duration(days: 3))),
        _entry("mom's wrap ", at: d.add(const Duration(hours: 1))),
        _entry(
          'Planned only',
          planned: true,
          at: d.add(const Duration(days: 4)),
        ),
      ]);
      expect(foods.map((f) => f.last.name), ["Mom's wrap", 'Wild Rice Pilaf']);
      expect(foods.first.count, 2, reason: 'names match ignoring case');
      final rice = foods[1];
      expect(rice.count, 3);
      expect(rice.usualServings, 1.5);
      final again = rice.again(slot: MealSlot.dinner, day: _day);
      expect(again.servings, 1.5);
      expect(again.meal, 'Dinner');
      expect(again.date, _day.id);
      expect(again.recipeId, 'rice');
      expect(again.loggedAt, isNull);
    });

    test('a tie in servings goes to the latest', () {
      final d = DateTime.utc(2026, 12, 1, 17);
      final foods = recentFoods([
        _entry('Soup', servings: 2, at: d),
        _entry('Soup', at: d.add(const Duration(days: 1))),
      ]);
      expect(foods.single.usualServings, 1);
    });
  });

  group('search', () {
    test('every word must start a word of the name', () {
      expect(
        matchesQuery('Grilled Chicken Sandwich', queryWords('chick sand')),
        isTrue,
      );
      expect(
        matchesQuery('Grilled Chicken Sandwich', queryWords('icken')),
        isFalse,
      );
      expect(matchesQuery('Anything', const []), isFalse);
      expect(indexPrefix(queryWords('a chicken')), 'chicken');
      expect(indexPrefix(queryWords('a')), isNull);
      expect(indexPrefix(['abcdefghijklmnopqrst']), 'abcdefghijklmno');
    });
  });

  group('the + sheet', () {
    testWidgets('Recent logs the usual serving into the meal on now', (
      t,
    ) async {
      final db = await seed();
      final yesterday = now.subtract(const Duration(days: 1));
      await _addEntry(
        db,
        name: 'Wild Rice Pilaf',
        recipeId: 'pilaf',
        servings: 1.5,
        at: yesterday,
      );
      await _addEntry(
        db,
        name: 'Wild Rice Pilaf',
        recipeId: 'pilaf',
        servings: 1.5,
        at: yesterday.add(const Duration(hours: 1)),
      );
      await pumpQuickAdd(t, db);

      expect(find.text('Add food'), findsOneWidget);
      expect(find.text('to Lunch'), findsOneWidget);
      expect(find.text('Chase · usually 1½ servings'), findsOneWidget);

      await t.tap(
        find.byTooltip('Log 1½ servings of Wild Rice Pilaf to Lunch'),
      );
      await t.pumpAndSettle();

      expect(find.text('Add food'), findsNothing, reason: 'the sheet closes');
      expect(find.text('Logged Wild Rice Pilaf'), findsOneWidget);
      final today = (await entries(
        db,
      )).where((e) => e['date'] == _day.id).toList();
      expect(today, hasLength(1));
      expect(today.single['servings'], 1.5);
      expect(today.single['meal'], 'Lunch');
      expect(today.single['recipe_id'], 'pilaf');
      expect(today.single['planned'], isFalse);
    });

    testWidgets('the meal chip changes where it logs', (t) async {
      final db = await seed();
      await _addEntry(
        db,
        name: 'Soup',
        at: now.subtract(const Duration(days: 2)),
      );
      await pumpQuickAdd(t, db);
      await t.tap(find.text('to Lunch'));
      await t.pumpAndSettle();
      await t.tap(find.text('Snack').last);
      await t.pumpAndSettle();
      expect(find.text('to Snack'), findsOneWidget);
      await t.tap(find.byTooltip('Log Soup to Snack'));
      await t.pumpAndSettle();
      final today = (await entries(db)).where((e) => e['date'] == _day.id);
      expect(today.single['meal'], 'Snack');
    });

    testWidgets('a favorite on today says where, and + logs it', (t) async {
      final db = await seed();
      await db
          .collection('users')
          .doc(uid)
          .collection('favorites')
          .doc('steak')
          .set({
            'name': 'Flank Steak',
            'recipe_id': 'steak',
            'location': 'chase',
            'source': 'menu',
          });
      await db
          .collection('users')
          .doc(uid)
          .collection('favorites')
          .doc('waffle')
          .set({'name': 'Waffle', 'recipe_id': 'waffle', 'source': 'menu'});
      await pumpQuickAdd(t, db);
      expect(find.textContaining('On at Chase · Dinner at'), findsOneWidget);
      expect(find.text('Not on today'), findsOneWidget);
      expect(find.byTooltip('Log Waffle to Lunch'), findsNothing);

      await t.tap(find.byTooltip('Log Flank Steak to Lunch'));
      await t.pumpAndSettle();
      final es = await entries(db);
      expect(es.single['name'], 'Flank Steak');
      expect(es.single['location'], 'chase');
      expect(es.single['calories'], 300);
    });

    testWidgets('with nothing logged yet, Recent explains itself', (t) async {
      await pumpQuickAdd(t, await seed());
      expect(
        find.textContaining('ready to log again in one tap'),
        findsOneWidget,
      );
    });
  });

  group('search sheet', () {
    testWidgets('finds today, my foods and other dishes, without repeats', (
      t,
    ) async {
      final db = await seed();
      await db.collection('users').doc(uid).collection('custom_foods').add({
        'name': "Mom's chicken wrap",
        'calories': 420,
        'nutrients': {'protein_g': 30},
        'serving_size': '1 wrap',
      });
      await db.collection('recipes').doc('tikka').set({
        'name': 'Chicken Tikka Masala',
        'source': 'unc',
        'calories': 310,
        'nutrients': {'protein_g': 22},
        'search': ['ch', 'chi', 'chic', 'chick', 'chicke', 'chicken'],
      });
      await db.collection('recipes').doc('chk').update({
        'search': ['ch', 'chi', 'chic', 'chick', 'chicke', 'chicken'],
      });
      await pumpQuickAdd(t, db);
      await t.tap(find.byKey(const Key('quick-search')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('quick-search-field')), 'chicken');
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();

      expect(find.text('ON TODAY'), findsOneWidget);
      expect(find.text('Chase · now'), findsOneWidget);
      expect(
        find.text('Five-Spice Chicken'),
        findsOneWidget,
        reason: 'not again under Not on today',
      );
      expect(find.text("Mom's chicken wrap"), findsOneWidget);
      expect(find.text('NOT ON TODAY'), findsOneWidget);
      expect(find.text('Chicken Tikka Masala'), findsOneWidget);

      await t.tap(find.text('My foods'));
      await t.pumpAndSettle();
      expect(find.text('Five-Spice Chicken'), findsNothing);
      expect(find.text("Mom's chicken wrap"), findsOneWidget);

      // A custom food opens the item sheet and logs as custom.
      await t.tap(find.text("Mom's chicken wrap"));
      await t.pumpAndSettle();
      expect(find.text('MY FOOD'), findsOneWidget);
      await t.tap(find.textContaining('Log').last);
      await t.pumpAndSettle();
      final es = await entries(db);
      expect(es.single['source'], 'custom');
      expect(es.single.containsKey('recipe_id'), isFalse);
      expect(es.single['calories'], 420);
    });

    testWidgets('nothing found offers scan and custom', (t) async {
      await pumpQuickAdd(t, await seed());
      await t.tap(find.byKey(const Key('quick-search')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('quick-search-field')), 'zzz');
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(find.text('Nothing matches “zzz”.'), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      await t.tap(find.text('Custom'));
      await t.pumpAndSettle();
      expect(find.text('Custom food'), findsOneWidget);
      final name = t.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('custom-name')),
          matching: find.byType(EditableText),
        ),
      );
      expect(name.controller.text, 'zzz', reason: 'the search carries over');
    });
  });

  group('custom food', () {
    testWidgets('needs a name and calories; empty macros stay unknown', (
      t,
    ) async {
      final db = await seed();
      await pumpQuickAdd(t, db);
      await t.tap(find.byKey(const Key('tile-custom')));
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('log-bar-log')));
      await t.pumpAndSettle();
      expect(find.text('Give it a name'), findsOneWidget);
      expect(find.text('Enter calories'), findsOneWidget);
      expect(await entries(db), isEmpty);

      await t.enterText(
        find.byKey(const Key('custom-name')),
        "Mom's chicken wrap",
      );
      await t.enterText(find.byKey(const Key('custom-kcal')), '420');
      await t.enterText(find.byKey(const Key('custom-protein_g')), '30');
      await t.tap(find.byKey(const Key('log-bar-log')));
      await t.pumpAndSettle();

      expect(find.text('Custom food'), findsNothing);
      expect(
        find.text('Add food'),
        findsNothing,
        reason: 'back to the app, not the sheet',
      );
      expect(find.text("Logged Mom's chicken wrap"), findsOneWidget);
      final e = (await entries(db)).single;
      expect(e['source'], 'custom');
      expect(e['calories'], 420);
      expect(e['nutrients'], {'protein_g': 30});
      expect(e['meal'], 'Lunch');
      final saved = await db
          .collection('users')
          .doc(uid)
          .collection('custom_foods')
          .get();
      expect(saved.docs.single.data()['name'], "Mom's chicken wrap");
    });

    testWidgets('Plan… plans it for the chosen meal, without saving', (
      t,
    ) async {
      final db = await seed();
      await pumpQuickAdd(t, db);
      await t.tap(find.byKey(const Key('tile-custom')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('custom-name')), 'Protein bar');
      await t.enterText(find.byKey(const Key('custom-kcal')), '200');
      await t.tap(find.byKey(const Key('custom-save')));
      await t.tap(find.byKey(const Key('log-bar-plan')));
      await t.pumpAndSettle();
      await t.tap(find.text('Plan for Dinner'));
      await t.pumpAndSettle();
      final e = (await entries(db)).single;
      expect(e['planned'], isTrue);
      expect(e['meal'], 'Dinner');
      final saved = await db
          .collection('users')
          .doc(uid)
          .collection('custom_foods')
          .get();
      expect(saved.docs, isEmpty);
    });
  });

  group('scan', () {
    Future<void> toResult(
      WidgetTester t,
      FakeFirebaseFirestore db,
      FakeScans scans,
    ) async {
      await pumpQuickAdd(t, db, scans: scans);
      await t.tap(find.byKey(const Key('tile-scan')));
      await t.pumpAndSettle();
      expect(find.textContaining('18 left'), findsOneWidget);
      await t.tap(find.byKey(const Key('scan-library')));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const Key('scan-note')),
        'Ate about half the rice',
      );
      await t.tap(find.byKey(const Key('log-bar-log')));
      await t.pumpAndSettle();
    }

    testWidgets('fix portions, drop one, log each food', (t) async {
      final db = await seed();
      final scans = FakeScans();
      await toResult(t, db, scans);
      expect(scans.lastNote, 'Ate about half the rice');

      expect(find.text('Your plate'), findsOneWidget);
      expect(find.text('AI ESTIMATE'), findsOneWidget);
      expect(find.text('Halved, from your note'), findsOneWidget);
      expect(find.text('370'), findsOneWidget, reason: 'the kcal total');

      await t.tap(find.bySemanticsLabel('Portion about 1/2 cup. Change'));
      await t.pumpAndSettle();
      await t.tap(find.text('2 × the estimate'));
      await t.pumpAndSettle();
      expect(find.text('220'), findsOneWidget);
      await t.tap(find.byTooltip('Remove Steamed broccoli'));
      await t.pumpAndSettle();
      expect(find.text('450'), findsOneWidget, reason: '230 + 2 × 110');
      // Rice reports no fat, so the plate's fat is "at least".
      expect(find.text('5g+'), findsOneWidget);

      await t.tap(find.text('Log 2 items to Lunch'));
      await t.pumpAndSettle();
      final es = await entries(db);
      expect(
        es.map((e) => e['name']),
        containsAll(['Grilled chicken breast', 'White rice']),
      );
      final rice = es.firstWhere((e) => e['name'] == 'White rice');
      expect(rice['servings'], 2);
      expect(rice['calories'], 110);
      expect(rice['source'], 'ai');
      expect(rice['serving_size'], 'about 1/2 cup');
      expect(find.text('Logged 2 items'), findsOneWidget);
    });

    testWidgets('saving the plate keeps only nutrients every food reported', (
      t,
    ) async {
      final db = await seed();
      await toResult(t, db, FakeScans());
      await t.tap(find.byKey(const Key('plate-save')));
      await t.tap(find.text('Log 3 items to Lunch'));
      await t.pumpAndSettle();
      final saved = await db
          .collection('users')
          .doc(uid)
          .collection('custom_foods')
          .get();
      final plate = saved.docs.single.data();
      expect(plate['name'], 'Chicken, rice and broccoli');
      expect(plate['calories'], 370);
      expect(
        (plate['nutrients'] as Map).keys,
        unorderedEquals(['protein_g', 'carbs_g']),
      );
    });

    testWidgets('out of scans says when they come back', (t) async {
      final db = await seed();
      await toResult(
        t,
        db,
        FakeScans(
          error: FirebaseFunctionsException(
            code: 'resource-exhausted',
            message: 'limit',
          ),
        ),
      );
      expect(find.byKey(const Key('scan-no-scans')), findsOneWidget);
      expect(find.textContaining('reset at midnight'), findsOneWidget);
    });

    testWidgets(
      'an unreadable photo says it cost nothing, and Retake goes back',
      (t) async {
        final db = await seed();
        await toResult(
          t,
          db,
          FakeScans(
            error: FirebaseFunctionsException(
              code: 'failed-precondition',
              message: 'no food',
            ),
          ),
        );
        expect(find.textContaining('didn’t use a scan'), findsOneWidget);
        await t.tap(find.text('Retake'));
        await t.pumpAndSettle();
        expect(
          find.byKey(const Key('scan-photo')),
          findsOneWidget,
          reason: 'the photo is kept',
        );
      },
    );

    testWidgets('offline says scanning needs a connection', (t) async {
      final db = await seed();
      await toResult(
        t,
        db,
        FakeScans(
          error: FirebaseFunctionsException(
            code: 'unavailable',
            message: 'offline',
          ),
        ),
      );
      expect(find.text('Scanning needs a connection'), findsOneWidget);
    });

    testWidgets('Cancel while estimating ignores the late answer', (t) async {
      final db = await seed();
      final slow = _SlowScans();
      await pumpQuickAdd(t, db, scans: slow);
      await t.tap(find.byKey(const Key('tile-scan')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('scan-library')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('log-bar-log')));
      await t.pump();
      expect(find.byKey(const Key('scan-estimating')), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pump();
      slow.answer.complete({
        'name': 'x',
        'items': [
          {'name': 'Late', 'calories': 1, 'nutrients': <String, dynamic>{}},
        ],
      });
      await t.pumpAndSettle();
      expect(find.text('Late'), findsNothing);
      expect(find.text('Scan a meal'), findsOneWidget);
    });
  });

  testWidgets('the largest text the app allows fits, in dark', (t) async {
    // The app caps text at 2× (CapScale.app) in MaterialApp.builder, which
    // also covers sheets; the test applies that cap directly.
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final db = await seed();
    await _addEntry(
      db,
      name: 'Wild Rice Pilaf',
      servings: 1.5,
      at: now.subtract(const Duration(days: 1)),
    );
    await pumpQuickAdd(t, db, theme: CcTheme.dark());
    expect(find.text('Add food'), findsOneWidget);
    await t.drag(find.text('Add food'), const Offset(0, -600));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('tile-custom')));
    await t.pumpAndSettle();
    expect(find.text('Custom food'), findsOneWidget);
    await t.scrollUntilVisible(
      find.byKey(const Key('custom-more')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(Form),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.tap(find.byKey(const Key('custom-more')));
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('tile-scan')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('scan-library')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('log-bar-log')));
    await t.pumpAndSettle();
    expect(find.text('AI ESTIMATE'), findsOneWidget);
  });
}

class _SlowScans extends FakeScans {
  final answer = Completer<Map<String, dynamic>>();
  @override
  Future<Map<String, dynamic>> estimate({
    required String imageBase64,
    required String mimeType,
    String? note,
  }) => answer.future;
}

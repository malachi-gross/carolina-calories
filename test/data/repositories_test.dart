import 'dart:io';

import 'package:carolina_calories/data/models/dining.dart';
import 'package:carolina_calories/data/models/user.dart';
import 'package:carolina_calories/data/repositories/dining_repository.dart';
import 'package:carolina_calories/data/repositories/user_repositories.dart';
import 'package:carolina_calories/domain/nutrition/totals.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

final day = DayKey.parse('2026-12-05');

/// Keys the security rules allow, read from firestore.rules so a schema
/// change on either side fails here instead of as a permission error.
Set<String> rulesKeys(String anchor) {
  final rules = File('firestore.rules').readAsStringSync();
  final at = rules.indexOf(anchor);
  final list = RegExp(
    r'hasOnly\(\[([^\]]*)\]',
  ).firstMatch(rules.substring(at))!;
  return RegExp(r"'([a-z_]+)'").allMatches(list[1]!).map((m) => m[1]!).toSet();
}

void main() {
  late FakeFirebaseFirestore db;
  setUp(() => db = FakeFirebaseFirestore());

  group('DiningRepository', () {
    test('reads a menu as the backend writes it', () async {
      await db.collection('menus').doc('chase_2026-12-05').set({
        'location': 'chase',
        'location_name': 'Chase',
        'venue': 'Chase Hall',
        'date': '2026-12-05',
        'closed': false,
        'complete': true,
        'content_hash': 'x',
        'meals': [
          {
            'name': 'Dinner',
            'starts_at': Timestamp.fromDate(DateTime.utc(2026, 12, 5, 22)),
            'ends_at': Timestamp.fromDate(DateTime.utc(2026, 12, 6, 1)),
            'stations': [
              {
                'name': 'The Kitchen Table',
                'items': [
                  {
                    'id': '123',
                    'name': 'Five-Spice Chicken',
                    'calories': 240,
                    'protein_g': 36.0,
                    'carbs_g': null,
                    'fat_g': 9,
                    'serving_size': '4 oz',
                    'allergens': ['soy'],
                    'tags': ['halal'],
                  },
                ],
              },
            ],
          },
        ],
      });
      final repo = DiningRepository(db);
      final menus = await repo.watchMenus(day).first;
      expect(menus, hasLength(1));
      final meal = menus.single.meals.single;
      expect(meal.isOnAt(DateTime.utc(2026, 12, 5, 23)), isTrue);
      final item = meal.stations.single.items.single;
      expect(item.calories, 240);
      expect(item.carbsG, isNull, reason: 'unknown stays null');
      expect(item.tags, ['halal']);
      expect(await repo.watchMenu('chase', day).first, isNotNull);
      expect(await repo.watchMenu('lenoir', day).first, isNull);
    });

    test('reads hours and chain menus', () async {
      await db.collection('hours').doc('2026-12-05').set({
        'date': '2026-12-05',
        'locations': [
          {
            'slug': 'chase',
            'name': 'Chase',
            'venue': 'Chase Hall',
            'url': 'u',
            'periods': [
              {
                'name': 'Dinner',
                'starts_at': Timestamp.fromDate(DateTime.utc(2026, 12, 5, 22)),
                'ends_at': Timestamp.fromDate(DateTime.utc(2026, 12, 6, 1)),
              },
            ],
          },
          {
            'slug': null,
            'name': 'Starbucks',
            'venue': '',
            'url': 'u',
            'periods': <Object>[],
          },
        ],
      });
      await db.collection('static_menus').doc('subway').set({
        'location': 'subway',
        'location_name': 'Subway',
        'sections': [
          {
            'name': '6" Subs',
            'items': [
              {'id': 'subway-x', 'name': 'X', 'calories': 510, 'protein_g': 28},
            ],
          },
        ],
        'source': {'name': 'Subway', 'url': 'https://x', 'as_of': '2026-10'},
        'notes': 'n',
      });
      final repo = DiningRepository(db);
      final hours = await repo.watchHours(day).first;
      expect(hours!.locations.first.periods.single.name, 'Dinner');
      expect(hours.locations.last.slug, isNull);
      final chains = await repo.watchStaticMenus().first;
      expect(chains.single.source!.asOf, '2026-10');
    });
  });

  group('user data', () {
    test('profile writes only keys the rules allow', () async {
      final allowed = rulesKeys('function validProfile');
      const p = UserProfile(
        displayName: 'A',
        birthYear: 2005,
        heightCm: 175,
        sex: 'female',
        activityLevel: 'light',
        intent: 'goal',
        onboarded: true,
        goals: Goals(mode: 'lose', calories: 1800, rateKgPerWeek: -0.4),
        prefs: Prefs(
          hideCalories: true,
          diet: ['halal'],
          allergens: ['sesame'],
        ),
        tdee: Tdee(estimate: 2200, source: 'adaptive'),
      );
      expect(
        allowed.containsAll(p.toJson().keys),
        isTrue,
        reason: '${p.toJson().keys}',
      );
      expect(
        rulesKeys('function validGoals').containsAll(p.goals!.toJson().keys),
        isTrue,
      );
      expect(
        rulesKeys('function validPrefs').containsAll(p.prefs.toJson().keys),
        isTrue,
      );

      final repo = ProfileRepository(db, 'u1');
      await repo.save(p);
      final back = await repo.watch().first;
      expect(back!.prefs.hideCalories, isTrue);
      expect(back.prefs.avoid.single.key, 'sesame');
      expect(back.goals!.rateKgPerWeek, -0.4);

      await repo.patch({'prefs.hide_weight': true});
      final patched = await repo.watch().first;
      expect(patched!.prefs.hideWeight, isTrue);
      expect(
        patched.prefs.hideCalories,
        isTrue,
        reason: 'merge keeps siblings',
      );
    });

    test(
      'entries round-trip, never write an id, and total correctly',
      () async {
        final allowed = rulesKeys('function validEntry');
        final repo = EntriesRepository(db, 'u1');
        final e = Entry(
          date: day.id,
          meal: 'Dinner',
          name: 'Five-Spice Chicken',
          servings: 1.5,
          calories: 240,
          nutrients: const {'protein_g': 36},
          recipeId: '123',
          location: 'chase',
          source: 'menu',
        );
        expect(
          allowed.containsAll(e.toJson().keys),
          isTrue,
          reason: '${e.toJson().keys}',
        );
        expect(e.toJson().containsKey('id'), isFalse);

        final id = await repo.add(e);
        await repo.add(
          e.copyWith(
            name: 'Rice',
            planned: true,
            calories: 210,
            nutrients: const {},
          ),
        );
        final list = await repo.watchDay(day).first;
        expect(list, hasLength(2));
        expect(list.first.id, id);
        expect(list.first.loggedAt, isNotNull);

        final eaten = sumTotals(list.where((x) => !x.planned));
        expect(eaten.calories, 360);
        expect(eaten.proteinG, 54);

        final planned = list.firstWhere((x) => x.planned);
        await repo.markEaten(planned.id);
        final after = await repo.watchDay(day).first;
        expect(after.where((x) => x.planned), isEmpty);
        expect(sumTotals(after).isPartial('protein_g'), isTrue);
      },
    );

    test('weights are one per day and sorted', () async {
      final repo = WeightsRepository(db, 'u1');
      await repo.put(day, 70.2);
      await repo.put(day.addDays(-3), 70.9);
      await repo.put(day, 70.0);
      final w = await repo.watchSince(day.addDays(-7)).first;
      expect(w.map((x) => x.id), ['2026-12-02', '2026-12-05']);
      expect(w.last.kg, 70.0);
    });

    test('favorites are keyed by recipe id', () async {
      final repo = FavoritesRepository(db, 'u1');
      await repo.add(
        const Favorite(name: 'Waffle', recipeId: '55', location: 'chase'),
      );
      await repo.add(
        const Favorite(name: 'Waffle', recipeId: '55', location: 'chase'),
      );
      final f = await repo.watch().first;
      expect(f.single.id, '55');
      expect(
        rulesKeys('match /favorites').containsAll(
          const Favorite(
            name: 'W',
            recipeId: '1',
            location: 'c',
            source: 'menu',
          ).toJson().keys,
        ),
        isTrue,
      );
    });
  });

  test('menu doc ids match the backend', () {
    expect(Menu.docId('chase', day), 'chase_2026-12-05');
  });
}

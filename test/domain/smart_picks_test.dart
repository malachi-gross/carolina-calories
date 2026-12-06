import 'package:carolina_calories/domain/food/dietary.dart';
import 'package:carolina_calories/domain/picks/smart_picks.dart';
import 'package:flutter_test/flutter_test.dart';

PickCandidate item(
  String id, {
  String location = 'chase',
  String? station,
  double? kcal,
  double? p,
  double? c,
  double? f,
  List<String> tags = const [],
  List<String> allergens = const [],
  String? name,
}) => PickCandidate(
  id: id,
  name: name ?? id,
  location: location,
  station: station ?? 'station-$id',
  calories: kcal,
  proteinG: p,
  carbsG: c,
  fatG: f,
  tags: tags,
  allergens: allergens,
);

void main() {
  group('hard filters', () {
    test('diet and allergens remove items outright', () {
      final picks = smartPicks(
        [
          item('chicken', kcal: 300, p: 40, tags: ['halal']),
          item('tofu', kcal: 250, p: 20, tags: ['vegan', 'halal']),
          item(
            'carrots',
            kcal: 120,
            p: 2,
            tags: ['vegan'],
            allergens: ['sesame'],
          ),
          item(
            'pasta',
            kcal: 400,
            p: 14,
            tags: ['vegetarian'],
            allergens: ['wheat'],
          ),
        ],
        const PickProfile(
          diets: [Diet.vegetarian],
          avoid: [Allergen.sesame, Allergen.gluten],
        ),
      );
      expect(picks.items.map((p) => p.item.id), ['tofu']);
    });

    test('condiments and items with no nutrition are not picks', () {
      final picks = smartPicks([
        item('ketchup', kcal: 15, p: 0),
        item('mystery'),
        item('soup', kcal: 180, p: 9),
      ], const PickProfile());
      expect(picks.items.map((p) => p.item.id), ['soup']);
    });

    test('vegan satisfies vegetarian; gluten avoidance flags wheat', () {
      expect(Diet.vegetarian.satisfiedBy(['vegan']), isTrue);
      expect(Diet.vegan.satisfiedBy(['vegetarian']), isFalse);
      expect(allergenHits(['wheat'], [Allergen.gluten]), [Allergen.gluten]);
      expect(allergenHits(['soys'], [Allergen.soy]), [Allergen.soy]);
    });
  });

  group('scoring', () {
    test('fit to the budget beats a huge item', () {
      final fits = scoreItem(item('a', kcal: 320, p: 30), budget: 700);
      final huge = scoreItem(item('b', kcal: 1100, p: 45), budget: 700);
      expect(fits, greaterThan(huge));
    });

    test('protein density matters at equal fit', () {
      final lean = scoreItem(item('a', kcal: 320, p: 35), budget: 700);
      final starchy = scoreItem(item('b', kcal: 320, p: 6), budget: 700);
      expect(lean, greaterThan(starchy));
    });

    test('favorites up, recently eaten down', () {
      final base = scoreItem(item('a', kcal: 320, p: 30), budget: 700);
      expect(
        scoreItem(item('a', kcal: 320, p: 30), budget: 700, favorite: true),
        base + 0.25,
      );
      expect(
        scoreItem(item('a', kcal: 320, p: 30), budget: 700, recent: true),
        base - 0.30,
      );
    });

    test('favorites match by normalized name across recipe ids', () {
      final picks = smartPicks(
        [
          item('1', name: 'Grilled Chicken', kcal: 300, p: 30),
          item('2', name: 'Chick-fil-A® Nuggets', kcal: 300, p: 30),
        ],
        PickProfile(favoriteNames: {nameKey('chick fil a nuggets')}),
        mealBudgetKcal: 700,
      );
      expect(nameKey('Chick-fil-A® Nuggets'), 'chick fil a nuggets');
      expect(picks.items.first.item.id, '2');
      expect(picks.items.first.favorite, isTrue);
    });

    test('with calories hidden, ranks by protein and balance', () {
      final picks = smartPicks(
        [
          item('cake', kcal: 450, p: 4, c: 60, f: 22),
          item('salmon', kcal: 500, p: 38, c: 30, f: 22),
        ],
        const PickProfile(hideCalories: true),
        mealBudgetKcal: 500,
      );
      expect(picks.items.first.item.id, 'salmon');
    });

    test('with no budget, meal-sized items beat protein-dense sides', () {
      final picks = smartPicks([
        item('cottage', kcal: 90, p: 13, c: 4, f: 2),
        item('chicken', kcal: 380, p: 38, c: 20, f: 14),
      ], const PickProfile());
      expect(picks.items.first.item.id, 'chicken');
    });

    test('the same dish at two halls is listed once', () {
      final picks = smartPicks([
        item('a1', name: 'Waffle', location: 'chase', kcal: 300, p: 8),
        item('a2', name: 'Waffle', location: 'lenoir', kcal: 300, p: 8),
      ], const PickProfile());
      expect(picks.items, hasLength(1));
    });
  });

  group('plates', () {
    final menu = [
      item('chicken', station: 'grill', kcal: 300, p: 40, c: 0, f: 12),
      item('rice', station: 'sides', kcal: 210, p: 4, c: 45, f: 1),
      item('bokchoy', station: 'veg', kcal: 60, p: 2, c: 6, f: 3),
      item('fries', station: 'sides', kcal: 420, p: 5, c: 50, f: 22),
      item('pizza', station: 'pizza', kcal: 900, p: 35, c: 100, f: 40),
    ];

    test(
      'greedy plate lands within ±10% of the budget from different stations',
      () {
        final picks = smartPicks(
          menu,
          const PickProfile(),
          mealBudgetKcal: 600,
        );
        expect(picks.plates, isNotEmpty);
        final plate = picks.plates.first;
        expect(plate.calories, inInclusiveRange(540, 660));
        expect(
          plate.items.map((i) => i.station).toSet(),
          hasLength(plate.items.length),
        );
        expect(plate.items.first.id, 'chicken');
        expect(plate.items.length, inInclusiveRange(2, 3));
      },
    );

    test('plates stay inside one hall and spread across halls', () {
      final picks = smartPicks(
        [
          ...menu,
          item(
            'salmon',
            location: 'lenoir',
            station: 'grill',
            kcal: 350,
            p: 34,
            c: 0,
            f: 20,
          ),
          item(
            'quinoa',
            location: 'lenoir',
            station: 'grains',
            kcal: 220,
            p: 8,
            c: 39,
            f: 4,
          ),
        ],
        const PickProfile(),
        mealBudgetKcal: 600,
      );
      for (final p in picks.plates) {
        expect(p.items.map((i) => i.location).toSet(), hasLength(1));
      }
      expect(
        picks.plates.map((p) => p.location).toSet(),
        containsAll(['chase', 'lenoir']),
      );
    });

    test('no plate when nothing combines into range', () {
      final picks = smartPicks(
        [item('pizza', station: 'pizza', kcal: 900, p: 35)],
        const PickProfile(),
        mealBudgetKcal: 600,
      );
      expect(picks.plates, isEmpty);
    });
  });

  group('dining emphasis', () {
    final chicken = item('chicken', kcal: 300, p: 45, c: 5, f: 11);
    final pasta = item('pasta', kcal: 450, p: 14, c: 80, f: 8);
    final fries = item('fries', kcal: 450, p: 5, c: 60, f: 22);

    test('each lean rewards the items that suit it', () {
      expect(
        emphasisBonus(chicken, [Emphasis.protein]),
        closeTo(emphasisWeight, 1e-9),
      );
      expect(
        emphasisBonus(pasta, [Emphasis.highCarb]),
        greaterThan(emphasisBonus(chicken, [Emphasis.highCarb])),
      );
      expect(
        emphasisBonus(chicken, [Emphasis.lowCarb]),
        greaterThan(emphasisBonus(pasta, [Emphasis.lowCarb])),
      );
      expect(
        emphasisBonus(pasta, [Emphasis.lowFat]),
        greaterThan(emphasisBonus(fries, [Emphasis.lowFat])),
      );
      expect(emphasisBonus(fries, const []), 0);
    });

    test('unknown macros earn nothing rather than a guess', () {
      expect(
        emphasisBonus(item('x', kcal: 300), [
          Emphasis.lowFat,
          Emphasis.protein,
        ]),
        0,
      );
    });

    test('a lean reorders picks without filtering anything', () {
      final menu = [chicken, pasta, fries];
      final plain = smartPicks(menu, const PickProfile(hideCalories: true));
      final carbs = smartPicks(
        menu,
        const PickProfile(hideCalories: true, emphasis: [Emphasis.highCarb]),
      );
      expect(plain.items.first.item.id, 'chicken');
      expect(carbs.items.length, plain.items.length);
      final rank = [for (final p in carbs.items) p.item.id];
      expect(rank.indexOf('pasta'), lessThan(rank.indexOf('fries')));
      expect(
        carbs.items.firstWhere((p) => p.item.id == 'pasta').score,
        greaterThan(plain.items.firstWhere((p) => p.item.id == 'pasta').score),
      );
    });

    test('lower and higher carbs exclude each other', () {
      var e = Emphasis.toggle(const [], Emphasis.lowCarb);
      expect(e, ['low_carb']);
      e = Emphasis.toggle(e, Emphasis.protein);
      e = Emphasis.toggle(e, Emphasis.highCarb);
      expect(e, ['protein', 'high_carb']);
      expect(Emphasis.toggle(e, Emphasis.protein), ['high_carb']);
      expect(Emphasis.fromKey('keto'), isNull);
    });
  });
}

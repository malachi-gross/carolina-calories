import 'package:carolina_calories/domain/food/dietary.dart';
import 'package:carolina_calories/domain/picks/smart_picks.dart';
import 'package:carolina_calories/domain/picks/station_badges.dart';
import 'package:flutter_test/flutter_test.dart';

PickCandidate item(
  String name, {
  double? kcal = 400,
  double? p = 10,
  double? c = 50,
  double? f = 15,
  List<String> tags = const [],
  List<String> allergens = const [],
}) => PickCandidate(
  id: name.toLowerCase(),
  name: name,
  location: 'chase',
  station: 'grill',
  calories: kcal,
  proteinG: p,
  carbsG: c,
  fatG: f,
  tags: tags,
  allergens: allergens,
);

const fav = StationBadgeKind.favorite;
const diet = StationBadgeKind.diet;
const picks = StationBadgeKind.picks;

void main() {
  group('picks thresholds follow emphasisCredit at 3/4', () {
    // 400 kcal items; each macro's share of energy is set exactly.
    PickCandidate share({double p = 0, double c = 0, double f = 0}) =>
        item('x', p: p * 400 / 4, c: c * 400 / 4, f: f * 400 / 9);
    bool earns(PickCandidate i, Emphasis e) =>
        stationBadges([i], emphasis: [e]).isNotEmpty;

    test('high protein from 30% of calories', () {
      expect(earns(share(p: 0.31), Emphasis.protein), isTrue);
      expect(earns(share(p: 0.29), Emphasis.protein), isFalse);
    });
    test('lower fat up to 8.75% of calories', () {
      expect(earns(share(f: 0.085), Emphasis.lowFat), isTrue);
      expect(earns(share(f: 0.10), Emphasis.lowFat), isFalse);
    });
    test('lower carb up to 10% of calories', () {
      expect(earns(share(c: 0.095), Emphasis.lowCarb), isTrue);
      expect(earns(share(c: 0.12), Emphasis.lowCarb), isFalse);
    });
    test('higher carb from 45% of calories', () {
      expect(earns(share(c: 0.46), Emphasis.highCarb), isTrue);
      expect(earns(share(c: 0.40), Emphasis.highCarb), isFalse);
    });
    test('emphasisBonus is unchanged: weight × credit, summed', () {
      final i = share(p: 0.20, f: 0.0);
      expect(
        emphasisBonus(i, [Emphasis.protein, Emphasis.lowFat]),
        closeTo(emphasisWeight * 0.5 + emphasisWeight * 1.0, 1e-9),
      );
    });
  });

  test('favorite first, then diet, then picks; at most two', () {
    final badges = stationBadges(
      [
        item('Rice', tags: ['halal', 'vegan']),
        item('Chicken', p: 40, c: 0, f: 5, tags: ['halal']),
      ],
      favoriteIds: {'rice'},
      diets: [Diet.halal],
      emphasis: [Emphasis.protein],
    );
    expect(badges, [
      const StationBadge(fav, 'Rice'),
      const StationBadge(diet, 'Halal option'),
    ]);
  });

  test('a favorite matches by name across days', () {
    final badges = stationBadges(
      [item('Five-Spice Chicken™')],
      favoriteNames: {nameKey('Five-Spice Chicken')},
    );
    expect(badges.single, const StationBadge(fav, 'Five-Spice Chicken™'));
  });

  test('a favorite shows even with missing nutrition', () {
    final badges = stationBadges(
      [item('Soy Bites', kcal: null, p: null)],
      favoriteIds: {'soy bites'},
    );
    expect(badges.single.kind, fav);
  });

  test('diet and picks need complete nutrition', () {
    final badges = stationBadges(
      [
        item('Tofu', p: 40, c: null, tags: ['vegan']),
      ],
      diets: [Diet.vegan],
      emphasis: [Emphasis.protein],
    );
    expect(badges, isEmpty);
  });

  test('items with my allergens never earn badges', () {
    final badges = stationBadges(
      [
        item(
          'Sesame Beef',
          p: 40,
          c: 0,
          allergens: ['sesame'],
          tags: ['halal'],
        ),
      ],
      avoid: [Allergen.sesame],
      diets: [Diet.halal],
      emphasis: [Emphasis.protein],
    );
    expect(badges, isEmpty);
  });

  test('allergens are never a badge', () {
    final badges = stationBadges(
      [
        item('Milk', allergens: ['milk']),
      ],
      avoid: [Allergen.milk],
    );
    expect(badges, isEmpty);
  });

  test('diet badge needs every diet on one item', () {
    final items = [
      item('Rice', tags: ['vegan']),
      item('Chicken', tags: ['halal']),
    ];
    expect(stationBadges(items, diets: [Diet.vegan, Diet.halal]), isEmpty);
    expect(
      stationBadges(
        [
          item('Rice', tags: ['vegan', 'vegetarian', 'halal']),
        ],
        diets: [Diet.vegan, Diet.vegetarian, Diet.halal],
      ).single.label,
      'Vegan · Halal option',
    );
  });

  test('picks badges follow the person’s order', () {
    final badges = stationBadges(
      [item('Egg whites', p: 90, c: 4, f: 0)],
      emphasis: [Emphasis.lowFat, Emphasis.protein],
    );
    expect(badges, [
      const StationBadge(picks, 'Lower fat'),
      const StationBadge(picks, 'High protein'),
    ]);
  });
}

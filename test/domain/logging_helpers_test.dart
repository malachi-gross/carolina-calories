import 'package:carolina_calories/data/models/dining.dart';
import 'package:carolina_calories/data/models/user.dart';
import 'package:carolina_calories/domain/dining/places.dart';
import 'package:carolina_calories/domain/food/meals.dart';
import 'package:carolina_calories/domain/nutrition/goals.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/dining/chain_screen.dart';
import 'package:carolina_calories/features/dining/dining_providers.dart';
import 'package:carolina_calories/features/dining/hall_screen.dart';
import 'package:carolina_calories/features/log/log_actions.dart';
import 'package:carolina_calories/features/onboarding/onboarding_flow.dart';
import 'package:flutter_test/flutter_test.dart';

/// 2026-12-05 at [h]:[m] campus time (EST, UTC−5).
DateTime at(int h, [int m = 0]) => DateTime.utc(2026, 12, 5, h + 5, m);

void main() {
  group('placeAt', () {
    test('recognises Chase inside its radius and nothing on the quad', () {
      expect(placeAt(35.90594, -79.04559)?.slug, 'chase');
      expect(placeAt(35.90620, -79.04580)?.name, 'Chase'); // ~35 m off
      expect(placeAt(35.91040, -79.04910)?.slug, 'top-of-lenoir');
      // Polk Place: between the two, near neither.
      expect(placeAt(35.9113, -79.0510), isNull);
      // Rams Head deck, ~200 m from Chase.
      expect(placeAt(35.9043, -79.0460), isNull);
    });

    test('distance is metres', () {
      final d = distanceM(35.90594, -79.04559, 35.91040, -79.04910);
      expect(d, closeTo(590, 30));
    });
  });

  group('meal slots for logging', () {
    test('a hall meal name wins over the clock', () {
      expect(slotForLogging('Late Lunch', at(16, 30)), MealSlot.lunch);
      expect(slotForLogging('Brunch', at(11)), MealSlot.lunch);
      expect(slotForLogging('Dinner', at(17)), MealSlot.dinner);
    });

    test('a café “Open” falls back to the clock', () {
      expect(slotForLogging('Open', at(8)), MealSlot.breakfast);
      expect(slotForLogging(null, at(18)), MealSlot.dinner);
      expect(slotForLogging('Late Night Snack', at(18)), MealSlot.snack);
    });

    test('chains plan the next main meal, nothing after dinner', () {
      expect(nextSlotAfter(at(9)), MealSlot.lunch);
      expect(nextSlotAfter(at(13)), MealSlot.dinner);
      expect(nextSlotAfter(at(19)), isNull);
    });
  });

  group('hallTargets', () {
    final meals = [
      Meal(name: 'Breakfast', startsAt: at(7), endsAt: at(10, 30)),
      Meal(name: 'Lunch', startsAt: at(11), endsAt: at(14, 30)),
      Meal(name: 'Dinner', startsAt: at(17), endsAt: at(20)),
    ];

    test('logs into the meal on now, plans the next one', () {
      final t = hallTargets(meals, 1, at(12));
      expect(t.logSlot, MealSlot.lunch);
      expect(t.planSlot, MealSlot.dinner);
    });

    test('plans the selected meal when it is ahead', () {
      expect(hallTargets(meals, 2, at(8)).planSlot, MealSlot.dinner);
      expect(hallTargets(meals, 1, at(8)).planSlot, MealSlot.lunch);
    });

    test('between meals logs by the clock; after dinner nothing to plan', () {
      expect(hallTargets(meals, 1, at(15)).logSlot, MealSlot.lunch);
      expect(hallTargets(meals, 2, at(21)).planSlot, isNull);
    });

    test('auto meal is the one on, else next, else last', () {
      expect(autoMealIndex(meals, at(12)), 1);
      expect(autoMealIndex(meals, at(15)), 2);
      expect(autoMealIndex(meals, at(22)), 2);
    });
  });

  group('picksBudget', () {
    const profile = UserProfile(goals: Goals(calories: 2000));
    Entry e(String meal, double kcal, {bool planned = false}) => Entry(
      date: '2026-12-05',
      meal: meal,
      name: 'x',
      calories: kcal,
      planned: planned,
    );

    test('shares what is left among the meals still to come', () {
      final b = picksBudget(
        profile: profile,
        today: [e('Breakfast', 500)],
        slot: MealSlot.lunch,
      );
      // 1500 left over lunch, dinner and snack (0.35 / 0.75).
      expect(b, closeTo(700, 0.5));
    });

    test('planned food does not count as eaten', () {
      final b = picksBudget(
        profile: profile,
        today: [e('Dinner', 900, planned: true)],
        slot: MealSlot.lunch,
      );
      expect(b, closeTo(2000 * 0.35 / 0.75, 0.5));
    });

    test('no goal or hidden calories means no budget', () {
      expect(
        picksBudget(profile: null, today: const [], slot: MealSlot.lunch),
        isNull,
      );
      expect(
        picksBudget(
          profile: const UserProfile(
            goals: Goals(calories: 2000),
            prefs: Prefs(hideCalories: true),
          ),
          today: const [],
          slot: MealSlot.lunch,
        ),
        isNull,
      );
    });

    test('over target leaves zero, not a negative budget', () {
      final b = picksBudget(
        profile: profile,
        today: [e('Lunch', 2400)],
        slot: MealSlot.dinner,
      );
      expect(b, 0);
    });
  });

  group('entryFor', () {
    const item = MenuItem(
      id: 'r1',
      name: 'Five-Spice Chicken',
      calories: 240,
      proteinG: 36,
      fatG: 9,
      servingSize: '4 oz',
    );
    const place = LogPlace(location: 'chase', locationName: 'Chase');
    final day = DayKey.parse('2026-12-05');

    test('uses summary macros and keeps unknowns missing', () {
      final en = entryFor(
        item,
        servings: 1.5,
        slot: MealSlot.dinner,
        day: day,
        planned: true,
        place: place,
      );
      expect(en.calories, 240);
      expect(en.servings, 1.5);
      expect(en.meal, 'Dinner');
      expect(en.planned, isTrue);
      expect(en.nutrients, {'protein_g': 36, 'fat_g': 9});
      expect(en.nutrients.containsKey('carbs_g'), isFalse);
      expect(en.recipeId, 'r1');
      expect(en.source, 'menu');
      expect(en.totalCalories, 360);
    });

    test('the full recipe wins when it arrived', () {
      final en = entryFor(
        item,
        recipe: const Recipe(
          id: 'r1',
          name: 'Five-Spice Chicken',
          calories: 250,
          servingSize: '4 oz (113 g)',
          nutrients: {'protein_g': 37, 'carbs_g': 2, 'sodium_mg': 410},
        ),
        servings: 1,
        slot: MealSlot.lunch,
        day: day,
        planned: false,
        place: place,
      );
      expect(en.calories, 250);
      expect(en.servingSize, '4 oz (113 g)');
      expect(en.nutrients['sodium_mg'], 410);
      expect(en.nutrients['fat_g'], 9); // from the summary
    });

    test('estimates calories from macros when they are all known', () {
      final en = entryFor(
        const MenuItem(id: 'x', name: 'x', proteinG: 10, carbsG: 20, fatG: 5),
        servings: 1,
        slot: MealSlot.snack,
        day: day,
        planned: false,
        place: place,
      );
      expect(en.calories, 165);
    });
  });

  group('onboarding', () {
    test('browse skips body stats and goals; track skips the goal', () {
      expect(stepsFor(Intent.browse), [
        OnboardingStep.intent,
        OnboardingStep.diet,
        OnboardingStep.notify,
        OnboardingStep.done,
      ]);
      expect(stepsFor(Intent.track), contains(OnboardingStep.body));
      expect(stepsFor(Intent.track), isNot(contains(OnboardingStep.goal)));
      expect(stepsFor(Intent.goal), contains(OnboardingStep.goal));
    });

    test('rate choices and labels in the person’s units', () {
      expect(rateChoices(GoalMode.lose, metric: true), [0.25, 0.5, 0.75]);
      expect(rateChoices(GoalMode.maintain, metric: false), isEmpty);
      final lb = rateChoices(GoalMode.gain, metric: false);
      expect(formatRate(lb.first, metric: false), '0.5 lb a week');
      expect(formatRate(lb.last, metric: false), '1 lb a week');
      expect(formatRate(-0.75, metric: true), '0.75 kg a week');
    });
  });

  group('chain sources', () {
    test('verified needs a source url and an as-of date', () {
      const subway = StaticMenu(
        location: 'subway',
        source: MenuSource(name: 'Subway', url: 'https://x', asOf: '2026-10'),
      );
      const cfa = StaticMenu(
        location: 'chick-fil-a',
        source: MenuSource(name: 'Legacy data'),
      );
      expect(isVerified(subway), isTrue);
      expect(isVerified(cfa), isFalse);
      expect(formatAsOf('2026-10'), 'Oct 2026');
      expect(formatAsOf('2025'), '2025');
      expect(formatAsOf(null), isNull);
    });
  });
}

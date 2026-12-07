import 'package:carolina_calories/domain/nutrition/totals.dart';
import 'package:flutter_test/flutter_test.dart';

class _E implements NutritionSource {
  _E(this.calories, this.nutrients, [this.servings = 1]);
  @override
  final double calories;
  @override
  final Map<String, double> nutrients;
  @override
  final double servings;
}

void main() {
  test('multiplies per-serving values by servings', () {
    final t = sumTotals([
      _E(200, {'protein_g': 10}, 2),
      _E(100, {'protein_g': 5}, 1.5),
    ]);
    expect(t.calories, 550);
    expect(t.proteinG, 27.5);
    expect(t.partial, isEmpty);
    expect(t.count, 2);
  });

  test('unknown stays unknown: partial keys and null totals', () {
    final t = sumTotals([
      _E(200, {'protein_g': 10, 'fat_g': 5}),
      _E(100, {'protein_g': 5}),
    ]);
    expect(t.fatG, 5);
    expect(t.isPartial('fat_g'), isTrue);
    expect(t.isPartial('protein_g'), isFalse);
    expect(t.carbsG, isNull, reason: 'nobody reported carbs, so not 0');
  });

  test('empty', () {
    expect(sumTotals(const []).calories, 0);
    expect(Totals.empty.proteinG, 0, reason: 'nothing eaten is a known zero');
    expect(sumTotals(const []).fatG, 0);
  });
}

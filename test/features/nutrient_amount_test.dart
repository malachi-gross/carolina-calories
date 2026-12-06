import 'package:carolina_calories/features/dining/item_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nutrient amounts drop a trailing .0', () {
    expect(formatNutrientAmount(0, 'mg'), '0 mg');
    expect(formatNutrientAmount(4, 'mg'), '4 mg');
    expect(formatNutrientAmount(2.5, 'mcg'), '2.5 mcg');
    expect(formatNutrientAmount(312.4, 'mg'), '312 mg');
    expect(formatNutrientAmount(null, 'mg'), '—');
  });
}

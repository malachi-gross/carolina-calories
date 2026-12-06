import 'package:carolina_calories/data/models/dining.dart';
import 'package:carolina_calories/features/dining/chain_screen.dart';
import 'package:flutter_test/flutter_test.dart';

StaticMenu menu(MenuSource? s) =>
    StaticMenu(location: 'x', locationName: 'X', source: s);

void main() {
  test('official, estimated and unverified chain nutrition', () {
    final official = menu(
      const MenuSource(name: 'Subway', url: 'https://s', asOf: '2026-10'),
    );
    final estimate = menu(
      const MenuSource(name: 'Estimated', kind: 'estimate'),
    );
    final legacy = menu(const MenuSource(name: 'Legacy data'));
    expect(NutritionTrust.of(official), NutritionTrust.official);
    expect(NutritionTrust.of(estimate), NutritionTrust.estimate);
    expect(NutritionTrust.of(legacy), NutritionTrust.unverified);
    expect(NutritionTrust.of(menu(null)), NutritionTrust.unverified);
    expect(
      NutritionTrust.official.label(official),
      'Official nutrition · as of Oct 2026',
    );
    expect(NutritionTrust.estimate.label(estimate), 'Estimated nutrition');
  });

  test('the estimate kind round-trips from Firestore JSON', () {
    final s = MenuSource.fromJson({'name': 'E', 'kind': 'estimate'});
    expect(s.kind, 'estimate');
  });
}

/// Diet tags and allergens as the backend stores them (dining.unc.edu class
/// names and the chain menu JSON), with display labels.
library;

enum Diet {
  vegan('vegan', 'Vegan'),
  vegetarian('vegetarian', 'Vegetarian'),
  halal('halal', 'Halal'),
  madeWithoutGluten('made-without-gluten', 'Made without gluten'),
  smartChoice('smart-choice', 'Smart choice'),
  local('local', 'Local'),
  organic('organic', 'Organic');

  const Diet(this.key, this.label);
  final String key;
  final String label;

  static Diet? fromKey(String key) {
    for (final d in values) {
      if (d.key == key) return d;
    }
    return null;
  }

  /// What the tag promises, where the label alone could mislead. Carolina
  /// Dining says "made without gluten", not "gluten free", on purpose: the
  /// kitchens are shared, so there's no promise about cross-contact.
  String? get note => switch (this) {
    madeWithoutGluten =>
      'Made without gluten ingredients, in kitchens that also handle '
          'gluten. Not a gluten-free promise; with celiac disease, ask staff.',
    _ => null,
  };

  /// Diets a person can require (the rest are informational tags).
  static const requirable = [vegan, vegetarian, halal, madeWithoutGluten];

  /// True if an item with [tags] satisfies this diet. Vegan implies vegetarian.
  bool satisfiedBy(Iterable<String> tags) {
    final t = tags.toSet();
    if (t.contains(key)) return true;
    return this == vegetarian && t.contains(vegan.key);
  }
}

/// What the person wants their picks to lean toward, beyond diet and
/// allergens. Lower and higher carbs exclude each other.
enum Emphasis {
  protein('protein', 'More protein'),
  lowFat('low_fat', 'Lower fat'),
  lowCarb('low_carb', 'Lower carb'),
  highCarb('high_carb', 'More carbs');

  const Emphasis(this.key, this.label);
  final String key;
  final String label;

  static Emphasis? fromKey(String key) {
    for (final e in values) {
      if (e.key == key) return e;
    }
    return null;
  }

  /// [current] with [e] switched, keeping lower/higher carbs exclusive.
  static List<String> toggle(List<String> current, Emphasis e) {
    final out = [...current];
    if (out.remove(e.key)) return out;
    if (e == lowCarb) out.remove(highCarb.key);
    if (e == highCarb) out.remove(lowCarb.key);
    return out..add(e.key);
  }
}

enum Allergen {
  milk('milk', 'Milk'),
  egg('egg', 'Egg'),
  wheat('wheat', 'Wheat'),
  gluten('gluten', 'Gluten'),
  soy('soy', 'Soy'),
  sesame('sesame', 'Sesame'),
  peanut('peanut', 'Peanut'),
  treeNuts('tree_nuts', 'Tree nuts'),
  fish('fish', 'Fish'),
  shellfish('shellfish', 'Shellfish');

  const Allergen(this.key, this.label);
  final String key;
  final String label;

  static const _aliases = {
    'soys': 'soy',
    'tree-nuts': 'tree_nuts',
    'treenuts': 'tree_nuts',
    'peanuts': 'peanut',
    'eggs': 'egg',
    'dairy': 'milk',
  };

  static String normalize(String key) {
    final k = key.trim().toLowerCase();
    return _aliases[k] ?? k;
  }

  static Allergen? fromKey(String key) {
    final k = normalize(key);
    for (final a in values) {
      if (a.key == k) return a;
    }
    return null;
  }
}

/// Allergens from [avoid] that an item with [itemAllergens] contains.
/// Avoiding gluten also flags wheat.
List<Allergen> allergenHits(
  Iterable<String> itemAllergens,
  Iterable<Allergen> avoid,
) {
  final has = itemAllergens.map(Allergen.normalize).toSet();
  return [
    for (final a in avoid)
      if (has.contains(a.key) ||
          (a == Allergen.gluten && has.contains(Allergen.wheat.key)))
        a,
  ];
}

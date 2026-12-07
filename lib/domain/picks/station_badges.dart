import '../food/dietary.dart';
import 'smart_picks.dart';

enum StationBadgeKind { favorite, diet, picks }

/// A short reason to open a collapsed station, drawn only from the person's
/// own settings: a favorite served today, their diet, their picks leaning.
/// Allergens are never a badge.
class StationBadge {
  const StationBadge(this.kind, this.label);
  final StationBadgeKind kind;
  final String label;

  @override
  bool operator ==(Object other) =>
      other is StationBadge && other.kind == kind && other.label == label;

  @override
  int get hashCode => Object.hash(kind, label);

  @override
  String toString() => 'StationBadge($kind, $label)';
}

/// The share of [emphasisCredit] an item needs to earn a picks badge.
/// With smart_picks' scales that is: high protein ≥ 30% of calories from
/// protein, lower fat ≤ 8.75% from fat, lower carb ≤ 10% from carbs, higher
/// carb ≥ 45% from carbs.
const badgeCredit = 0.75;

String emphasisBadgeLabel(Emphasis e) => switch (e) {
  Emphasis.protein => 'High protein',
  Emphasis.lowFat => 'Lower fat',
  Emphasis.lowCarb => 'Lower carb',
  Emphasis.highCarb => 'Higher carb',
};

/// "Halal option", "Vegan · Halal option". Vegan already says vegetarian.
String dietBadgeLabel(List<Diet> diets) {
  final shown = [
    for (final d in diets)
      if (!(d == Diet.vegetarian && diets.contains(Diet.vegan))) d.label,
  ];
  return '${shown.join(' · ')} option';
}

/// Whether an item favorited by id or by name (see [nameKey]).
bool isFavorite(PickCandidate c, Set<String> ids, Set<String> names) =>
    ids.contains(c.id) || names.contains(nameKey(c.name));

/// Up to [max] badges for a station's [items], favorite first, then diet,
/// then each picks leaning in the person's order.
///
/// Diet and picks badges count only items whose calories, protein, carbs and
/// fat are all posted and that hold none of the person's allergens. A
/// favorite counts whatever its nutrition: it's the person's own pick.
List<StationBadge> stationBadges(
  List<PickCandidate> items, {
  Set<String> favoriteIds = const {},
  Set<String> favoriteNames = const {},
  List<Diet> diets = const [],
  List<Allergen> avoid = const [],
  List<Emphasis> emphasis = const [],
  int max = 2,
}) {
  final out = <StationBadge>[];

  final fav = items
      .where((i) => isFavorite(i, favoriteIds, favoriteNames))
      .firstOrNull;
  if (fav != null) out.add(StationBadge(StationBadgeKind.favorite, fav.name));

  final eligible = items.where(
    (i) =>
        i.calories != null &&
        i.proteinG != null &&
        i.carbsG != null &&
        i.fatG != null &&
        allergenHits(i.allergens, avoid).isEmpty,
  );

  if (diets.isNotEmpty &&
      eligible.any((i) => diets.every((d) => d.satisfiedBy(i.tags)))) {
    out.add(StationBadge(StationBadgeKind.diet, dietBadgeLabel(diets)));
  }

  for (final e in emphasis) {
    if (eligible.any((i) => emphasisCredit(i, e) >= badgeCredit)) {
      out.add(StationBadge(StationBadgeKind.picks, emphasisBadgeLabel(e)));
    }
  }
  return out.take(max).toList();
}

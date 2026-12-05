import 'dart:math' as math;

/// A dining building the "You're at …" pin can recognise. Coordinates are
/// building centres; the radius covers the building, not the neighbourhood,
/// so walking past doesn't count.
class CampusPlace {
  const CampusPlace({
    required this.name,
    required this.slug,
    required this.lat,
    required this.lng,
    this.radiusM = 90,
  });

  /// "Chase", as in "You're at Chase".
  final String name;

  /// The hall menu this building pins.
  final String slug;
  final double lat, lng;
  final double radiusM;
}

const campusPlaces = [
  CampusPlace(name: 'Chase', slug: 'chase', lat: 35.90594, lng: -79.04559),
  CampusPlace(
    name: 'Lenoir',
    slug: 'top-of-lenoir',
    lat: 35.91040,
    lng: -79.04910,
    radiusM: 80,
  ),
];

/// Great-circle distance in metres.
double distanceM(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// The place whose radius contains the point, nearest first. Null when the
/// person isn't at a dining building.
CampusPlace? placeAt(
  double lat,
  double lng, {
  List<CampusPlace> places = campusPlaces,
}) {
  CampusPlace? best;
  var bestD = double.infinity;
  for (final p in places) {
    final d = distanceM(lat, lng, p.lat, p.lng);
    if (d <= p.radiusM && d < bestD) {
      best = p;
      bestD = d;
    }
  }
  return best;
}

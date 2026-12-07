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

/// A reading less sure than this can't tell one building from the street
/// outside, so it pins nothing. iOS "Precise Location: Off" gives ~1–3 km.
const maxFixAccuracyM = 100.0;

/// The place whose radius contains the point, nearest first. Null when the
/// person isn't at a dining building, or when [accuracyM] (the reading's
/// horizontal uncertainty in metres) is too coarse to say.
CampusPlace? placeAt(
  double lat,
  double lng, {
  double? accuracyM,
  List<CampusPlace> places = campusPlaces,
}) {
  if (accuracyM != null && (accuracyM.isNaN || accuracyM > maxFixAccuracyM)) {
    return null;
  }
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

/// What the phone lets the app know about where it is. Never prompts.
enum LocationAccess {
  granted,

  /// Permission refused (or not yet asked).
  denied,

  /// Location Services are off for the whole phone.
  servicesOff,

  /// Allowed, but only approximately (iOS Precise Location off, Android
  /// "approximate").
  reduced,
}

/// One position reading. [accuracyM] is the horizontal uncertainty radius.
typedef LocationFix = ({double lat, double lng, double accuracyM});

/// Where the "You're at …" pin stands.
enum HereStatus {
  /// The person hasn't turned the pin on.
  off,

  /// Turned on, but the phone says no; each wants its own fix in Settings.
  denied,
  servicesOff,
  reduced,

  /// Waiting on the first reading.
  checking,

  /// No hall here, or the reading was too rough to tell.
  away,

  /// Standing in [HereState.place].
  at,
}

class HereState {
  const HereState(this.status, [this.place]);
  const HereState.off() : this(HereStatus.off);
  const HereState.checking() : this(HereStatus.checking);

  final HereStatus status;
  final CampusPlace? place;

  /// The pin can't work until the person changes a phone setting.
  bool get blocked =>
      status == HereStatus.denied ||
      status == HereStatus.servicesOff ||
      status == HereStatus.reduced;

  @override
  bool operator ==(Object other) =>
      other is HereState && other.status == status && other.place == place;

  @override
  int get hashCode => Object.hash(status, place);

  @override
  String toString() => 'HereState($status, ${place?.slug})';
}

/// Folds the phone's answer into the pin's state. Pure; the provider feeds it.
HereState resolveHere({
  required bool enabled,
  required LocationAccess access,
  LocationFix? fix,
  List<CampusPlace> places = campusPlaces,
}) {
  if (!enabled) return const HereState.off();
  switch (access) {
    case LocationAccess.denied:
      return const HereState(HereStatus.denied);
    case LocationAccess.servicesOff:
      return const HereState(HereStatus.servicesOff);
    case LocationAccess.reduced:
      return const HereState(HereStatus.reduced);
    case LocationAccess.granted:
      if (fix == null) return const HereState(HereStatus.away);
      final place = placeAt(
        fix.lat,
        fix.lng,
        accuracyM: fix.accuracyM,
        places: places,
      );
      return place == null
          ? const HereState(HereStatus.away)
          : HereState(HereStatus.at, place);
  }
}

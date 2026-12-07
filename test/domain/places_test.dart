import 'package:carolina_calories/domain/dining/places.dart';
import 'package:flutter_test/flutter_test.dart';

const chase = (lat: 35.90594, lng: -79.04559);
LocationFix fix(double lat, double lng, [double accuracyM = 10]) =>
    (lat: lat, lng: lng, accuracyM: accuracyM);

void main() {
  group('placeAt', () {
    test('recognises each hall inside its radius', () {
      expect(placeAt(chase.lat, chase.lng)?.slug, 'chase');
      expect(placeAt(35.90620, -79.04580)?.name, 'Chase'); // ~35 m off
      expect(placeAt(35.91040, -79.04910)?.slug, 'top-of-lenoir');
    });

    test('nothing when no hall is close', () {
      // Polk Place: between the two, near neither.
      expect(placeAt(35.9113, -79.0510), isNull);
      // Rams Head deck, ~200 m from Chase.
      expect(placeAt(35.9043, -79.0460), isNull);
      // Franklin Street.
      expect(placeAt(35.9132, -79.0558), isNull);
    });

    test('the radius edge is inclusive and per hall', () {
      const tight = CampusPlace(
        name: 'A',
        slug: 'a',
        lat: 0,
        lng: 0,
        radiusM: 50,
      );
      // ~0.000449° of latitude is ~50 m.
      const edge = 50 / 111195;
      expect(placeAt(edge * 0.99, 0, places: const [tight])?.slug, 'a');
      expect(placeAt(edge * 1.02, 0, places: const [tight]), isNull);
    });

    test('overlapping radii pick the nearest building', () {
      const a = CampusPlace(name: 'A', slug: 'a', lat: 0, lng: 0, radiusM: 200);
      const b = CampusPlace(
        name: 'B',
        slug: 'b',
        lat: 0,
        lng: 0.001, // ~111 m east
        radiusM: 200,
      );
      expect(placeAt(0, 0.0002, places: const [a, b])?.slug, 'a');
      expect(placeAt(0, 0.0008, places: const [a, b])?.slug, 'b');
      // Order in the list doesn't matter.
      expect(placeAt(0, 0.0002, places: const [b, a])?.slug, 'a');
    });

    test('a rough reading pins nothing, even dead centre', () {
      expect(placeAt(chase.lat, chase.lng, accuracyM: 65)?.slug, 'chase');
      expect(
        placeAt(chase.lat, chase.lng, accuracyM: maxFixAccuracyM)?.slug,
        'chase',
      );
      expect(placeAt(chase.lat, chase.lng, accuracyM: 101), isNull);
      expect(placeAt(chase.lat, chase.lng, accuracyM: 1414), isNull);
      expect(placeAt(chase.lat, chase.lng, accuracyM: double.nan), isNull);
    });

    test('distance is metres', () {
      final d = distanceM(35.90594, -79.04559, 35.91040, -79.04910);
      expect(d, closeTo(590, 30));
      expect(distanceM(1, 2, 1, 2), 0);
    });
  });

  group('resolveHere', () {
    test('off wins over everything', () {
      expect(
        resolveHere(
          enabled: false,
          access: LocationAccess.granted,
          fix: fix(chase.lat, chase.lng),
        ),
        const HereState.off(),
      );
    });

    test('each phone setting is its own blocked state', () {
      for (final (access, status) in [
        (LocationAccess.denied, HereStatus.denied),
        (LocationAccess.servicesOff, HereStatus.servicesOff),
        (LocationAccess.reduced, HereStatus.reduced),
      ]) {
        final s = resolveHere(
          enabled: true,
          access: access,
          fix: fix(chase.lat, chase.lng),
        );
        expect(s.status, status);
        expect(s.blocked, isTrue);
        expect(s.place, isNull);
      }
    });

    test('at a hall, away from one, or no reading', () {
      final at = resolveHere(
        enabled: true,
        access: LocationAccess.granted,
        fix: fix(chase.lat, chase.lng),
      );
      expect(at.status, HereStatus.at);
      expect(at.place?.slug, 'chase');
      expect(at.blocked, isFalse);

      expect(
        resolveHere(
          enabled: true,
          access: LocationAccess.granted,
          fix: fix(35.9113, -79.0510),
        ).status,
        HereStatus.away,
      );
      expect(
        resolveHere(enabled: true, access: LocationAccess.granted).status,
        HereStatus.away,
      );
    });

    test('an inaccurate reading at Chase counts as away', () {
      expect(
        resolveHere(
          enabled: true,
          access: LocationAccess.granted,
          fix: fix(chase.lat, chase.lng, 500),
        ).status,
        HereStatus.away,
      );
    });
  });
}

import 'package:carolina_calories/data/models/dining.dart';
import 'package:carolina_calories/domain/dining/hours.dart';
import 'package:carolina_calories/features/dining/dining_providers.dart';
import 'package:carolina_calories/features/dining/dining_screen.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime.utc(2026, 12, 5, 17); // noon campus time

HoursLocation at(String slug, String name, String venue, {bool open = true}) =>
    HoursLocation(
      slug: slug,
      name: name,
      venue: venue,
      periods: [
        Period(
          name: 'Open',
          startsAt: open
              ? now.subtract(const Duration(hours: 1))
              : now.add(const Duration(hours: 3)),
          endsAt: now.add(const Duration(hours: 5)),
        ),
      ],
    );

StaticMenu chain(String slug, String name, String venue, {String? kind}) =>
    StaticMenu(
      location: slug,
      locationName: name,
      venue: venue,
      source: MenuSource(name: name, kind: kind),
    );

void main() {
  test('building names drop the street address', () {
    expect(buildingName('Chase Hall'), 'Chase Hall');
    expect(
      buildingName('Brinkhous-Bullitt Building: The Beach Cafe'),
      'The Beach Cafe',
    );
    expect(buildingName(''), 'Around campus');
    expect(
      buildingName(
        'Off-Campus *Flex/Convenience payments only available with orders '
        'through Takeout Central',
      ),
      'Off-Campus',
    );
  });

  test('chains join their building with hours; open buildings first', () {
    final hours = HoursDay(
      date: '2026-12-05',
      locations: [
        at('chase', 'Chase', 'Chase Hall', open: false),
        at('chick-fil-a', 'Chick-fil-A', 'Lenoir Hall'),
        at('mediterranean-deli', 'Mediterranean Deli', 'Lenoir Hall'),
        at(
          'mediterranean-deli-3',
          'Mediterranean Deli',
          'Brinkhous-Bullitt Building: The Beach Cafe',
          open: false,
        ),
      ],
    );
    final halls = buildHalls(
      hours,
      const [],
      now,
      chains: [
        chain('chick-fil-a', 'Chick-fil-A', 'Lenoir Hall'),
        chain('subway', 'Subway', 'Chase Hall'),
      ],
    );
    final bySlug = {for (final h in halls) h.slug: h};

    final cfa = bySlug['chick-fil-a']!;
    expect(cfa.chain, isNotNull);
    expect(cfa.state.status, HallStatus.open);
    expect(cfa.hasMenu, isTrue);

    final subway = bySlug['subway']!;
    expect(subway.hoursKnown, isFalse);
    expect(subway.state.status, HallStatus.closed);
    expect(subway.detail, 'No hours posted today');

    // Same name in two buildings: unique outside, plain inside.
    final deli = bySlug['mediterranean-deli']!;
    expect(deli.name, 'Mediterranean Deli · Lenoir Hall');
    expect(deli.rowName, 'Mediterranean Deli');

    final buildings = groupByBuilding(halls);
    expect(buildings.map((b) => b.name), [
      'Lenoir Hall', // open now
      'Chase Hall', // Chase opens later
      'The Beach Cafe',
    ]);
    expect(buildings.first.openCount, 2);
    expect(buildings[1].places.map((p) => p.rowName), ['Chase', 'Subway']);
  });

  test('a chain row says its menu is fixed and how far to trust it', () {
    final halls = buildHalls(
      null,
      const [],
      now,
      chains: [chain('alpaca', 'Alpaca', 'X', kind: 'estimate')],
    );
    expect(
      placeDetail(halls.single),
      'No hours posted today · Same menu every day · Estimated nutrition',
    );
  });
}

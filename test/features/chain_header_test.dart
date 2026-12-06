import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/dining/chain_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'log_flow_test.dart' show now, seed;

void main() {
  Future<void> addChain(
    FakeFirebaseFirestore db, {
    required bool withHours,
  }) async {
    final day = DayKey.of(now).id;
    final open = now.subtract(const Duration(hours: 1));
    if (withHours) {
      await db.collection('hours').doc(day).set({
        'date': day,
        'locations': [
          {
            'slug': 'bojangles',
            'name': 'Bojangles',
            'venue': 'Carolina Union',
            'periods': [
              {
                'name': 'Open',
                'starts_at': open,
                'ends_at': open.add(const Duration(hours: 8)),
              },
            ],
          },
        ],
      });
    }
    await db.collection('static_menus').doc('bojangles').set({
      'location': 'bojangles',
      'location_name': 'Bojangles',
      'venue': 'Carolina Union',
      'source': {'name': 'Bojangles', 'url': 'https://b', 'as_of': '2025-04'},
      'sections': <Object>[],
    });
  }

  testWidgets('a chain header shows its hours, like a hall', (t) async {
    final db = await seed();
    await addChain(db, withHours: true);
    await pumpScreen(
      t,
      const ChainScreen(slug: 'bojangles'),
      fakeApp(db, now: now),
    );
    final status = find.byKey(const Key('chain-status'));
    expect(status, findsOneWidget);
    expect(
      find.descendant(
        of: status,
        matching: find.textContaining(
          RegExp(r'^Open until .* · Carolina Union$'),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a chain with no hours today says so', (t) async {
    final db = await seed();
    await addChain(db, withHours: false);
    await pumpScreen(
      t,
      const ChainScreen(slug: 'bojangles'),
      fakeApp(db, now: now),
    );
    expect(find.text('No hours posted today · Carolina Union'), findsOneWidget);
  });
}

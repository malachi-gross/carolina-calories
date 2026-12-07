import 'package:carolina_calories/data/providers.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/dining/dining_providers.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final day = DayKey.parse('2026-12-05');

Map<String, dynamic> menu(String slug, String name) => {
  'location': slug,
  'location_name': name,
  'venue': '$name Hall',
  'date': day.id,
  'closed': false,
  'complete': true,
  'content_hash': 'x',
  'meals': const <Object>[],
};

/// Firestore ends a listener for good once the rules refuse it, which they
/// do the moment someone signs out. The dining streams must start over on
/// each sign-in rather than keep the old, dead listener.
void main() {
  late FakeFirebaseFirestore db;
  late ProviderContainer c;
  final uid = StateProvider<String?>((_) => 'guest');

  setUp(() {
    db = FakeFirebaseFirestore();
    c = ProviderContainer(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        uidProvider.overrideWith((ref) => ref.watch(uid)),
      ],
    );
  });
  tearDown(() => c.dispose());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('signed out, nothing is read and nothing errors', () async {
    c.read(uid.notifier).state = null;
    final sub = c.listen(menusProvider(day), (_, _) {});
    await settle();
    expect(sub.read().isLoading, isTrue);
    expect(sub.read().hasError, isFalse);
    expect(c.read(diningRepositoryProvider).signedIn, isFalse);
    expect(await c.read(diningRepositoryProvider).search('chick'), isEmpty);
  });

  test('signing out and back in opens fresh listeners', () async {
    await db
        .collection('menus')
        .doc('chase_${day.id}')
        .set(menu('chase', 'Chase'));
    final sub = c.listen(menusProvider(day), (_, _) {});
    await settle();
    expect(sub.read().value!.map((m) => m.location), ['chase']);
    final before = c.read(diningRepositoryProvider);

    c.read(uid.notifier).state = null;
    await settle();
    expect(c.read(diningRepositoryProvider), isNot(same(before)));

    // Written while signed out: only a new listener sees it.
    await db
        .collection('menus')
        .doc('lenoir_${day.id}')
        .set(menu('lenoir', 'Lenoir'));
    c.read(uid.notifier).state = 'email-user';
    await settle();
    await settle();
    expect(sub.read().value!.map((m) => m.location).toSet(), {
      'chase',
      'lenoir',
    });
    expect(c.read(diningRepositoryProvider).signedIn, isTrue);
  });

  test('linking a guest keeps the uid, so listeners stay put', () async {
    c.listen(menusProvider(day), (_, _) {});
    await settle();
    final before = c.read(diningRepositoryProvider);
    c.read(uid.notifier).state = 'guest';
    await settle();
    expect(c.read(diningRepositoryProvider), same(before));
  });
}

import 'dart:async';

import 'package:carolina_calories/app/push_wiring.dart';
import 'package:carolina_calories/data/models/user.dart';
import 'package:carolina_calories/data/providers.dart';
import 'package:carolina_calories/data/repositories/user_repositories.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/harness.dart';

void main() {
  late FakeNotifications notifications;
  late StreamController<UserProfile?> profile;
  late List<String> opened;
  late ProviderContainer container;

  ProviderContainer make({String? uid = 'u1'}) {
    final c = ProviderContainer(
      overrides: [
        uidProvider.overrideWithValue(uid),
        profileProvider.overrideWith((_) => profile.stream),
        notificationsServiceProvider.overrideWithValue(notifications),
        openRouteProvider.overrideWithValue(opened.add),
      ],
    );
    c.read(pushWiringProvider);
    return c;
  }

  setUp(() {
    notifications = FakeNotifications();
    profile = StreamController<UserProfile?>();
    opened = [];
  });
  tearDown(() {
    container.dispose();
    unawaited(profile.close());
  });

  UserProfile p({bool notify = false, bool onboarded = true}) => UserProfile(
    onboarded: onboarded,
    prefs: Prefs(notifyFavorites: notify),
  );

  test('registers while alerts are on, pauses when they go off', () async {
    container = make();
    profile.add(p(notify: true));
    await pumpEventQueue();
    expect(notifications.resumed, ['u1']);
    profile.add(p());
    await pumpEventQueue();
    expect(notifications.paused, greaterThanOrEqualTo(2));
    expect(notifications.resumed, ['u1']);
  });

  test('signed out: never registers', () async {
    container = make(uid: null);
    profile.add(p(notify: true));
    await pumpEventQueue();
    expect(notifications.resumed, isEmpty);
  });

  test('the alert that launched the app opens after onboarding', () async {
    notifications.launchRoute = '/dining';
    container = make();
    await pumpEventQueue();
    expect(opened, isEmpty); // profile still loading
    profile.add(p(onboarded: false));
    await pumpEventQueue();
    expect(opened, isEmpty);
    profile.add(p());
    await pumpEventQueue();
    expect(opened, ['/dining']);
    profile.add(p(notify: true));
    await pumpEventQueue();
    expect(opened, ['/dining']); // only once
  });

  test('a tapped alert opens its route', () async {
    container = make();
    profile.add(p());
    await pumpEventQueue();
    notifications.taps.add('/today');
    await pumpEventQueue();
    expect(opened, ['/today']);
  });

  // Regression: on a real launch the guest's profile resolves to null (no uid
  // yet) and then the auth stream delivers the uid, both before the next
  // provider flush. The scheduler then flushes prefsProvider, whose dependency
  // walk rebuilt uidProvider; the uid listener used to read prefsProvider
  // synchronously, rebuilding it in the middle of its own dependency walk and
  // throwing ConcurrentModificationError.
  test(
    'the uid arriving mid-flush does not rebuild prefs re-entrantly',
    () async {
      final auth = StreamController<String?>();
      final db = FakeFirebaseFirestore();
      final errors = <Object>[];
      await runZonedGuarded(() async {
        container = ProviderContainer(
          overrides: [
            uidProvider.overrideWith(
              (ref) => ref.watch(_fakeAuthProvider(auth.stream)).valueOrNull,
            ),
            profileRepositoryProvider.overrideWith(
              (ref) => ProfileRepository(db, ref.watch(uidProvider)!),
            ),
            notificationsServiceProvider.overrideWithValue(notifications),
            openRouteProvider.overrideWithValue(opened.add),
          ],
        );
        container.listen(pushWiringProvider, (_, _) {});
        auth.add('u1');
        await pumpEventQueue();
      }, (e, _) => errors.add(e));
      expect(errors, isEmpty);
      unawaited(auth.close());
    },
  );
}

final _fakeAuthProvider = StreamProvider.family<String?, Stream<String?>>(
  (ref, stream) => stream,
);

import 'dart:async';

import 'package:carolina_calories/app/push_wiring.dart';
import 'package:carolina_calories/data/models/user.dart';
import 'package:carolina_calories/data/providers.dart';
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
  tearDown(() async {
    container.dispose();
    await profile.close();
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
}

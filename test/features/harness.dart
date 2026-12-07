import 'dart:async';

import 'package:carolina_calories/data/device_services.dart';
import 'package:carolina_calories/data/providers.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/domain/dining/places.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const uid = 'u1';

class FakeNotifications implements NotificationsService {
  FakeNotifications({this.grant = true});
  final bool grant;
  int asked = 0;
  final disabled = <String>[];
  final resumed = <String>[];
  int paused = 0;
  String? launchRoute;
  final taps = StreamController<String>.broadcast();

  @override
  Future<bool> enable(String uid) async {
    asked++;
    return grant;
  }

  @override
  Future<void> resume(String uid) async => resumed.add(uid);

  @override
  void pause() => paused++;

  @override
  Future<void> disable(String uid) async => disabled.add(uid);

  @override
  Future<String?> initialRoute() async => launchRoute;

  @override
  Stream<String> get openedRoutes => taps.stream;
}

class FakeLocation implements LocationService {
  FakeLocation([
    ({double lat, double lng})? at,
    this.accessNow = LocationAccess.granted,
    this.accuracyM = 15,
  ]) : position = at;

  /// Where the phone is; null when it can't get a reading.
  ({double lat, double lng})? position;
  LocationAccess accessNow;
  double accuracyM;

  /// What [request] turns [accessNow] into (the person's answer).
  LocationAccess? answer;
  int reads = 0;
  final opened = <LocationAccess>[];

  @override
  Future<LocationAccess> request() async => accessNow = answer ?? accessNow;

  @override
  Future<LocationAccess> access() async => accessNow;

  @override
  Future<LocationFix?> current() async {
    reads++;
    final p = position;
    return p == null ? null : (lat: p.lat, lng: p.lng, accuracyM: accuracyM);
  }

  @override
  Future<void> openSettings(LocationAccess access) async => opened.add(access);
}

/// A signed-in guest on a fake Firestore, with the clock pinned to [now]
/// (no ticking timers left behind at the end of a test).
List<Override> fakeApp(
  FakeFirebaseFirestore db, {
  required DateTime now,
  NotificationsService? notifications,
  LocationService? location,
}) => [
  firestoreProvider.overrideWithValue(db),
  uidProvider.overrideWithValue(uid),
  todayProvider.overrideWith((_) => Stream.value(DayKey.of(now))),
  nowProvider.overrideWith((_) => Stream.value(now)),
  notificationsServiceProvider.overrideWithValue(
    notifications ?? FakeNotifications(),
  ),
  locationServiceProvider.overrideWithValue(location ?? FakeLocation()),
];

Future<void> pumpScreen(
  WidgetTester t,
  Widget screen,
  List<Override> overrides, {
  ThemeData? theme,
  Size size = const Size(390, 844),
}) async {
  t.view.physicalSize = size * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme ?? CcTheme.light(),
        home: screen,
      ),
    ),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 100));
}

/// The person's entries, as plain maps.
Future<List<Map<String, dynamic>>> entries(FakeFirebaseFirestore db) async {
  final q = await db.collection('users').doc(uid).collection('entries').get();
  return [for (final d in q.docs) d.data()];
}

Timestamp ts(DateTime t) => Timestamp.fromDate(t);

/// Opens every collapsed menu station, so tests can reach the rows.
Future<void> expandAll(WidgetTester t) async {
  final button = find.text('Expand all');
  if (button.evaluate().isEmpty) return;
  await t.tap(button);
  await t.pumpAndSettle();
}

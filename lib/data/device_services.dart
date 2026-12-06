import 'dart:async';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../domain/dining/places.dart';

/// Favorite alerts: the push permission, this device's registration under
/// `users/{uid}/devices/{fid}` (read by the `notify_favorites` function) and
/// taps on an alert.
abstract class NotificationsService {
  /// Asks for permission and, if granted, registers this device for [uid] in
  /// the background. Returns whether alerts are allowed; never waits for the
  /// registration itself.
  Future<bool> enable(String uid);

  /// Re-registers this device for [uid] if permission was already given,
  /// without prompting. Called on launch and when the account changes.
  Future<void> resume(String uid);

  /// Stops writing registrations (signed out, or alerts off).
  void pause();

  /// Alerts turned off, or signing out: removes this device from [uid].
  Future<void> disable(String uid);

  /// The in-app route of the alert that launched the app, if any.
  Future<String?> initialRoute();

  /// Routes of alerts tapped while the app was running.
  Stream<String> get openedRoutes;
}

/// Where a tapped alert should go, from its data payload. Only the app's own
/// tab roots and their children are allowed.
String? routeFromPush(Map<String, dynamic> data) {
  final raw = data['route'];
  if (raw is! String) return null;
  final uri = Uri.tryParse(raw);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  const roots = ['/dining', '/today', '/progress', '/me'];
  final path = uri.path;
  final ok = roots.any((r) => path == r || path.startsWith('$r/'));
  return ok ? path : null;
}

/// The platform side of push, so [DeviceRegistry] can be tested.
abstract class PushPlatform {
  String get platform;
  Future<bool> requestPermission();

  /// Whether permission was already given. Never prompts.
  Future<bool> isAuthorized();

  /// Starts registration; the id arrives on [registrations].
  Future<void> register();

  /// Firebase Installation IDs, the send target for this app instance.
  Stream<String> get registrations;
  Future<Map<String, dynamic>?> initialTap();
  Stream<Map<String, dynamic>> get taps;
}

class FcmPushPlatform implements PushPlatform {
  FcmPushPlatform(this._m) {
    // An alert that arrives while the app is open still shows as a banner.
    unawaited(
      _m
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          )
          .catchError((Object _) {}),
    );
  }
  final FirebaseMessaging _m;

  static bool _granted(NotificationSettings s) =>
      s.authorizationStatus == AuthorizationStatus.authorized ||
      s.authorizationStatus == AuthorizationStatus.provisional;

  @override
  String get platform => Platform.isIOS ? 'ios' : 'android';

  @override
  Future<bool> requestPermission() async =>
      _granted(await _m.requestPermission());

  @override
  Future<bool> isAuthorized() async =>
      _granted(await _m.getNotificationSettings());

  @override
  Future<void> register() => _m.register();

  @override
  Stream<String> get registrations => _m.onRegistered;

  @override
  Future<Map<String, dynamic>?> initialTap() async =>
      (await _m.getInitialMessage())?.data;

  @override
  Stream<Map<String, dynamic>> get taps =>
      FirebaseMessaging.onMessageOpenedApp.map((m) => m.data);
}

/// Keeps `users/{uid}/devices/{fid}` in step with this device. Writes are
/// never awaited by callers: Firestore applies them locally at once and
/// syncs when it can.
class DeviceRegistry implements NotificationsService {
  DeviceRegistry(this._db, this._push) {
    _sub = _push.registrations.listen(_onRegistered, onError: (Object _) {});
  }

  final FirebaseFirestore _db;
  final PushPlatform _push;
  late final StreamSubscription<String> _sub;

  /// This app instance's id, once known.
  String? _fid;

  /// The account registrations are written for; null while paused.
  String? _uid;

  DocumentReference<Map<String, dynamic>> _doc(String uid, String fid) =>
      _db.collection('users').doc(uid).collection('devices').doc(fid);

  @override
  Future<bool> enable(String uid) async {
    final bool ok;
    try {
      ok = await _push.requestPermission();
    } on Object catch (e) {
      debugPrint('Notification permission failed: $e');
      return false;
    }
    if (ok) _start(uid);
    return ok;
  }

  @override
  Future<void> resume(String uid) async {
    if (_uid == uid) return;
    try {
      if (!await _push.isAuthorized()) return;
    } on Object {
      return;
    }
    _start(uid);
  }

  @override
  void pause() => _uid = null;

  @override
  Future<void> disable(String uid) async {
    if (_uid == uid) _uid = null;
    final fid = _fid;
    if (fid == null) return;
    await _doc(uid, fid).delete();
  }

  @override
  Future<String?> initialRoute() async {
    try {
      final data = await _push.initialTap();
      return data == null ? null : routeFromPush(data);
    } on Object {
      return null;
    }
  }

  @override
  Stream<String> get openedRoutes =>
      _push.taps.map(routeFromPush).where((r) => r != null).cast<String>();

  void _start(String uid) {
    _uid = uid;
    final fid = _fid;
    if (fid != null) _write(uid, fid);
    unawaited(
      _push.register().catchError((Object e) {
        // No APNs token (some simulators) or offline: try again next launch.
        debugPrint('Push registration failed: $e');
      }),
    );
  }

  void _onRegistered(String fid) {
    final old = _fid;
    _fid = fid;
    final uid = _uid;
    if (uid == null) return;
    if (old != null && old != fid) {
      unawaited(_doc(uid, old).delete().catchError((Object _) {}));
    }
    _write(uid, fid);
  }

  void _write(String uid, String fid) {
    unawaited(
      _doc(uid, fid)
          .set({
            'platform': _push.platform,
            'updated_at': FieldValue.serverTimestamp(),
          })
          .catchError((Object e) {
            debugPrint('Couldn’t save this device for alerts: $e');
          }),
    );
  }

  void dispose() => unawaited(_sub.cancel());
}

/// While-in-use location, only for the "You're at Chase" pin.
/// While-in-use location for the "You're at …" pin. Positions are matched
/// against [campusPlaces] on the phone and never stored or sent anywhere.
abstract class LocationService {
  /// Asks for while-in-use permission if it hasn't been refused yet, then
  /// says where things stand.
  Future<LocationAccess> request();

  /// Where things stand, without prompting.
  Future<LocationAccess> access();

  /// One fresh reading, or null when unavailable. Never prompts.
  Future<LocationFix?> current();

  /// Opens the screen that fixes [access]: the app's own settings, or the
  /// phone's Location Services.
  Future<void> openSettings(LocationAccess access);
}

class GeolocatorLocationService implements LocationService {
  static bool _allowed(LocationPermission p) =>
      p == LocationPermission.whileInUse || p == LocationPermission.always;

  @override
  Future<LocationAccess> request() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.servicesOff;
      }
      if (await Geolocator.checkPermission() == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
    } on Object catch (_) {
      return LocationAccess.denied;
    }
    return access();
  }

  @override
  Future<LocationAccess> access() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.servicesOff;
      }
      if (!_allowed(await Geolocator.checkPermission())) {
        return LocationAccess.denied;
      }
      return await Geolocator.getLocationAccuracy() ==
              LocationAccuracyStatus.reduced
          ? LocationAccess.reduced
          : LocationAccess.granted;
    } on Object catch (_) {
      return LocationAccess.denied;
    }
  }

  Future<LocationFix?>? _reading;

  /// Calls that overlap share one reading: on iOS a second concurrent
  /// request can cancel the first (a permission prompt closing fires a
  /// foreground check at the same moment the pin refreshes).
  @override
  Future<LocationFix?> current() =>
      _reading ??= _read().whenComplete(() => _reading = null);

  Future<LocationFix?> _read() async {
    try {
      if (!_allowed(await Geolocator.checkPermission())) return null;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return (lat: pos.latitude, lng: pos.longitude, accuracyM: pos.accuracy);
    } on Object catch (_) {
      return null;
    }
  }

  @override
  Future<void> openSettings(LocationAccess access) async {
    try {
      // iOS can't deep-link to Location Services; the app's page is the
      // nearest, and says "Location: Never" when services are off.
      if (access == LocationAccess.servicesOff && !Platform.isIOS) {
        await Geolocator.openLocationSettings();
      } else {
        await Geolocator.openAppSettings();
      }
    } on Object catch (_) {}
  }
}

import 'dart:async';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';

/// Push permission and device registration for favorite alerts.
abstract class NotificationsService {
  /// Asks for permission and, if granted, stores this device's token under
  /// `users/{uid}/devices/{token}`. Returns whether alerts are allowed.
  Future<bool> enable(String uid);
}

class FirebaseNotificationsService implements NotificationsService {
  FirebaseNotificationsService(this._db, this._messaging);
  final FirebaseFirestore _db;
  final FirebaseMessaging _messaging;

  @override
  Future<bool> enable(String uid) async {
    final settings = await _messaging.requestPermission();
    final ok =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
    if (!ok) return false;
    try {
      // The simulator has no APNs token; permission still counts.
      final next = _messaging.onRegistered.first;
      await _messaging.register();
      final token = await next.timeout(const Duration(seconds: 8));
      await _db
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(token)
          .set({
            'platform': Platform.isIOS ? 'ios' : 'android',
            'updated_at': FieldValue.serverTimestamp(),
          });
    } on Object catch (_) {}
    return true;
  }
}

/// While-in-use location, only for the "You're at Chase" pin.
abstract class LocationService {
  /// Asks for while-in-use permission if needed. True when granted.
  Future<bool> request();

  /// Current position, or null when unavailable or not permitted. Never
  /// prompts.
  Future<({double lat, double lng})?> current();
}

class GeolocatorLocationService implements LocationService {
  @override
  Future<bool> request() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    return p == LocationPermission.whileInUse || p == LocationPermission.always;
  }

  @override
  Future<({double lat, double lng})?> current() async {
    try {
      final p = await Geolocator.checkPermission();
      if (p != LocationPermission.whileInUse &&
          p != LocationPermission.always) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return (lat: pos.latitude, lng: pos.longitude);
    } on Object catch (_) {
      return null;
    }
  }
}

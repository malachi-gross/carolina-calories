import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';

/// Service that manages favorite stations for dining locations.
/// Allows users to favorite stations (e.g., "Grill", "Salad Bar") so they appear
/// at the top of the menu for any mealtime at that location.
class StationFavoritesService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Set<String> _favoriteStations = {};
  String? _currentLocationId;

  Set<String> get favoriteStations => _favoriteStations;
  String? get currentLocationId => _currentLocationId;

  /// Check if a station is favorited
  bool isFavorite(String stationName) => _favoriteStations.contains(stationName);

  /// Load favorites for a specific location
  Future<void> loadFavorites(String locationId) async {
    if (_auth.currentUser == null) return;

    _currentLocationId = locationId;

    try {
      final docSnapshot = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('favorite_stations')
          .doc(locationId)
          .get();

      if (docSnapshot.exists) {
        final data = docSnapshot.data();
        if (data != null && data['stations'] != null) {
          _favoriteStations = Set<String>.from(data['stations'] as List);
        } else {
          _favoriteStations = {};
        }
      } else {
        _favoriteStations = {};
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error loading station favorites: $e');
      _favoriteStations = {};
      notifyListeners();
    }
  }

  /// Toggle favorite status for a station
  Future<void> toggleFavorite(String stationName) async {
    if (_auth.currentUser == null || _currentLocationId == null) return;

    try {
      if (_favoriteStations.contains(stationName)) {
        _favoriteStations.remove(stationName);
      } else {
        _favoriteStations.add(stationName);
      }

      notifyListeners();

      // Persist to Firestore
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('favorite_stations')
          .doc(_currentLocationId)
          .set({
        'stations': _favoriteStations.toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error toggling station favorite: $e');
      // Revert on error
      if (_favoriteStations.contains(stationName)) {
        _favoriteStations.remove(stationName);
      } else {
        _favoriteStations.add(stationName);
      }
      notifyListeners();
    }
  }

  /// Sort stations with favorites first, maintaining relative order within groups
  List<Station> sortStations(List<Station> stations) {
    final favorites = <Station>[];
    final nonFavorites = <Station>[];

    for (final station in stations) {
      if (_favoriteStations.contains(station.name)) {
        favorites.add(station);
      } else {
        nonFavorites.add(station);
      }
    }

    return [...favorites, ...nonFavorites];
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';

/// Service that manages menu and manual favorites.
/// Consolidates favorites management from favorites_page.dart and carolina_nutrition_info.dart.
class FavoritesService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Menu favorites (from dining halls)
  List<FavoriteWithAvailability> _menuFavorites = [];

  // Manual favorites (custom entries)
  List<FoodEntry> _manualFavorites = [];

  // Loading state tracking
  bool _isLoading = true;
  final Map<String, bool> _isLoadingAvailability = {};

  // Cache for menu data
  final Map<String, _MenuData> _menuCache = {};
  final Map<String, Future<_MenuData>> _pendingMenuFetches = {};

  // Getters
  List<FavoriteWithAvailability> get menuFavorites => _menuFavorites;
  List<FoodEntry> get manualFavorites => _manualFavorites;
  bool get isLoading => _isLoading;
  bool isLoadingAvailability(String foodItem) =>
      _isLoadingAvailability[foodItem] ?? false;

  String? get currentUserId => _auth.currentUser?.uid;

  /// Load all favorites
  Future<void> loadFavorites() async {
    if (_auth.currentUser == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final manualSnapshot = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('manual_favorites')
          .get();

      final menuSnapshot = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('menu_favorites')
          .get();

      _manualFavorites = manualSnapshot.docs
          .map((doc) => FoodEntry.fromJson(doc.data()))
          .toList();

      _menuFavorites = menuSnapshot.docs
          .map((doc) => FavoriteWithAvailability(
              foodEntry: FoodEntry.fromJson(doc.data())))
          .toList();

      // Load availability for each menu favorite
      for (var favorite in _menuFavorites) {
        _loadAvailabilityForItem(favorite.foodEntry);
      }
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load availability for a menu favorite using FirebaseMenuService
  Future<void> _loadAvailabilityForItem(FoodEntry foodEntry) async {
    _isLoadingAvailability[foodEntry.foodItem] = true;
    notifyListeners();

    try {
      final dates = List.generate(7, (index) {
        final date = DateTime.now().add(Duration(days: index));
        return DateFormat('yyyy-MM-dd').format(date);
      });

      DateTime? nextChaseDate;
      DateTime? nextLenoirDate;
      final foodItemLower = foodEntry.foodItem.toLowerCase();

      for (var date in dates) {
        // Check Chase
        if (nextChaseDate == null) {
          final chaseMenu = await _fetchMenuForDate('chase', date);
          if (chaseMenu.items.contains(foodItemLower)) {
            nextChaseDate = DateFormat('yyyy-MM-dd').parse(date);
          }
        }

        // Check Lenoir
        if (nextLenoirDate == null) {
          final lenoirMenu = await _fetchMenuForDate('top-of-lenoir', date);
          if (lenoirMenu.items.contains(foodItemLower)) {
            nextLenoirDate = DateFormat('yyyy-MM-dd').parse(date);
          }
        }

        if (nextChaseDate != null && nextLenoirDate != null) break;
      }

      final index = _menuFavorites
          .indexWhere((f) => f.foodEntry.foodItem == foodEntry.foodItem);
      if (index != -1) {
        _menuFavorites[index] = FavoriteWithAvailability(
          foodEntry: foodEntry,
          nextChaseDate: nextChaseDate,
          nextLenoirDate: nextLenoirDate,
        );
      }
    } catch (e) {
      debugPrint('Error loading availability for ${foodEntry.foodItem}: $e');
    } finally {
      _isLoadingAvailability[foodEntry.foodItem] = false;
      notifyListeners();
    }
  }

  /// Fetch menu for a date using Firebase cache
  Future<_MenuData> _fetchMenuForDate(String location, String date) async {
    final cacheKey = '$location-$date';

    // Return cached data if available
    if (_menuCache.containsKey(cacheKey)) {
      return _menuCache[cacheKey]!;
    }

    // Return pending fetch if one exists
    if (_pendingMenuFetches.containsKey(cacheKey)) {
      return _pendingMenuFetches[cacheKey]!;
    }

    // Create new fetch using FirebaseMenuService
    final future = _fetchMenuFromFirebase(location, date);
    _pendingMenuFetches[cacheKey] = future;

    try {
      final result = await future;
      _menuCache[cacheKey] = result;
      _pendingMenuFetches.remove(cacheKey);
      return result;
    } catch (e) {
      _pendingMenuFetches.remove(cacheKey);
      rethrow;
    }
  }

  Future<_MenuData> _fetchMenuFromFirebase(String location, String date) async {
    try {
      final dailyMenu = await FirebaseMenuService.getMenuData(location, date);

      if (dailyMenu != null) {
        final items = <String>[];
        for (var meal in dailyMenu.mealtimes) {
          for (var station in meal.stations) {
            for (var item in station.items) {
              items.add(item.name.toLowerCase());
            }
          }
        }
        return _MenuData(location: location, date: date, items: items);
      }

      return _MenuData(location: location, date: date, items: []);
    } catch (e) {
      debugPrint('Error fetching menu for $location on $date: $e');
      return _MenuData(location: location, date: date, items: []);
    }
  }

  /// Add a menu favorite
  Future<void> addMenuFavorite(FoodEntry entry) async {
    if (_auth.currentUser == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('menu_favorites')
          .doc(entry.foodItem)
          .set(entry.toJson());

      final newFavorite = FavoriteWithAvailability(foodEntry: entry);
      _menuFavorites.add(newFavorite);
      notifyListeners();

      // Load availability
      _loadAvailabilityForItem(entry);
    } catch (e) {
      debugPrint('Error adding menu favorite: $e');
      rethrow;
    }
  }

  /// Remove a menu favorite
  Future<void> removeMenuFavorite(FavoriteWithAvailability favorite) async {
    if (_auth.currentUser == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('menu_favorites')
          .doc(favorite.foodEntry.foodItem)
          .delete();

      _menuFavorites.removeWhere(
          (item) => item.foodEntry.foodItem == favorite.foodEntry.foodItem);
      notifyListeners();
    } catch (e) {
      debugPrint('Error removing menu favorite: $e');
      rethrow;
    }
  }

  /// Add a manual favorite
  Future<void> addManualFavorite(FoodEntry entry) async {
    if (_auth.currentUser == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('manual_favorites')
          .doc(entry.foodItem)
          .set(entry.toJson());

      _manualFavorites.add(entry);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding manual favorite: $e');
      rethrow;
    }
  }

  /// Remove a manual favorite
  Future<void> removeManualFavorite(FoodEntry favorite) async {
    if (_auth.currentUser == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('manual_favorites')
          .doc(favorite.foodItem)
          .delete();

      _manualFavorites.removeWhere((item) => item.foodItem == favorite.foodItem);
      notifyListeners();
    } catch (e) {
      debugPrint('Error removing manual favorite: $e');
      rethrow;
    }
  }

  /// Check if item is a menu favorite
  bool isMenuFavorite(String foodItem) {
    return _menuFavorites.any((f) => f.foodEntry.foodItem == foodItem);
  }

  /// Check if item is a manual favorite
  bool isManualFavorite(String foodItem) {
    return _manualFavorites.any((f) => f.foodItem == foodItem);
  }

  /// Refresh all favorites and availability
  Future<void> refresh() async {
    _menuCache.clear();
    await loadFavorites();
  }

  /// Clear all favorites and cache
  void clear() {
    _menuFavorites.clear();
    _manualFavorites.clear();
    _menuCache.clear();
    _pendingMenuFetches.clear();
    _isLoadingAvailability.clear();
    _isLoading = true;
    notifyListeners();
  }
}

/// Data class for menu cache
class _MenuData {
  final String location;
  final String date;
  final List<String> items;

  _MenuData({
    required this.location,
    required this.date,
    required this.items,
  });
}

/// Data class for favorite with availability info
class FavoriteWithAvailability {
  final FoodEntry foodEntry;
  final DateTime? nextChaseDate;
  final DateTime? nextLenoirDate;

  FavoriteWithAvailability({
    required this.foodEntry,
    this.nextChaseDate,
    this.nextLenoirDate,
  });
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// Menu-specific nutrition info that includes serving size (used for display)
class MenuNutritionInfo {
  final int? calories;
  final String? servingSize;
  final double? totalFat;
  final double? saturatedFat;
  final double? transFat;
  final double? cholesterol;
  final double? sodium;
  final double? totalCarbohydrates;
  final double? dietaryFiber;
  final double? sugars;
  final double? protein;

  MenuNutritionInfo({
    this.calories,
    this.servingSize,
    this.totalFat,
    this.saturatedFat,
    this.transFat,
    this.cholesterol,
    this.sodium,
    this.totalCarbohydrates,
    this.dietaryFiber,
    this.sugars,
    this.protein,
  });

  factory MenuNutritionInfo.fromMap(Map<String, dynamic> data) {
    return MenuNutritionInfo(
      calories: data['calories'],
      servingSize: data['serving_size'],
      totalFat: (data['total_fat']?['amount'] as num?)?.toDouble(),
      saturatedFat: (data['saturated_fat']?['amount'] as num?)?.toDouble(),
      transFat: (data['trans_fat']?['amount'] as num?)?.toDouble(),
      cholesterol: (data['cholesterol']?['amount'] as num?)?.toDouble(),
      sodium: (data['sodium']?['amount'] as num?)?.toDouble(),
      totalCarbohydrates: (data['total_carbohydrates']?['amount'] as num?)?.toDouble(),
      dietaryFiber: (data['dietary_fiber']?['amount'] as num?)?.toDouble(),
      sugars: (data['sugars']?['amount'] as num?)?.toDouble(),
      protein: (data['protein']?['amount'] as num?)?.toDouble(),
    );
  }
}

class FoodItem {
  final String name;
  final String recipeId;
  final List<String> allergens;
  final List<String> properties;
  final MenuNutritionInfo? nutrition;

  FoodItem({
    required this.name,
    required this.recipeId,
    required this.allergens,
    required this.properties,
    this.nutrition,
  });

  factory FoodItem.fromMap(Map<String, dynamic> data) {
    return FoodItem(
      name: data['name'],
      recipeId: data['recipe_id'],
      allergens: List<String>.from(data['allergens'] ?? []),
      properties: List<String>.from(data['properties'] ?? []),
      nutrition: data['nutrition'] != null
          ? MenuNutritionInfo.fromMap(data['nutrition'])
          : null,
    );
  }
}

class Station {
  final String name;
  final List<FoodItem> items;

  Station({required this.name, required this.items});

  factory Station.fromMap(Map<String, dynamic> data) {
    var itemsList = <FoodItem>[];
    if (data['items'] is List) {
      itemsList = (data['items'] as List)
          .map((itemData) => FoodItem.fromMap(itemData))
          .toList();
    }
    return Station(
      name: data['name'],
      items: itemsList,
    );
  }
}

class Meal {
  final String name;
  final String? startTime;
  final String? endTime;
  final List<Station> stations;

  Meal({
    required this.name,
    this.startTime,
    this.endTime,
    required this.stations,
  });

  factory Meal.fromMap(Map<String, dynamic> data) {
    var stationsList = <Station>[];
    if (data['stations'] is List) {
      stationsList = (data['stations'] as List)
          .map((stationData) => Station.fromMap(stationData))
          .toList();
    }
    return Meal(
      name: data['name'],
      startTime: data['start_time'],
      endTime: data['end_time'],
      stations: stationsList,
    );
  }
}

/// Represents a single change entry in the menu change log
class MenuChangeLogEntry {
  final String changeType;
  final String details;
  final DateTime? timestamp;

  MenuChangeLogEntry({
    required this.changeType,
    required this.details,
    this.timestamp,
  });

  factory MenuChangeLogEntry.fromMap(Map<String, dynamic> data) {
    DateTime? timestamp;
    if (data['timestamp'] != null) {
      timestamp = DateTime.parse(data['timestamp']);
    }
    return MenuChangeLogEntry(
      changeType: data['change_type'] ?? 'unknown',
      details: data['details'] ?? '',
      timestamp: timestamp,
    );
  }
}

class DailyMenu {
  final String locationId;
  final String locationName;
  final String? date;
  final DateTime? scrapedAt;
  final DateTime? lastUpdated;
  final bool isStatic;
  final List<Meal> mealtimes;

  // Freshness tracking fields
  final DateTime? lastCheckedAt;
  final String? contentHash;
  final int version;
  final List<MenuChangeLogEntry> changeLog;

  DailyMenu({
    required this.locationId,
    required this.locationName,
    this.date,
    this.scrapedAt,
    this.lastUpdated,
    this.isStatic = false,
    required this.mealtimes,
    this.lastCheckedAt,
    this.contentHash,
    this.version = 1,
    this.changeLog = const [],
  });

  /// Returns true if the menu data might be stale (not checked in over 6 hours)
  bool get isPotentiallyStale {
    if (lastCheckedAt == null) return true;
    const staleDuration = Duration(hours: 6);
    return DateTime.now().difference(lastCheckedAt!) > staleDuration;
  }

  /// Returns a human-readable freshness label
  String get freshnessLabel {
    if (lastCheckedAt == null) return 'Unknown';

    final diff = DateTime.now().difference(lastCheckedAt!);

    if (diff.inMinutes < 60) {
      return 'Updated ${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return 'Updated ${diff.inHours}h ago';
    } else {
      return 'Updated ${diff.inDays}d ago';
    }
  }

  /// Returns true if menu was recently updated (within last 30 minutes)
  bool get wasRecentlyUpdated {
    if (lastCheckedAt == null) return false;
    return DateTime.now().difference(lastCheckedAt!).inMinutes < 30;
  }

  /// Returns the most recent change if available
  MenuChangeLogEntry? get latestChange {
    if (changeLog.isEmpty) return null;
    return changeLog.last;
  }

  factory DailyMenu.fromMap(Map<String, dynamic> data) {
    var mealtimesList = <Meal>[];
    if (data['mealtimes'] is List) {
      mealtimesList = (data['mealtimes'] as List)
          .map((mealData) => Meal.fromMap(mealData))
          .toList();
    }

    DateTime? scrapedAt;
    if (data['scraped_at'] != null) {
      scrapedAt = DateTime.parse(data['scraped_at']);
    }

    DateTime? lastUpdated;
    if (data['last_updated'] != null) {
      if (data['last_updated'] is String) {
        lastUpdated = DateTime.parse(data['last_updated']);
      }
    }

    DateTime? lastCheckedAt;
    if (data['last_checked_at'] != null) {
      lastCheckedAt = DateTime.parse(data['last_checked_at']);
    }

    List<MenuChangeLogEntry> changeLog = [];
    if (data['change_log'] is List) {
      changeLog = (data['change_log'] as List)
          .map((entry) => MenuChangeLogEntry.fromMap(entry))
          .toList();
    }

    return DailyMenu(
      locationId: data['location_id'],
      locationName: data['location_name'],
      date: data['date'],
      scrapedAt: scrapedAt,
      lastUpdated: lastUpdated,
      isStatic: data['is_static'] ?? false,
      mealtimes: mealtimesList,
      lastCheckedAt: lastCheckedAt,
      contentHash: data['content_hash'],
      version: data['version'] ?? 1,
      changeLog: changeLog,
    );
  }
}

class FirebaseMenuService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get menu data directly from Firestore for a specific location and date
  /// Data is stored at: locations/{locationId}/daily_menus/{date}
  static Future<DailyMenu?> getMenuData(String location, String date) async {
    try {
      debugPrint('Fetching menu data for location: $location, date: $date');

      // Get the document directly using the correct path structure
      final docSnapshot = await _firestore
          .collection('locations')
          .doc(location)
          .collection('daily_menus')
          .doc(date)
          .get();

      if (docSnapshot.exists) {
        final docData = docSnapshot.data();
        if (docData != null) {
          debugPrint('Found menu data at locations/$location/daily_menus/$date');
          return DailyMenu.fromMap(docData);
        }
      }

      debugPrint('No menu data found for $location on $date');
      return null;
    } catch (e) {
      debugPrint('Error fetching menu data: $e');
      return null;
    }
  }

  /// Get menu data for today
  static Future<DailyMenu?> getTodayMenu(String location) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return getMenuData(location, dateStr);
  }

  /// Get menu data for a specific date
  static Future<DailyMenu?> getMenuForDate(
      String location, DateTime date) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    return getMenuData(location, dateStr);
  }

  /// Check if menu data exists for a location and date
  static Future<bool> hasMenuData(String location, String date) async {
    try {
      final docSnapshot = await _firestore
          .collection('locations')
          .doc(location)
          .collection('daily_menus')
          .doc(date)
          .get();

      return docSnapshot.exists;
    } catch (e) {
      debugPrint('Error checking menu data existence: $e');
      return false;
    }
  }

  /// Get static menu data for chain restaurants (Chick-fil-A, Subway, etc.)
  /// Data is stored at: locations/{locationId}/static_menu/current
  static Future<DailyMenu?> getStaticMenu(String location) async {
    try {
      debugPrint('Fetching static menu for location: $location');

      final docSnapshot = await _firestore
          .collection('locations')
          .doc(location)
          .collection('static_menu')
          .doc('current')
          .get();

      if (docSnapshot.exists) {
        final docData = docSnapshot.data();
        if (docData != null) {
          debugPrint('Found static menu at locations/$location/static_menu/current');
          return DailyMenu.fromMap(docData);
        }
      }

      debugPrint('No static menu found for $location');
      return null;
    } catch (e) {
      debugPrint('Error fetching static menu: $e');
      return null;
    }
  }

  /// Unified method to get menu data - routes to daily or static based on isStatic flag
  static Future<DailyMenu?> getMenu(
    String location, {
    bool isStatic = false,
    String? date,
  }) async {
    if (isStatic) {
      return getStaticMenu(location);
    } else {
      final dateStr = date ?? DateFormat('yyyy-MM-dd').format(DateTime.now());
      return getMenuData(location, dateStr);
    }
  }
}

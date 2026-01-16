import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class MealInfo {
  final String name;
  final String? startTime;
  final String? endTime;
  final String? originalText;
  final Map<String, List<String>> stations;

  MealInfo({
    required this.name,
    this.startTime,
    this.endTime,
    this.originalText,
    required this.stations,
  });
}

class MenuData {
  final String location;
  final String menuDate;
  final Map<String, Map<String, List<String>>> menuStructure;
  final Map<String, MealInfo> meals;
  final String updatedAt;

  MenuData({
    required this.location,
    required this.menuDate,
    required this.menuStructure,
    required this.meals,
    required this.updatedAt,
  });

  factory MenuData.fromMap(Map<String, dynamic> data) {
    final menuStructure = <String, Map<String, List<String>>>{};
    final meals = <String, MealInfo>{};
    final rawStructure = data['menuStructure'] as Map<String, dynamic>? ?? {};

    debugPrint('MenuData.fromMap - Raw structure keys: ${rawStructure.keys}');

    rawStructure.forEach((mealName, mealData) {
      debugPrint('Processing meal: $mealName');
      if (mealData is Map<String, dynamic>) {
        // Extract meal time information
        final startTime = mealData['startTime'] as String?;
        final endTime = mealData['endTime'] as String?;
        final originalText = mealData['originalText'] as String?;

        debugPrint('  startTime: $startTime, endTime: $endTime, originalText: $originalText');
        debugPrint('  mealData keys: ${mealData.keys}');

        // Extract stations - the structure has a 'stations' key that contains the actual stations
        final stations = <String, List<String>>{};

        if (mealData.containsKey('stations') && mealData['stations'] is Map<String, dynamic>) {
          // New structure: stations are nested under 'stations' key
          final stationsData = mealData['stations'] as Map<String, dynamic>;
          debugPrint('  Found stations key with ${stationsData.keys.length} stations');
          stationsData.forEach((stationName, stationData) {
            if (stationData is List) {
              stations[stationName] = stationData.cast<String>();
              debugPrint('    Station "$stationName": ${stationData.length} items');
            }
          });
        } else {
          // Old structure: stations are direct children (fallback for backward compatibility)
          debugPrint('  Using flat structure (no stations key)');
          mealData.forEach((key, value) {
            if (key != 'startTime' &&
                key != 'endTime' &&
                key != 'originalText') {
              if (value is List) {
                stations[key] = value.cast<String>();
                debugPrint('    Station "$key": ${value.length} items');
              }
            }
          });
        }

        debugPrint('  Total stations parsed: ${stations.length}');

        menuStructure[mealName] = stations;
        meals[mealName] = MealInfo(
          name: mealName,
          startTime: startTime,
          endTime: endTime,
          originalText: originalText ?? mealName,
          stations: stations,
        );
      }
    });

    debugPrint('MenuData.fromMap - Total meals parsed: ${meals.length}');
    return MenuData(
      location: data['location'] ?? '',
      menuDate: data['menuDate'] ?? '',
      menuStructure: menuStructure,
      meals: meals,
      updatedAt: data['updatedAt'] ?? '',
    );
  }
}

class FirebaseMenuService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get menu data directly from Firestore for a specific location and date
  /// Data is stored at: menuData/{location}/dates/{date}
  static Future<MenuData?> getMenuData(String location, String date) async {
    try {
      debugPrint('Fetching menu data for location: $location, date: $date');

      // Get the document directly using the correct path structure
      final docSnapshot = await _firestore
          .collection('menuData')
          .doc(location)
          .collection('dates')
          .doc(date)
          .get();

      if (docSnapshot.exists) {
        final docData = docSnapshot.data();
        if (docData != null) {
          debugPrint('Found menu data at menuData/$location/dates/$date');
          return MenuData.fromMap(docData);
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
  static Future<MenuData?> getTodayMenu(String location) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return getMenuData(location, dateStr);
  }

  /// Get menu data for a specific date
  static Future<MenuData?> getMenuForDate(
      String location, DateTime date) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    return getMenuData(location, dateStr);
  }

  /// Check if menu data exists for a location and date
  static Future<bool> hasMenuData(String location, String date) async {
    try {
      final docSnapshot = await _firestore
          .collection('menuData')
          .doc(location)
          .collection('dates')
          .doc(date)
          .get();

      return docSnapshot.exists;
    } catch (e) {
      debugPrint('Error checking menu data existence: $e');
      return false;
    }
  }
}

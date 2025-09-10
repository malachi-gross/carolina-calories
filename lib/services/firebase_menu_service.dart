import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class MenuData {
  final String location;
  final String menuDate;
  final Map<String, Map<String, List<String>>> menuStructure;
  final String updatedAt;

  MenuData({
    required this.location,
    required this.menuDate,
    required this.menuStructure,
    required this.updatedAt,
  });

  factory MenuData.fromMap(Map<String, dynamic> data) {
    final menuStructure = <String, Map<String, List<String>>>{};
    final rawStructure = data['menuStructure'] as Map<String, dynamic>? ?? {};

    rawStructure.forEach((mealName, mealData) {
      menuStructure[mealName] = <String, List<String>>{};
      if (mealData is Map<String, dynamic>) {
        mealData.forEach((stationName, stationData) {
          if (stationData is List) {
            menuStructure[mealName]![stationName] = stationData.cast<String>();
          }
        });
      }
    });

    return MenuData(
      location: data['location'] ?? '',
      menuDate: data['menuDate'] ?? '',
      menuStructure: menuStructure,
      updatedAt: data['updatedAt'] ?? '',
    );
  }
}

class FirebaseMenuService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get menu data directly from Firestore for a specific location and date
  static Future<MenuData?> getMenuData(String location, String date) async {
    try {
      debugPrint('Fetching menu data for location: $location, date: $date');

      // Try to get the document directly using the expected document ID format
      final docId = '${location}_today_$date';
      debugPrint('Looking for document ID: $docId');

      final docSnapshot =
          await _firestore.collection('menuData').doc(docId).get();

      if (docSnapshot.exists) {
        final docData = docSnapshot.data();
        if (docData != null) {
          debugPrint('Found menu data with document ID: $docId');
          return MenuData.fromMap(docData);
        }
      }

      debugPrint('Direct lookup failed, trying query method');

      // Fallback to querying if direct lookup fails
      final querySnapshot = await _firestore
          .collection('menuData')
          .where('location', isEqualTo: location)
          .where('menuDate', isEqualTo: date)
          .orderBy('updatedAt', descending: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        debugPrint('No menu data found for $location on $date');
        return null;
      }

      final docData = querySnapshot.docs.first.data();
      debugPrint('Found menu data via query: ${docData.keys}');

      return MenuData.fromMap(docData);
    } catch (e) {
      debugPrint('Error fetching menu data: $e');
      return null;
    }
  }

  /// Get menu data for today
  static Future<MenuData?> getTodayMenu(String location) async {
    String now = DateTime.now().toIso8601String();
    return getMenuData(location, now);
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
      // Try direct document lookup first
      final docId = '${location}_today_$date';
      final docSnapshot =
          await _firestore.collection('menuData').doc(docId).get();

      if (docSnapshot.exists) {
        return true;
      }

      // Fallback to query method
      final querySnapshot = await _firestore
          .collection('menuData')
          .where('location', isEqualTo: location)
          .where('menuDate', isEqualTo: date)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error checking menu data existence: $e');
      return false;
    }
  }
}

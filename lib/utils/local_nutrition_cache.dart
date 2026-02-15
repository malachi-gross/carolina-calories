import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalNutritionCache {
  static const String _keyPrefix = 'nutrition_';
  static const String _timestampPrefix = 'nutrition_time_';
  static const int _cacheDurationDays = 30; // Cache for 30 days

  // Get nutrition data from local cache
  static Future<Map<String, String>?> getNutrition(String foodItem) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyPrefix + _normalizeKey(foodItem);
      final timeKey = _timestampPrefix + _normalizeKey(foodItem);
      
      final cachedData = prefs.getString(key);
      final cachedTime = prefs.getInt(timeKey);
      
      if (cachedData != null && cachedTime != null) {
        // Check if cache is still valid (within 30 days)
        final now = DateTime.now().millisecondsSinceEpoch;
        final cacheAge = now - cachedTime;
        final maxAge = Duration(days: _cacheDurationDays).inMilliseconds;
        
        if (cacheAge < maxAge) {
          // Cache is still valid
          final Map<String, dynamic> data = json.decode(cachedData);
          return Map<String, String>.from(data);
        } else {
          // Cache expired, remove it
          await removeNutrition(foodItem);
        }
      }
      
      return null;
    } catch (e) {
      print('Error reading from local nutrition cache: $e');
      return null;
    }
  }
  
  // Store nutrition data in local cache
  static Future<void> setNutrition(String foodItem, Map<String, String> nutritionData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyPrefix + _normalizeKey(foodItem);
      final timeKey = _timestampPrefix + _normalizeKey(foodItem);
      
      final jsonData = json.encode(nutritionData);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      
      await prefs.setString(key, jsonData);
      await prefs.setInt(timeKey, timestamp);
      
      print('Cached nutrition data locally for: $foodItem');
    } catch (e) {
      print('Error storing in local nutrition cache: $e');
    }
  }
  
  // Remove specific nutrition data from cache
  static Future<void> removeNutrition(String foodItem) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _keyPrefix + _normalizeKey(foodItem);
      final timeKey = _timestampPrefix + _normalizeKey(foodItem);
      
      await prefs.remove(key);
      await prefs.remove(timeKey);
    } catch (e) {
      print('Error removing from local nutrition cache: $e');
    }
  }
  
  // Clear all cached nutrition data
  static Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      
      for (String key in keys) {
        if (key.startsWith(_keyPrefix) || key.startsWith(_timestampPrefix)) {
          await prefs.remove(key);
        }
      }
      
      print('Cleared all local nutrition cache');
    } catch (e) {
      print('Error clearing local nutrition cache: $e');
    }
  }
  
  // Get cache statistics
  static Future<Map<String, int>> getCacheStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      
      int nutritionEntries = 0;
      int validEntries = 0;
      int expiredEntries = 0;
      
      final now = DateTime.now().millisecondsSinceEpoch;
      final maxAge = Duration(days: _cacheDurationDays).inMilliseconds;
      
      for (String key in keys) {
        if (key.startsWith(_timestampPrefix)) {
          nutritionEntries++;
          final timestamp = prefs.getInt(key);
          if (timestamp != null) {
            final age = now - timestamp;
            if (age < maxAge) {
              validEntries++;
            } else {
              expiredEntries++;
            }
          }
        }
      }
      
      return {
        'total': nutritionEntries,
        'valid': validEntries,
        'expired': expiredEntries,
      };
    } catch (e) {
      print('Error getting cache stats: $e');
      return {'total': 0, 'valid': 0, 'expired': 0};
    }
  }
  
  // Clean up expired entries
  static Future<int> cleanupExpired() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      
      final now = DateTime.now().millisecondsSinceEpoch;
      final maxAge = Duration(days: _cacheDurationDays).inMilliseconds;
      
      int removedCount = 0;
      
      for (String key in keys) {
        if (key.startsWith(_timestampPrefix)) {
          final timestamp = prefs.getInt(key);
          if (timestamp != null) {
            final age = now - timestamp;
            if (age >= maxAge) {
              // Remove both nutrition data and timestamp
              final foodItemKey = key.replaceFirst(_timestampPrefix, _keyPrefix);
              await prefs.remove(key);
              await prefs.remove(foodItemKey);
              removedCount++;
            }
          }
        }
      }
      
      if (removedCount > 0) {
        print('Cleaned up $removedCount expired nutrition cache entries');
      }
      
      return removedCount;
    } catch (e) {
      print('Error cleaning up expired cache: $e');
      return 0;
    }
  }
  
  // Normalize key to be safe for SharedPreferences
  static String _normalizeKey(String foodItem) {
    // Remove special characters and normalize for consistent caching
    return foodItem
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .replaceAll(RegExp(r'\s+'), '_')
        .substring(0, foodItem.length > 100 ? 100 : foodItem.length);
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class NutritionData {
  final String foodItem;
  final Map<String, String> nutritionFacts;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  NutritionData({
    required this.foodItem,
    required this.nutritionFacts,
    this.createdAt,
    this.updatedAt,
  });

  factory NutritionData.fromMap(String foodItem, Map<String, dynamic> data) {
    final nutritionData = data['nutritionData'] as Map<String, dynamic>? ?? {};
    final nutritionFacts = <String, String>{};
    
    // Convert all nutrition data values to strings
    nutritionData.forEach((key, value) {
      nutritionFacts[key] = value.toString();
    });

    return NutritionData(
      foodItem: foodItem,
      nutritionFacts: nutritionFacts,
      createdAt: data['createdAt'] is Timestamp 
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }
}

class FirebaseNutritionService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Normalize food item name to match the document ID format used in Firebase
  static String normalizeKey(String foodItem) {
    return foodItem
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[/\\[\]#]'), '_') // Replace problematic characters
        .substring(0, foodItem.length > 1500 ? 1500 : foodItem.length); // Firestore doc ID limit
  }
  
  /// Get nutrition data directly from Firestore for a specific food item
  static Future<NutritionData?> getNutritionData(String foodItem) async {
    try {
      debugPrint('Fetching nutrition data for: $foodItem');
      
      final normalizedKey = normalizeKey(foodItem);
      final docSnapshot = await _firestore
          .collection('nutritionCache')
          .doc(normalizedKey)
          .get();
      
      if (!docSnapshot.exists) {
        debugPrint('No nutrition data found for $foodItem');
        return null;
      }
      
      final data = docSnapshot.data();
      if (data == null) {
        debugPrint('Empty nutrition data for $foodItem');
        return null;
      }
      
      // Check if cache entry is still valid (not older than 30 days)
      final createdAt = data['createdAt'] is Timestamp 
          ? (data['createdAt'] as Timestamp).toDate()
          : null;
          
      if (createdAt != null) {
        final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
        if (createdAt.isBefore(thirtyDaysAgo)) {
          debugPrint('Nutrition data for $foodItem is stale, ignoring');
          return null;
        }
      }
      
      debugPrint('Found fresh nutrition data for $foodItem');
      return NutritionData.fromMap(foodItem, data);
    } catch (e) {
      debugPrint('Error fetching nutrition data for $foodItem: $e');
      return null;
    }
  }
  
  /// Get nutrition data for multiple food items
  static Future<Map<String, NutritionData>> getNutritionDataBatch(List<String> foodItems) async {
    final results = <String, NutritionData>{};
    
    // Process items in batches to avoid overwhelming Firestore
    const batchSize = 10;
    for (int i = 0; i < foodItems.length; i += batchSize) {
      final batch = foodItems.skip(i).take(batchSize).toList();
      final batchFutures = batch.map((item) => getNutritionData(item));
      final batchResults = await Future.wait(batchFutures);
      
      for (int j = 0; j < batch.length; j++) {
        final nutritionData = batchResults[j];
        if (nutritionData != null) {
          results[batch[j]] = nutritionData;
        }
      }
      
      // Add small delay between batches to be respectful to Firestore
      if (i + batchSize < foodItems.length) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
    
    return results;
  }
  
  /// Check if nutrition data exists for a food item
  static Future<bool> hasNutritionData(String foodItem) async {
    try {
      final normalizedKey = normalizeKey(foodItem);
      final docSnapshot = await _firestore
          .collection('nutritionCache')
          .doc(normalizedKey)
          .get();
      
      return docSnapshot.exists;
    } catch (e) {
      debugPrint('Error checking nutrition data existence for $foodItem: $e');
      return false;
    }
  }
  
  /// Get all available food items with nutrition data
  static Future<List<String>> getAllCachedFoodItems({int? limit}) async {
    try {
      Query query = _firestore.collection('nutritionCache');
      
      if (limit != null) {
        query = query.limit(limit);
      }
      
      final querySnapshot = await query.get();
      
      return querySnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .where((data) => data['foodItem'] is String)
          .map((data) => data['foodItem'] as String)
          .toList();
    } catch (e) {
      debugPrint('Error getting cached food items: $e');
      return [];
    }
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/food_entry.dart';

/// Service that manages meal planning.
/// Extracts meal plan logic from meal_planner.dart.
class MealPlanService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Weekly plan: date -> mealTime -> entries
  Map<String, Map<String, List<FoodEntry>>> _weeklyPlan = {};

  DateTime _selectedWeekStart = DateTime.now();
  bool _isLoading = false;
  bool _hasPendingLocalChanges = false;

  // Meal configurations for different days
  static const List<String> weekdayMeals = [
    'Breakfast',
    'Lunch',
    'Late Lunch',
    'Dinner',
    'Late Dinner',
    'Late Night'
  ];

  static const List<String> fridayMeals = [
    'Breakfast',
    'Lunch',
    'Late Lunch',
    'Dinner',
  ];

  static const List<String> saturdayMeals = [
    'Continental',
    'Brunch',
    'Late Lunch',
    'Dinner',
  ];

  static const List<String> sundayMeals = [
    'Continental',
    'Brunch',
    'Late Lunch',
    'Dinner',
    'Late Dinner',
    'Late Night'
  ];

  // Getters
  Map<String, Map<String, List<FoodEntry>>> get weeklyPlan => _weeklyPlan;
  DateTime get selectedWeekStart => _selectedWeekStart;
  bool get isLoading => _isLoading;

  String? get currentUserId => _auth.currentUser?.uid;

  /// Get meals list for a specific day
  static List<String> getMealsForDay(DateTime date) {
    final dayOfWeek = date.weekday; // Monday = 1, Sunday = 7
    if (dayOfWeek >= 1 && dayOfWeek <= 4) {
      // Monday-Thursday
      return weekdayMeals;
    } else if (dayOfWeek == 5) {
      // Friday
      return fridayMeals;
    } else if (dayOfWeek == 6) {
      // Saturday
      return saturdayMeals;
    } else {
      // Sunday
      return sundayMeals;
    }
  }

  /// Get week start (Monday) for a given date
  static DateTime getWeekStart(DateTime date) {
    return date.subtract(Duration(days: date.weekday - 1));
  }

  /// Load weekly plan for a specific week
  /// If forceReload is false and the week is already loaded, skip reloading
  Future<void> loadWeeklyPlan(DateTime weekStart, {bool forceReload = false}) async {
    if (_auth.currentUser == null) return;

    final weekStartStr = weekStart.toIso8601String().split('T')[0];
    final currentWeekStr = _selectedWeekStart.toIso8601String().split('T')[0];

    // Skip reload if same week is already loaded (unless forced)
    // Also skip if there are pending local changes to avoid overwriting
    if (!forceReload && weekStartStr == currentWeekStr &&
        (_weeklyPlan.isNotEmpty || _hasPendingLocalChanges)) {
      return;
    }

    // Reset pending changes flag since we're loading fresh data
    _hasPendingLocalChanges = false;

    _isLoading = true;
    _selectedWeekStart = weekStart;
    notifyListeners();

    try {
      final weeklyPlanDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('meal_plans')
          .doc(weekStart.toIso8601String().split('T')[0])
          .get();

      if (weeklyPlanDoc.exists) {
        final data = weeklyPlanDoc.data()!;
        _weeklyPlan = {};

        for (var day in data.keys) {
          _weeklyPlan[day] = {};
          for (var mealTime in (data[day]).keys) {
            _weeklyPlan[day]![mealTime] = (data[day][mealTime] as List)
                .map((item) => FoodEntry.fromJson(item))
                .toList();
          }
        }
      } else {
        _initializeEmptyWeek();
      }
    } catch (e) {
      debugPrint('Error loading weekly plan: $e');
      _initializeEmptyWeek();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Initialize an empty week plan
  void _initializeEmptyWeek() {
    _weeklyPlan = {};
    for (int i = 0; i < 7; i++) {
      final date = _selectedWeekStart.add(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      _weeklyPlan[dateStr] = {};

      final mealsForDay = getMealsForDay(date);
      for (var mealTime in mealsForDay) {
        _weeklyPlan[dateStr]![mealTime] = [];
      }
    }
  }

  /// Save weekly plan to Firestore
  Future<void> saveWeeklyPlan() async {
    if (_auth.currentUser == null) return;

    try {
      final Map<String, dynamic> weekData = {};
      _weeklyPlan.forEach((date, meals) {
        final Map<String, dynamic> dailyMeals = {};

        meals.forEach((mealTime, entries) {
          final List<dynamic> mealEntries =
              entries.map((entry) => entry.toJson()).toList();
          dailyMeals[mealTime] = mealEntries;
        });

        weekData[date] = dailyMeals;
      });

      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('meal_plans')
          .doc(_selectedWeekStart.toIso8601String().split('T')[0])
          .set(weekData, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving weekly plan: $e');
      rethrow;
    }
  }

  /// Add meal to plan - saves directly to correct Firestore document
  Future<void> addMeal(String date, String mealTime, FoodEntry entry) async {
    if (_auth.currentUser == null) return;

    // Parse date and calculate week start
    final dateParts = date.split('-');
    final dateObj = DateTime(
      int.parse(dateParts[0]),
      int.parse(dateParts[1]),
      int.parse(dateParts[2]),
    );
    final weekStart = getWeekStart(dateObj);
    final weekDocId = weekStart.toIso8601String().split('T')[0];

    // Update local state if this is the currently loaded week
    if (_selectedWeekStart.toIso8601String().split('T')[0] == weekDocId) {
      _weeklyPlan.putIfAbsent(date, () => {});
      _weeklyPlan[date]!.putIfAbsent(mealTime, () => []);
      _weeklyPlan[date]![mealTime]!.add(entry);
      _hasPendingLocalChanges = true;
      notifyListeners();
    }

    // Save to Firestore using the correct week document
    try {
      final docRef = _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('meal_plans')
          .doc(weekDocId);

      // Use Firestore's merge with array union to add the entry
      final entryJson = entry.toJson();
      await docRef.set({
        date: {
          mealTime: FieldValue.arrayUnion([entryJson])
        }
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving meal to planner: $e');
      rethrow;
    }
  }

  /// Remove meal from plan (remove one instance)
  Future<void> removeMeal(String date, String mealTime, FoodEntry entry) async {
    final entries = _weeklyPlan[date]?[mealTime];
    if (entries == null) return;

    for (int i = entries.length - 1; i >= 0; i--) {
      if (entries[i].foodItem == entry.foodItem) {
        entries.removeAt(i);
        break;
      }
    }
    notifyListeners();

    await saveWeeklyPlan();
  }

  /// Remove all instances of a meal from plan
  Future<void> removeAllMeals(
      String date, String mealTime, String foodItem) async {
    _weeklyPlan[date]?[mealTime]?.removeWhere((m) => m.foodItem == foodItem);
    notifyListeners();

    await saveWeeklyPlan();
  }

  /// Get count of a specific meal in a mealtime
  int getMealCount(String date, String mealTime, String foodItem) {
    return _weeklyPlan[date]?[mealTime]
            ?.where((m) => m.foodItem == foodItem)
            .length ??
        0;
  }

  /// Calculate daily totals for a date (accounts for multipliers)
  Map<String, double> calculateDailyTotals(String date) {
    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    _weeklyPlan[date]?.forEach((mealTime, meals) {
      for (var meal in meals) {
        totalCalories += meal.calories * meal.multiplier;
        totalProtein += meal.protein * meal.multiplier;
        totalCarbs += meal.carbs * meal.multiplier;
        totalFat += meal.fat * meal.multiplier;
      }
    });

    return {
      'calories': totalCalories,
      'protein': totalProtein,
      'carbs': totalCarbs,
      'fat': totalFat,
    };
  }

  /// Update meal quantity (increase/decrease multiplier by 0.5)
  Future<void> updateMealQuantity(
      String date, String mealTime, FoodEntry meal, bool increase) async {
    final entries = _weeklyPlan[date]?[mealTime];
    if (entries == null) return;

    final index = entries.indexWhere((e) => e.foodItem == meal.foodItem);

    if (index != -1) {
      final existingEntry = entries[index];
      if (increase) {
        entries[index] = existingEntry.copyWith(
          multiplier: existingEntry.multiplier + 0.5,
        );
      } else {
        if (existingEntry.multiplier > 0.5) {
          entries[index] = existingEntry.copyWith(
            multiplier: existingEntry.multiplier - 0.5,
          );
        } else {
          entries.removeAt(index);
        }
      }
      notifyListeners();
      await saveWeeklyPlan();
    }
  }

  /// Get meals for a specific date and mealtime
  List<FoodEntry> getMeals(String date, String mealTime) {
    return _weeklyPlan[date]?[mealTime] ?? [];
  }

  /// Clear all meal plan data
  void clear() {
    _weeklyPlan.clear();
    _selectedWeekStart = DateTime.now();
    _isLoading = false;
    _hasPendingLocalChanges = false;
    notifyListeners();
  }
}

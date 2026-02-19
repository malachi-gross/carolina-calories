import 'package:flutter/material.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import 'package:carolina_calories/services/user_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../config/app_theme.dart';
import '../pages/meal_planner/meal_selector.dart';

class PlannerTab extends StatefulWidget {
  const PlannerTab({super.key});

  @override
  State<PlannerTab> createState() => _PlannerTabState();
}

class _PlannerTabState extends State<PlannerTab> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  DateTime _selectedDate = DateTime.now();
  late DateTime _selectedWeekStart;
  Map<String, Map<String, List<FoodEntry>>> _weeklyPlan = {};
  bool _isLoading = true;
  late PageController _pageController;
  int _currentPageIndex = 0;

  final List<String> _weekdayMeals = [
    'Breakfast',
    'Lunch',
    'Lite Lunch',
    'Dinner',
    'Lite Dinner',
    'Late Night'
  ];

  final List<String> _fridayMeals = [
    'Breakfast',
    'Lunch',
    'Lite Lunch',
    'Dinner',
  ];

  final List<String> _saturdayMeals = [
    'Continental',
    'Brunch',
    'Lite Lunch',
    'Dinner',
  ];

  final List<String> _sundayMeals = [
    'Continental',
    'Brunch',
    'Lite Lunch',
    'Dinner',
    'Lite Dinner',
    'Late Night'
  ];

  List<String> _getMealsForDay(DateTime date) {
    final dayOfWeek = date.weekday; // Monday = 1, Sunday = 7
    if (dayOfWeek >= 1 && dayOfWeek <= 4) {
      // Monday-Thursday
      return _weekdayMeals;
    } else if (dayOfWeek == 5) {
      // Friday
      return _fridayMeals;
    } else if (dayOfWeek == 6) {
      // Saturday
      return _saturdayMeals;
    } else {
      // Sunday
      return _sundayMeals;
    }
  }

  // Maps location display name to DailyMenu from Firebase
  final Map<String, DailyMenu?> _diningHallMenus = {
    'Chase': null,
    'Top of Lenoir': null,
  };

  @override
  void initState() {
    super.initState();
    _selectedWeekStart = _getWeekStart(DateTime.now());
    _currentPageIndex = DateTime.now().difference(_selectedWeekStart).inDays;
    _pageController = PageController(initialPage: _currentPageIndex);
    _loadWeeklyPlan();
    _loadAllDiningHallMenus();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadAllDiningHallMenus() async {
    await Future.wait([
      _loadDiningHallMenu('chase'),
      _loadDiningHallMenu('top-of-lenoir'),
    ]);
  }

  Future<void> _loadDiningHallMenu(String locationId) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final displayName = locationId == 'chase' ? 'Chase' : 'Top of Lenoir';

    try {
      final dailyMenu =
          await FirebaseMenuService.getMenuData(locationId, dateStr);
      if (dailyMenu != null && mounted) {
        setState(() {
          _diningHallMenus[displayName] = dailyMenu;
        });
      } else if (mounted) {
        // No menu data available for this date
        setState(() {
          _diningHallMenus[displayName] = null;
        });
        debugPrint('No menu data found for $displayName on $dateStr');
      }
    } catch (e) {
      debugPrint('Error loading $displayName menu: $e');
    }
  }

  DateTime _getWeekStart(DateTime date) {
    return date.subtract(Duration(days: date.weekday - 1));
  }

  Future<void> _loadWeeklyPlan() async {
    setState(() => _isLoading = true);
    try {
      final weeklyPlanDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('meal_plans')
          .doc(_selectedWeekStart.toIso8601String().split('T')[0])
          .get();

      if (weeklyPlanDoc.exists) {
        final data = weeklyPlanDoc.data();
        _weeklyPlan = {};

        for (var day in data!.keys) {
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
    setState(() => _isLoading = false);
  }

  void _initializeEmptyWeek() {
    _weeklyPlan = {};
    for (int i = 0; i < 7; i++) {
      final date = _selectedWeekStart.add(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      _weeklyPlan[dateStr] = {};

      final mealsForDay = _getMealsForDay(date);
      for (var mealTime in mealsForDay) {
        _weeklyPlan[dateStr]![mealTime] = [];
      }
    }
  }

  Future<void> _saveWeeklyPlan() async {
    try {
      final Map<String, dynamic> weekData = {};
      _weeklyPlan.forEach((date, meals) {
        // Create a new Map<String, dynamic> for each date
        final Map<String, dynamic> dailyMeals = {};

        meals.forEach((mealTime, entries) {
          // Convert the food entries to a List<dynamic>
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
          .set(weekData);
    } catch (e) {
      debugPrint('Error saving weekly plan: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userService = context.watch<UserService>();
    final nutritionTargets = userService.nutritionTargets;

    return Theme(
      data: Theme.of(context).copyWith(
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: Colors.grey.shade200,
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Meal Planner',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.navyBlue,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.calendar_month_outlined),
                          onPressed: () => _selectWeek(context),
                          color: AppTheme.navyBlue,
                        ),
                      ],
                    ),
                  ),
                  _buildWeekNavigator(),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) {
                        if (mounted) {
                          setState(() {
                            _currentPageIndex = index;
                            _selectedDate =
                                _selectedWeekStart.add(Duration(days: index));
                          });
                          _loadAllDiningHallMenus();
                        }
                      },
                      itemCount: 7,
                      itemBuilder: (context, index) {
                        final date =
                            _selectedWeekStart.add(Duration(days: index));
                        final dateStr = DateFormat('yyyy-MM-dd').format(date);
                        final mealsForDay = _getMealsForDay(date);

                        final totals =
                            _calculateDailyTotals(dateStr, _weeklyPlan);
                        final targets = nutritionTargets;

                        return ListView(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                          children: [
                            Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          "Daily Summary",
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          "${totals['calories']?.round()} / ${targets!['calories']} kcal",
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color:
                                                Theme.of(context).primaryColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    _buildNutrientProgressBar(
                                      "Protein",
                                      totals['protein']!.toDouble(),
                                      targets['protein']!.toDouble(),
                                      AppTheme.protein,
                                      "g",
                                    ),
                                    const SizedBox(height: 12),
                                    _buildNutrientProgressBar(
                                      "Carbs",
                                      totals['carbs']!.toDouble(),
                                      targets['carbs']!.toDouble(),
                                      AppTheme.carbs,
                                      "g",
                                    ),
                                    const SizedBox(height: 12),
                                    _buildNutrientProgressBar(
                                      "Fat",
                                      totals['fat']!.toDouble(),
                                      targets['fat']!.toDouble(),
                                      AppTheme.fats,
                                      "g",
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            ...mealsForDay.map((mealTime) {
                              final meals =
                                  _weeklyPlan[dateStr]?[mealTime] ?? [];
                              return _buildMealTimeCard(
                                  dateStr, mealTime, meals);
                            }),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildNutrientProgressBar(
    String label,
    double current,
    double target,
    Color color,
    String unit,
  ) {
    final percentage = (current / target).clamp(0.0, 1.0);
    final remaining = (target - current).round();
    final percentageText = (percentage * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              "${current.round()}/$target$unit",
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Stack(
          children: [
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            FractionallySizedBox(
              widthFactor: percentage,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (remaining > 0)
                Text(
                  "$remaining$unit remaining",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              if (remaining <= 0) const Spacer(),
              Text(
                "$percentageText%",
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Map<String, double> _calculateDailyTotals(
      String dateStr, Map<String, Map<String, List<FoodEntry>>> weeklyPlan) {
    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    weeklyPlan[dateStr]?.forEach((mealTime, meals) {
      for (var meal in meals) {
        totalCalories += meal.calories;
        totalProtein += meal.protein;
        totalCarbs += meal.carbs;
        totalFat += meal.fat;
      }
    });

    return {
      'calories': totalCalories,
      'protein': totalProtein,
      'carbs': totalCarbs,
      'fat': totalFat,
    };
  }

  Future<void> _selectWeek(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedWeekStart = _getWeekStart(picked);
        _currentPageIndex = picked.difference(_selectedWeekStart).inDays;
        _loadAllDiningHallMenus();
      });
      _loadWeeklyPlan();
    }
  }

  Widget _buildWeekNavigator() {
    return Container(
      height: 80,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 7,
        itemBuilder: (context, index) {
          final date = _selectedWeekStart.add(Duration(days: index));
          final isSelected = index == _currentPageIndex;
          final isToday = DateFormat('yyyy-MM-dd').format(DateTime.now()) ==
              DateFormat('yyyy-MM-dd').format(date);

          return GestureDetector(
            onTap: () {
              _pageController.jumpToPage(index);
            },
            child: Container(
              width: 50,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Theme.of(context).primaryColor
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isToday
                      ? Theme.of(context).primaryColor
                      : Colors.transparent,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('E').format(date).substring(0, 3),
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey.shade600,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    date.day.toString(),
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey.shade800,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMealTimeCard(String date, String meal, List<FoodEntry> meals) {
    // Get unique meals by foodItem
    final uniqueMeals = meals
        .fold<Map<String, FoodEntry>>({}, (map, meal) {
          if (!map.containsKey(meal.foodItem)) {
            map[meal.foodItem] = meal;
          }
          return map;
        })
        .values
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Text(
                  meal,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade800,
                  ),
                ),
                IconButton(
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: Colors.grey,
                    ),
                    onPressed: () {
                      _showAddMealDialog(date, meal);
                    }),
                const Spacer(),
                // Only show "Add All" button for today's date
                if (meals.isNotEmpty &&
                    DateFormat('yyyy-MM-dd').format(DateTime.now()) == date)
                  TextButton.icon(
                    onPressed: () => _addAllToFoodLog(date, meal, meals),
                    icon: const Icon(Icons.playlist_add_check, size: 18),
                    label: const Text('Add All', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                if (meals.isNotEmpty) _buildNutritionSummary(meals),
              ],
            ),
          ),
          if (meals.isEmpty)
            GestureDetector(
              onTap: () {
                _showAddMealDialog(date, meal);
              },
              child: Card(
                child: Container(
                  height: 100,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.restaurant,
                        size: 32,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No meals planned',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: uniqueMeals.length,
              itemBuilder: (context, index) =>
                  _buildMealItem(date, meal, uniqueMeals[index]),
            ),
        ],
      ),
    );
  }

  void _updateMealQuantity(
      String date, String mealTime, FoodEntry meal, bool increase) {
    setState(() {
      if (increase) {
        // Add a new instance of the meal
        _weeklyPlan[date]![mealTime]!.add(FoodEntry(
          foodItem: meal.foodItem,
          calories: meal.calories,
          protein: meal.protein,
          carbs: meal.carbs,
          fat: meal.fat,
        ));
      } else {
        // Remove the last instance of this meal
        final entries = _weeklyPlan[date]![mealTime]!;
        for (int i = entries.length - 1; i >= 0; i--) {
          if (entries[i].foodItem == meal.foodItem) {
            entries.removeAt(i);
            break;
          }
        }
      }
    });
    _saveWeeklyPlan();
  }

  Widget _buildMealItem(String date, String mealTime, FoodEntry meal) {
    // Count all instances of this meal
    final duplicateCount = _weeklyPlan[date]![mealTime]!
        .where((m) => m.foodItem == meal.foodItem)
        .length;

    // Only show this item if it's the first occurrence
    if (_weeklyPlan[date]![mealTime]!.indexOf(meal) !=
        _weeklyPlan[date]![mealTime]!
            .indexWhere((m) => m.foodItem == meal.foodItem)) {
      return const SizedBox.shrink();
    }

    return Dismissible(
      key: Key('${date}_${mealTime}_${meal.foodItem}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.red.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20.0),
        child: Icon(
          Icons.delete_outline,
          color: Colors.red.shade700,
        ),
      ),
      onDismissed: (direction) {
        setState(() {
          // Remove all instances of this meal
          _weeklyPlan[date]![mealTime]!
              .removeWhere((m) => m.foodItem == meal.foodItem);
        });
        _saveWeeklyPlan();
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ExpansionTile(
          shape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: const EdgeInsets.all(16),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.restaurant_menu,
              color: Theme.of(context).primaryColor,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  meal.foodItem,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.remove_circle_outline,
                      color: duplicateCount > 1
                          ? Theme.of(context).primaryColor
                          : Colors.grey.shade400,
                      size: 20,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: duplicateCount > 1
                        ? () => _updateMealQuantity(date, mealTime, meal, false)
                        : null,
                  ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    alignment: Alignment.center,
                    child: Text(
                      '$duplicateCount',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.add_circle_outline,
                      color: Theme.of(context).primaryColor,
                      size: 20,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () =>
                        _updateMealQuantity(date, mealTime, meal, true),
                  ),
                ],
              )
            ],
          ),
          subtitle: Text(
            '${(meal.calories * duplicateCount).round()} calories',
            style: TextStyle(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          children: [
            const Divider(),
            Column(
              children: [
                _buildNutrientRow(
                  'Protein',
                  meal.protein * duplicateCount,
                  'g',
                  AppTheme.protein,
                ),
                const SizedBox(height: 12),
                _buildNutrientRow(
                  'Carbs',
                  meal.carbs * duplicateCount,
                  'g',
                  AppTheme.carbs,
                ),
                const SizedBox(height: 12),
                _buildNutrientRow(
                  'Fat',
                  meal.fat * duplicateCount,
                  'g',
                  AppTheme.fats,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutrientRow(
    String label,
    double value,
    String unit,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            height: 6,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(3),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value / 100,
              child: Container(
                decoration: BoxDecoration(
                  color: color.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 45,
          child: Text(
            '${value.round()}$unit',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNutritionSummary(List<FoodEntry> meals) {
    final totalCalories =
        meals.fold(0.0, (total, meal) => total + meal.calories).round();
    final totalProtein =
        meals.fold(0.0, (total, meal) => total + meal.protein).round();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$totalCalories kcal',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: Theme.of(context).primaryColor,
              ),
            ),
            Text(
              '$totalProtein g protein',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _addAllToFoodLog(
      String date, String mealTime, List<FoodEntry> meals) async {
    final isToday = DateFormat('yyyy-MM-dd').format(DateTime.now()) == date;

    // If not today, show confirmation dialog
    if (!isToday) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Add to Food Log?'),
          content: Text(
            'This will add ${meals.length} item${meals.length > 1 ? 's' : ''} from $mealTime to your food log for today.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Add'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    if (!mounted) return;

    // Add all meals to food log
    final foodLogService = context.read<FoodLogService>();
    for (final meal in meals) {
      await foodLogService.addEntry(meal);
    }

    // Show success snackbar
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Added ${meals.length} item${meals.length > 1 ? 's' : ''} to your food log',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          backgroundColor: AppTheme.navyBlue,
          duration: const Duration(seconds: 2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  void _showAddMealDialog(String date, String mealTime) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: DraggableScrollableSheet(
            initialChildSize: 0.7,
            maxChildSize: 0.9,
            minChildSize: 0.5,
            expand: false,
            builder: (context, scrollController) => Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Add $mealTime Item',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: MealSelector(
                    mealTime: mealTime,
                    dateStr: DateFormat('yyyy-MM-dd').format(_selectedDate),
                    diningHallMenus: _diningHallMenus,
                    onMealSelected: (meal) {
                      setState(() {
                        _weeklyPlan.putIfAbsent(date, () => {});
                        _weeklyPlan[date]!.putIfAbsent(mealTime, () => []);
                        _weeklyPlan[date]![mealTime]!.add(meal);
                      });
                      _saveWeeklyPlan();
                      Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

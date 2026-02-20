import 'package:flutter/material.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import 'package:carolina_calories/services/user_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../config/app_theme.dart';
import 'widgets/meal_selector.dart';
import 'widgets/week_navigator.dart';
import 'widgets/meal_time_card.dart';
import 'widgets/daily_summary_card.dart';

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
    final dayOfWeek = date.weekday;
    if (dayOfWeek >= 1 && dayOfWeek <= 4) {
      return _weekdayMeals;
    } else if (dayOfWeek == 5) {
      return _fridayMeals;
    } else if (dayOfWeek == 6) {
      return _saturdayMeals;
    } else {
      return _sundayMeals;
    }
  }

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
          .set(weekData);
    } catch (e) {
      debugPrint('Error saving weekly plan: $e');
    }
  }

  Map<String, double> _calculateDailyTotals(String dateStr) {
    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    _weeklyPlan[dateStr]?.forEach((mealTime, meals) {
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

  void _updateMealQuantity(
      String date, String mealTime, FoodEntry meal, bool increase) {
    setState(() {
      final entries = _weeklyPlan[date]![mealTime]!;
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
      }
    });
    _saveWeeklyPlan();
  }

  void _removeMeal(String date, String mealTime, FoodEntry meal) {
    setState(() {
      _weeklyPlan[date]![mealTime]!
          .removeWhere((m) => m.foodItem == meal.foodItem);
    });
    _saveWeeklyPlan();
  }

  Future<void> _addAllToFoodLog(
      String date, String mealTime, List<FoodEntry> meals) async {
    final isToday = DateFormat('yyyy-MM-dd').format(DateTime.now()) == date;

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

    final foodLogService = context.read<FoodLogService>();
    for (final meal in meals) {
      await foodLogService.addEntry(meal);
    }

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
                  WeekNavigator(
                    weekStart: _selectedWeekStart,
                    currentDayIndex: _currentPageIndex,
                    onDaySelected: (index) {
                      _pageController.jumpToPage(index);
                    },
                  ),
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
                        final totals = _calculateDailyTotals(dateStr);

                        return ListView(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                          children: [
                            DailySummaryCard(
                              totals: totals,
                              targets: nutritionTargets!,
                            ),
                            ...mealsForDay.map((mealTime) {
                              final meals =
                                  _weeklyPlan[dateStr]?[mealTime] ?? [];
                              return MealTimeCard(
                                date: dateStr,
                                mealTime: mealTime,
                                meals: meals,
                                onAddMeal: () =>
                                    _showAddMealDialog(dateStr, mealTime),
                                onAddAllToLog: meals.isNotEmpty
                                    ? () => _addAllToFoodLog(
                                        dateStr, mealTime, meals)
                                    : null,
                                onMealQuantityChanged: (meal, increase) =>
                                    _updateMealQuantity(
                                        dateStr, mealTime, meal, increase),
                                onMealRemoved: (meal) =>
                                    _removeMeal(dateStr, mealTime, meal),
                              );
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
}

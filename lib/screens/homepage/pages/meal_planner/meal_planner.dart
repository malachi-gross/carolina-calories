import 'package:flutter/material.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html;

import '../../../../config/app_theme.dart';
import 'meal_selector.dart';

class MealPlanner extends StatefulWidget {
  final Map<String, dynamic>? nutritionTargets;

  const MealPlanner({
    super.key,
    this.nutritionTargets,
  });

  @override
  State<MealPlanner> createState() => _MealPlannerState();
}

class _MealPlannerState extends State<MealPlanner> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  DateTime _selectedDate = DateTime.now();
  late DateTime _selectedWeekStart;
  Map<String, Map<String, List<FoodEntry>>> _weeklyPlan = {};
  bool _isLoading = true;
  final PageController _pageController = PageController();
  int _currentPageIndex = 0;

  final List<String> _meals = [
    'Breakfast',
    'Lunch',
    'Lite Lunch',
    'Dinner',
    'Lite Dinner',
    'Late Night'
  ];

  final Map<String, Map<String, Map<String, List<String>>>> _diningHallMenus = {
    'Chase': {},
    'Top of Lenoir': {},
  };

  @override
  void initState() {
    super.initState();
    _selectedWeekStart = _getWeekStart(DateTime.now());
    _currentPageIndex = DateTime.now().difference(_selectedWeekStart).inDays;
    _loadWeeklyPlan();
    _loadAllDiningHallMenus();
  }

  Future<void> _loadAllDiningHallMenus() async {
    await Future.wait([
      _loadDiningHallMenu('chase'),
      _loadDiningHallMenu('top-of-lenoir'),
    ]);
  }

  Future<void> _loadDiningHallMenu(String diningHall) async {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final menuUrl =
        'https://dining.unc.edu/locations/$diningHall/?date=$dateStr';
    final displayName = diningHall == 'chase' ? 'Chase' : 'Top of Lenoir';

    try {
      final response = await http.get(Uri.parse(menuUrl));
      if (response.statusCode == 200) {
        var document = html.parse(response.body);
        var mealSections = document.querySelectorAll('div.c-tab');

        setState(() {
          _diningHallMenus[displayName] = {};
          for (var mealTime in _meals) {
            _diningHallMenus[displayName]![mealTime] = {};
          }

          for (var i = 0; i < mealSections.length; i++) {
            var mealSection = mealSections[i];
            var stations = mealSection.querySelectorAll('div.menu-station');

            for (var station in stations) {
              var stationName = station
                      .querySelector('button.toggle-menu-station-data')
                      ?.text
                      .trim() ??
                  '';
              var mealItemsList = station.querySelectorAll('li.menu-item-li a');
              List<String> items =
                  mealItemsList.map((item) => item.text.trim()).toList();

              if (items.isNotEmpty && i < _meals.length) {
                _diningHallMenus[displayName]![_meals[i]]![stationName] = items;
              }
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading $displayName menu: $e');
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      _weeklyPlan[dateStr] = {};
      for (var mealTime in _meals) {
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
    return Theme(
      data: Theme.of(context).copyWith(
        cardTheme: CardTheme(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: Colors.grey.shade200,
            ),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            _buildSliverAppBar(innerBoxIsScrolled),
          ],
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    _buildWeekNavigator(),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        onPageChanged: (index) {
                          setState(() {
                            _currentPageIndex = index;
                            Future.delayed(const Duration(milliseconds: 500),
                                () {
                              _selectedDate =
                                  _selectedWeekStart.add(Duration(days: index));
                              _loadAllDiningHallMenus();
                            });
                          });
                        },
                        itemCount: 7,
                        itemBuilder: (context, index) {
                          final date =
                              _selectedWeekStart.add(Duration(days: index));
                          final dateStr = DateFormat('yyyy-MM-dd').format(date);
                          return _buildDayView(date, dateStr);
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(bool innerBoxIsScrolled) {
    return SliverAppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios),
        onPressed: () => Navigator.pop(context),
        color: AppTheme.carolinaBlue,
      ),
      foregroundColor: AppTheme.carolinaBlue,
      pinned: true,
      forceElevated: innerBoxIsScrolled,
      backgroundColor: Colors.white,
      expandedHeight: 100,
      collapsedHeight: 60,
      flexibleSpace: const FlexibleSpaceBar(
        expandedTitleScale: 1.3,
        titlePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        title: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Meal Planner',
              style: TextStyle(
                color: AppTheme.carolinaBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.calendar_month_outlined),
          onPressed: () => _selectWeek(context),
          color: AppTheme.carolinaBlue,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Future<void> _selectWeek(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedWeekStart,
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
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: 7,
        itemBuilder: (context, index) {
          final date = _selectedWeekStart.add(Duration(days: index));
          final isSelected = index == _currentPageIndex;
          final isToday = DateFormat('yyyy-MM-dd').format(DateTime.now()) ==
              DateFormat('yyyy-MM-dd').format(date);

          return GestureDetector(
            onTap: () {
              _pageController.animateToPage(
                index,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
              );
            },
            child: Container(
              width: 50,
              margin: const EdgeInsets.symmetric(horizontal: 4),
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

  Map<String, double> _calculateDailyTotals(String dateStr) {
    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    _weeklyPlan[dateStr]?.forEach((mealTime, meals) {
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

  Widget _buildDailyNutritionSummary(String dateStr) {
    final totals = _calculateDailyTotals(dateStr);
    final targets = widget.nutritionTargets ??
        {
          'calories': 2000,
          'protein': 50,
          'carbs': 275,
          'fat': 78,
        };

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Daily Summary",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  "${totals['calories']?.round()} / ${targets['calories']} kcal",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).primaryColor,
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
        if (remaining > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              "$remaining$unit remaining",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDayView(DateTime date, String dateStr) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      children: [
        _buildDailyNutritionSummary(dateStr),
        ...List.generate(_meals.length, (index) {
          final mealTime = _meals[index];
          final meals = _weeklyPlan[dateStr]?[mealTime] ?? [];
          return _buildMealTimeCard(dateStr, mealTime, meals);
        }),
      ],
    );
  }

  Widget _buildMealTimeCard(String date, String meal, List<FoodEntry> meals) {
    final isCurrentMeal = _parseMealTimeHour(DateTime.now().hour) == meal;
    final isToday = _selectedDate.day == DateTime.now().day;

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
                    color: isCurrentMeal && isToday
                        ? Theme.of(context).primaryColor
                        : Colors.grey.shade800,
                  ),
                ),
                if (isCurrentMeal && isToday) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Current',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                IconButton(
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: Colors.grey,
                    ),
                    onPressed: () {
                      _showAddMealDialog(date, meal);
                    }),
                const Spacer(),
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
              itemCount: meals.length,
              itemBuilder: (context, index) =>
                  _buildEnhancedMealItem(date, meal, meals[index]),
            ),
        ],
      ),
    );
  }

  Widget _buildEnhancedMealItem(String date, String mealTime, FoodEntry meal) {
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
          _weeklyPlan[date]![mealTime]!.remove(meal);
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
          title: Text(
            meal.foodItem,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 16,
            ),
          ),
          subtitle: Text(
            '${meal.calories.round()} calories',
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
                  meal.protein,
                  'g',
                  AppTheme.protein,
                ),
                const SizedBox(height: 12),
                _buildNutrientRow(
                  'Carbs',
                  meal.carbs,
                  'g',
                  AppTheme.carbs,
                ),
                const SizedBox(height: 12),
                _buildNutrientRow(
                  'Fat',
                  meal.fat,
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
        meals.fold(0.0, (sum, meal) => sum + meal.calories).round();
    final totalProtein =
        meals.fold(0.0, (sum, meal) => sum + meal.protein).round();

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

  void _showAddMealDialog(String date, String mealTime) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
                  diningHallMenus: _diningHallMenus,
                  onMealSelected: (meal) {
                    setState(() {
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
    );
  }
}

String _parseMealTimeHour(int hour) {
  if (7 <= hour && hour < 11) {
    return 'Breakfast';
  } else if (11 <= hour && hour < 15) {
    return 'Lunch';
  } else if (15 <= hour && hour < 17) {
    return 'Lite Lunch';
  } else if (17 <= hour && hour < 20) {
    return 'Dinner';
  } else if (20 <= hour && hour < 21) {
    return 'Lite Dinner';
  } else if (21 <= hour && hour < 24) {
    return 'Late Night';
  } else {
    return '';
  }
}

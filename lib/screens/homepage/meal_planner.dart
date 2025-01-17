import 'dart:convert';
import 'package:carolina_calories/models/menu_models/bojangles_model.dart';
import 'package:flutter/material.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html;
import 'package:webview_flutter/webview_flutter.dart';

import '../../config/app_theme.dart';
import '../../models/menu_models/chick_fil_a_model.dart';
import '../../models/menu_models/subway_model.dart';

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
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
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
        final data = weeklyPlanDoc.data() as Map<String, dynamic>;
        _weeklyPlan = {};

        for (var day in data.keys) {
          _weeklyPlan[day] = {};
          for (var mealTime in (data[day] as Map<String, dynamic>).keys) {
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
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      _weeklyPlan[dateStr] = {};
      for (var mealTime in _meals) {
        _weeklyPlan[dateStr]![mealTime] = [];
      }
    }
  }

  Future<void> _saveWeeklyPlan() async {
    try {
      final weekData = {};
      _weeklyPlan.forEach((date, meals) {
        weekData[date] = {};
        meals.forEach((mealTime, entries) {
          weekData[date][mealTime] =
              entries.map((entry) => entry.toJson()).toList();
        });
      });

      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('meal_plans')
          .doc(_selectedWeekStart.toIso8601String().split('T')[0])
          .set(weekData as Map<String, dynamic>);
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
        backgroundColor: Colors.grey.shade50,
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
                          setState(() => _currentPageIndex = index);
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
      foregroundColor: AppTheme.carolinaBlue,
      pinned: true,
      //elevation: innerBoxIsScrolled ? 2 : 0,
      forceElevated: innerBoxIsScrolled,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      expandedHeight: 120,
      collapsedHeight: 65,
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
        _selectedWeekStart = _getWeekStart(picked);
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
    final isCurrentMeal = _getMealTimeBasedOnHour(DateTime.now().hour) == meal;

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
                    color: isCurrentMeal
                        ? Theme.of(context).primaryColor
                        : Colors.grey.shade800,
                  ),
                ),
                if (isCurrentMeal) ...[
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
                child: CarolinaMealSelector(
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

String _getMealTimeBasedOnHour(int hour) {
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

class CarolinaMealSelector extends StatefulWidget {
  final String mealTime;
  final Map<String, Map<String, Map<String, List<String>>>> diningHallMenus;
  final Function(FoodEntry) onMealSelected;

  const CarolinaMealSelector({
    super.key,
    required this.mealTime,
    required this.diningHallMenus,
    required this.onMealSelected,
  });

  @override
  State<CarolinaMealSelector> createState() => _CarolinaMealSelectorState();
}

class _CarolinaMealSelectorState extends State<CarolinaMealSelector> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isLoadingNutrition = false;
  late WebViewController _webViewController;
  String _selectedVenue = 'Chase';

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            // Venue Selector
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ..._buildDiningHallButtons(),
                    ..._buildExternalVenueButtons(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Search Bar
            _buildSearchBar(),
            const SizedBox(height: 16),
            // Menu Items List
            Expanded(
              child:
                  _selectedVenue == 'Chase' || _selectedVenue == 'Top of Lenoir'
                      ? _buildDiningHallMenu()
                      : _buildExternalMenu(),
            ),
          ],
        ),
        if (_isLoadingNutrition) _buildLoadingOverlay(),
        if (_selectedVenue == 'Chase' || _selectedVenue == 'Top of Lenoir')
          _buildHiddenWebView(),
      ],
    );
  }

  List<Widget> _buildDiningHallButtons() {
    return widget.diningHallMenus.keys.map((venue) {
      final isSelected = _selectedVenue == venue;
      return _buildVenueButton(venue, isSelected);
    }).toList();
  }

  List<Widget> _buildExternalVenueButtons() {
    return ['Chick-fil-A', 'Subway', 'Bojangles'].map((venue) {
      final isSelected = _selectedVenue == venue;
      return _buildVenueButton(venue, isSelected);
    }).toList();
  }

  Widget _buildVenueButton(String venue, bool isSelected) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: ElevatedButton(
        onPressed: () => setState(() => _selectedVenue = venue),
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected
              ? Theme.of(context).primaryColor
              : Colors.grey.shade100,
          foregroundColor: isSelected ? Colors.white : Colors.grey.shade800,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        child: Text(
          venue,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search menu items...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _searchQuery = '';
                    });
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value.toLowerCase();
          });
        },
      ),
    );
  }

  Widget _buildExternalMenu() {
    Map<String, Map<String, List<FoodEntry>>> currentMenu;
    switch (_selectedVenue) {
      case 'Chick-fil-A':
        currentMenu = chickFilAMenu;
        break;
      case 'Subway':
        currentMenu = subwayMenu;
        break;
      case 'Bojangles':
        currentMenu = bojanglesMenu;
        break;
      default:
        return const Center(child: Text('Menu not available'));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: currentMenu.length,
      itemBuilder: (context, index) {
        final category = currentMenu.keys.elementAt(index);
        final subcategories = currentMenu[category] ?? {};

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ExpansionTile(
            shape: const Border(),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.restaurant,
                    size: 20,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  category,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            children: subcategories.entries.map((subcategory) {
              final items = subcategory.value;
              final filteredItems = items
                  .where((item) =>
                      item.foodItem.toLowerCase().contains(_searchQuery))
                  .toList();

              if (filteredItems.isEmpty) return const SizedBox.shrink();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: filteredItems
                    .map((item) => ListTile(
                          title: Text(item.foodItem),
                          subtitle: Text(
                            '${item.calories.round()} kcal • ${item.protein.round()}g protein',
                            style: const TextStyle(
                              color: AppTheme.carolinaBlue,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.add_circle_outline,
                            color: Colors.grey,
                          ),
                          onTap: () => widget.onMealSelected(item),
                        ))
                    .toList(),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  // Existing methods remain the same
  Widget _buildDiningHallMenu() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount:
          (widget.diningHallMenus[_selectedVenue]?[widget.mealTime]?.length ??
              0),
      itemBuilder: (context, index) {
        final stations =
            widget.diningHallMenus[_selectedVenue]?[widget.mealTime] ?? {};
        final station = stations.keys.elementAt(index);
        final items = stations[station] ?? [];
        final filteredItems = items
            .where((item) => item.toLowerCase().contains(_searchQuery))
            .toList();

        if (filteredItems.isEmpty) return const SizedBox.shrink();

        return _buildStationCard(station, filteredItems);
      },
    );
  }

  Widget _buildStationCard(String station, List<String> items) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.restaurant,
                size: 20,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                station,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        children: items
            .map((item) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  title: Text(
                    item,
                    style: const TextStyle(
                      fontSize: 15,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.add_circle_outline,
                    color: Colors.grey,
                  ),
                  onTap: () => _fetchNutritionInfo(
                    item,
                    _selectedVenue.toLowerCase().replaceAll(' ', '-'),
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black45,
      child: Center(
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  'Loading nutrition information...',
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHiddenWebView() {
    return Opacity(
      opacity: 0,
      child: SizedBox(
        height: 1,
        width: 1,
        child: WebView(
          initialUrl: 'https://dining.unc.edu/locations/chase/?date=today',
          javascriptMode: JavascriptMode.unrestricted,
          onWebViewCreated: (controller) {
            _webViewController = controller;
          },
          javascriptChannels: {
            _createJavaScriptChannel(context),
          },
        ),
      ),
    );
  }

  Future<void> _fetchNutritionInfo(
      String selectedItem, String diningHall) async {
    setState(() {
      _isLoadingNutrition = true;
      _searchQuery = selectedItem;
    });

    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await _webViewController.loadUrl(
      'https://dining.unc.edu/locations/$diningHall/?date=$dateStr',
    );

    // Wait for page to load before executing JavaScript
    await Future.delayed(const Duration(seconds: 1));

    await _webViewController.runJavascript('''
      const menuItems = document.querySelectorAll("li.menu-item-li a");
      let foundItem = null;

      for (let item of menuItems) {
        if (item.textContent.trim().includes("$selectedItem")) {
          foundItem = item;
          break;
        }
      }

      if (foundItem) {
        foundItem.click();
        
        setTimeout(() => {
          const nutritionSlider = document.querySelector("#nutrition-slider");
          if (nutritionSlider) {
            const nutritionFacts = [];
            const nutritionRows = nutritionSlider.querySelectorAll(".nutrition-facts-table tr");
            
            nutritionRows.forEach(row => {
              const label = row.querySelector("th")?.textContent.trim();
              
              if (label != null) {
                  nutritionFacts.push(label);
              }
            });

            if (Object.keys(nutritionFacts).length === 0) {
              NutritionInfoChannel.postMessage(JSON.stringify({error: "No nutrition info found."}));
            } else {
              NutritionInfoChannel.postMessage(JSON.stringify(nutritionFacts));
            }
          } else {
            NutritionInfoChannel.postMessage(JSON.stringify({error: "Nutrition info not found."}));
          }
        }, 1000);
      } else {
        NutritionInfoChannel.postMessage(JSON.stringify({error: "Menu item not found."}));
      }
    ''');
  }

  JavascriptChannel _createJavaScriptChannel(BuildContext context) {
    return JavascriptChannel(
      name: 'NutritionInfoChannel',
      onMessageReceived: (JavascriptMessage message) {
        print('Received message: ${message.message}');
        var data = json.decode(message.message);

        if (data is List) {
          Map<String, String> nutritionInfo = {};
          String dataString = data.join(', ');
          List<String> entries = dataString.split(', ');

          for (var entry in entries) {
            final match = RegExp(r'(.+?)\s+(\d+.*)').firstMatch(entry);
            if (match != null) {
              String nutrient = match.group(1)!.trim();
              String value = match.group(2)!.trim();
              nutritionInfo[nutrient] = value;
            }
          }

          print(nutritionInfo);

          _createFoodEntryFromNutrition(nutritionInfo);
        }
        setState(() {
          _isLoadingNutrition = false;
        });
      },
    );
  }

  void _createFoodEntryFromNutrition(Map<String, String> nutritionInfo) {
    String findValue(String nutrient) {
      final value = nutritionInfo[nutrient] ?? '0';
      return value;
    }

    double parseNutrientValue(String nutrient) {
      final value = findValue(nutrient).split(' ').first;
      final parsed = double.tryParse(value) ?? 0;
      return parsed;
    }

    final foodEntry = FoodEntry(
      foodItem: _searchQuery,
      calories: parseNutrientValue('Calories'),
      protein: parseNutrientValue('Protein'),
      carbs: parseNutrientValue('Total Carbohydrate'),
      fat: parseNutrientValue('Total Fat'),
      cholesterol: parseNutrientValue('Cholesterol'),
      fiber: parseNutrientValue('Dietary Fiber'),
      sugar: parseNutrientValue('Sugars'),
      calcium: parseNutrientValue('Calcium'),
      iron: parseNutrientValue('Iron'),
      potassium: parseNutrientValue('Potassium'),
      vitaminD: parseNutrientValue('Vitamin D'),
      sodium: parseNutrientValue('Sodium'),
    );

    widget.onMealSelected(foodEntry);
  }
}

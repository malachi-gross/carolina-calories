import 'package:flutter/material.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import 'package:carolina_calories/services/meal_plan_service.dart';
import 'package:carolina_calories/services/user_service.dart';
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
  DateTime _selectedDate = DateTime.now();
  late DateTime _selectedWeekStart;
  late PageController _pageController;
  int _currentPageIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedWeekStart = MealPlanService.getWeekStart(DateTime.now());
    _currentPageIndex = DateTime.now().difference(_selectedWeekStart).inDays;
    _pageController = PageController(initialPage: _currentPageIndex);

    // Load weekly plan via service
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MealPlanService>().loadWeeklyPlan(_selectedWeekStart);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
    // Capture service before async gap
    final mealPlanService = context.read<MealPlanService>();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );

    if (picked != null && mounted) {
      final newWeekStart = MealPlanService.getWeekStart(picked);
      setState(() {
        _selectedDate = picked;
        _selectedWeekStart = newWeekStart;
        _currentPageIndex = picked.difference(_selectedWeekStart).inDays;
      });
      mealPlanService.loadWeeklyPlan(_selectedWeekStart);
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
                    dateStr: date,
                    onMealSelected: (meal) {
                      context.read<MealPlanService>().addMeal(
                            date,
                            mealTime,
                            meal,
                          );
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
    final mealPlanService = context.watch<MealPlanService>();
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
        child: mealPlanService.isLoading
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
                        }
                      },
                      itemCount: 7,
                      itemBuilder: (context, index) {
                        final date =
                            _selectedWeekStart.add(Duration(days: index));
                        final dateStr = DateFormat('yyyy-MM-dd').format(date);
                        final mealsForDay =
                            MealPlanService.getMealsForDay(date);
                        final totals =
                            mealPlanService.calculateDailyTotals(dateStr);

                        return ListView(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                          children: [
                            if (nutritionTargets != null)
                              DailySummaryCard(
                                totals: totals,
                                targets: nutritionTargets,
                              ),
                            ...mealsForDay.map((mealTime) {
                              final meals =
                                  mealPlanService.getMeals(dateStr, mealTime);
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
                                    mealPlanService.updateMealQuantity(
                                        dateStr, mealTime, meal, increase),
                                onMealRemoved: (meal) =>
                                    mealPlanService.removeAllMeals(
                                        dateStr, mealTime, meal.foodItem),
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

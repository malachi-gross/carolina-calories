import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/screens/homepage/tabs/today/today_tab.dart';
import 'package:carolina_calories/screens/homepage/tabs/planner/planner_tab.dart';
import 'package:carolina_calories/screens/homepage/tabs/stats/stats_tab.dart';
import 'package:carolina_calories/screens/homepage/tabs/settings/settings_tab.dart';
import 'package:carolina_calories/services/user_service.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import 'package:carolina_calories/services/meal_plan_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import 'homepage/meal_pages/select/select_area.dart';
import 'homepage/meal_pages/menu/menu.dart';

class MainShell extends StatefulWidget {
  final Map<String, dynamic>? navigationArgs;

  const MainShell({
    super.key,
    this.navigationArgs,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();

    // Initialize services if not already done
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userService = context.read<UserService>();
      final foodLogService = context.read<FoodLogService>();

      if (!userService.isInitialized) {
        userService.initialize();
      }
      if (!foodLogService.isInitialized) {
        foodLogService.initialize();
      }

      // Handle navigation args
      if (widget.navigationArgs != null) {
        _handleNavigationArgs(widget.navigationArgs!);
      }
    });
  }

  Future<void> _handleNavigationArgs(Map<String, dynamic> args) async {
    // Handle planner entries (non-today dates)
    if (args.containsKey('plannerEntries')) {
      final mealPlanService = context.read<MealPlanService>();
      final entries = args['plannerEntries'] as List<FoodEntry>;
      final dateStr = args['plannerDate'] as String;
      final mealTime = args['plannerMealTime'] as String;

      for (final entry in entries) {
        await mealPlanService.addMeal(dateStr, mealTime, entry);
      }

      // Switch to planner tab
      setState(() => _currentIndex = 1);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Added ${entries.length} item${entries.length > 1 ? 's' : ''} to $mealTime on ${_formatDateForDisplay(dateStr)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            backgroundColor: AppTheme.navyBlue,
            duration: const Duration(seconds: 3),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }

      if (args['showMenuReturn'] == true &&
          args['lastMenuParams'] != null &&
          mounted) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _showReturnToMenuDialog(args['lastMenuParams']);
          }
        });
      }
      return;
    }

    // Handle food log entries for specific dates (today or past)
    if (args.containsKey('foodLogEntries')) {
      final foodLogService = context.read<FoodLogService>();
      final entries = args['foodLogEntries'] as List<FoodEntry>;
      final date = args['foodLogDate'] as DateTime;

      for (final entry in entries) {
        await foodLogService.addEntryForDate(entry, date);
      }

      // Stay on Today tab (index 0)
      setState(() => _currentIndex = 0);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Added ${entries.length} item${entries.length > 1 ? 's' : ''} to ${_formatDateForFoodLog(date)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            backgroundColor: AppTheme.navyBlue,
            duration: const Duration(seconds: 3),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }

      if (args['showMenuReturn'] == true &&
          args['lastMenuParams'] != null &&
          mounted) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _showReturnToMenuDialog(args['lastMenuParams']);
          }
        });
      }
      return;
    }

    // Handle food log entries (legacy - today only, no meal planner)
    if (args.containsKey('foodEntries')) {
      final foodLogService = context.read<FoodLogService>();
      final entries = args['foodEntries'] as List<FoodEntry>;

      // Add to food log only
      for (final entry in entries) {
        await foodLogService.addEntry(entry);
      }

      if (args['showMenuReturn'] == true &&
          args['lastMenuParams'] != null &&
          mounted) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _showReturnToMenuDialog(args['lastMenuParams']);
          }
        });
      }
    }
  }

  String _formatDateForDisplay(String dateStr) {
    final parts = dateStr.split('-');
    final date = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);

    if (date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day) {
      return 'Tomorrow';
    }

    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }

  String _formatDateForFoodLog(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final targetDate = DateTime(date.year, date.month, date.day);

    if (targetDate == today) {
      return 'Today';
    } else if (targetDate == yesterday) {
      return 'Yesterday';
    }

    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }

  void _showReturnToMenuDialog(Map<String, dynamic> menuParams) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Expanded(
              child: Text(
                'Return to menu to add more items?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('Dismiss'),
            ),
            ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                _returnToLastMenu(menuParams);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.navyBlue,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: const Text('Return'),
            ),
          ],
        ),
        backgroundColor: AppTheme.navyBlue,
        duration: const Duration(seconds: 4),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        dismissDirection: DismissDirection.down,
        elevation: 6,
      ),
    );
  }

  void _returnToLastMenu(Map<String, dynamic> menuParams) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => Menu(
          urlIdentifier: menuParams['urlIdentifier'] as String,
          locationName: menuParams['locationName'] as String,
          nutritionTargets:
              menuParams['nutritionTargets'] as Map<String, dynamic>?,
        ),
      ),
    );
  }

  void _onTabTapped(int index) {
    // Center button (index 2) opens food entry flow
    if (index == 2) {
      final userService = context.read<UserService>();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              SelectArea(nutritionTargets: userService.nutritionTargets),
        ),
      );
      return; // Don't change tab
    }
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final userService = context.watch<UserService>();
    final foodLogService = context.watch<FoodLogService>();

    final isLoading = userService.isLoading || foodLogService.isLoading;

    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex > 2 ? _currentIndex - 1 : _currentIndex,
        children: const [
          TodayTab(),
          PlannerTab(),
          StatsTab(),
          SettingsTab(),
        ],
      ),
      bottomNavigationBar: BottomAppBar(
        height: 70,
        padding: EdgeInsets.zero,
        notchMargin: 8,
        shape: const CircularNotchedRectangle(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.today, 'Today'),
            _buildNavItem(1, Icons.calendar_month, 'Planner'),
            const SizedBox(width: 56), // Space for FAB
            _buildNavItem(3, Icons.bar_chart, 'Stats'),
            _buildNavItem(4, Icons.settings, 'Settings'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _onTabTapped(2),
        backgroundColor: AppTheme.carolinaBlue,
        elevation: 4,
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
      floatingActionButtonLocation: const _FABPosition(),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    // Map visual index to actual tab index (accounting for center FAB placeholder)
    final visualIndex = index > 2 ? index - 1 : index;
    final currentVisualIndex =
        _currentIndex > 2 ? _currentIndex - 1 : _currentIndex;
    final isActiveVisual = visualIndex == currentVisualIndex;

    return InkWell(
      onTap: () => _onTabTapped(index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActiveVisual ? AppTheme.carolinaBlue : Colors.grey,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isActiveVisual ? AppTheme.carolinaBlue : Colors.grey,
                fontWeight:
                    isActiveVisual ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom FAB location that positions the button lower (more in line with nav bar)
class _FABPosition extends FloatingActionButtonLocation {
  const _FABPosition();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    // Get the default center docked position
    final double fabX = (scaffoldGeometry.scaffoldSize.width -
            scaffoldGeometry.floatingActionButtonSize.width) /
        2.0;

    // Position the FAB lower - closer to the bottom of the screen
    final double fabY = scaffoldGeometry.scaffoldSize.height -
        scaffoldGeometry.floatingActionButtonSize.height -
        42; // 16px from bottom

    return Offset(fabX, fabY);
  }
}

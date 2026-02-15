import 'package:carolina_calories/screens/homepage/components/health_insights.dart';
import 'package:carolina_calories/screens/homepage/components/menu_drawer.dart';
import 'package:carolina_calories/screens/homepage/components/nutrition/nutrition_summary.dart';
import 'package:carolina_calories/models/daily_log.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/screens/homepage/components/nutrition_trends.dart';
import 'package:carolina_calories/screens/homepage/components/weight_tracker.dart';
import 'package:carolina_calories/services/user_service.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import 'components/welcome_header.dart';

class Homepage extends StatefulWidget {
  final Map<String, dynamic>? navigationArgs;

  const Homepage({
    super.key,
    this.navigationArgs,
  });

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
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
    if (args.containsKey('foodEntries')) {
      final foodLogService = context.read<FoodLogService>();
      for (final entry in args['foodEntries'] as List<FoodEntry>) {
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
    if (menuParams.containsKey('urlIdentifier')) {
      context.pushReplacement('/carolina-menu', extra: menuParams);
    } else if (menuParams.containsKey('menuModel')) {
      context.pushReplacement('/external-menu', extra: menuParams);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userService = context.watch<UserService>();
    final foodLogService = context.watch<FoodLogService>();

    final isLoading = userService.isLoading || foodLogService.isLoading;
    final nutritionTargets = userService.nutritionTargets;
    final isWeightGain = userService.isWeightGain;
    final weeklyLogs = foodLogService.weeklyLogs;
    final monthlyLogs = foodLogService.monthlyLogs;
    final isLoadingMonthly = foodLogService.isLoadingMonthly;

    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: const Text('Carolina Calories'),
        backgroundColor: AppTheme.carolinaBlue,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              context.push('/select-area', extra: nutritionTargets);
            },
          ),
        ],
      ),
      drawer: MenuDrawer(
        nutritionTargets: nutritionTargets,
        isWeightGain: isWeightGain,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await foodLogService.refresh();
              },
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const WelcomeHeader(),
                        const SizedBox(height: 24),
                        NutritionSummary(
                          dailyLog: weeklyLogs.isNotEmpty
                              ? weeklyLogs[0]
                              : DailyLog(),
                          nutritionTargets: nutritionTargets,
                          isWeightGain: isWeightGain,
                        ),
                        const SizedBox(height: 24),
                        NutritionTrends(
                          weeklyLogs: weeklyLogs,
                          monthlyLogs: monthlyLogs,
                          nutritionTargets: nutritionTargets,
                          isLoadingMonthly: isLoadingMonthly,
                        ),
                        const SizedBox(height: 24),
                        WeightTracker(
                          isWeightGain: isWeightGain,
                        ),
                        const SizedBox(height: 24),
                        HealthInsights(
                          weeklyLogs: weeklyLogs,
                          nutritionTargets: nutritionTargets,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

import 'package:carolina_calories/screens/homepage/tabs/stats/widgets/health_insights.dart';
import 'package:carolina_calories/screens/homepage/tabs/stats/widgets/nutrition_trends.dart';
import 'package:carolina_calories/screens/homepage/tabs/stats/widgets/weight_tracker.dart';
import 'package:carolina_calories/services/user_service.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../config/app_theme.dart';

class StatsTab extends StatelessWidget {
  const StatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final userService = context.watch<UserService>();
    final foodLogService = context.watch<FoodLogService>();

    final nutritionTargets = userService.nutritionTargets;
    final isWeightGain = userService.isWeightGain;
    final weeklyLogs = foodLogService.weeklyLogs;
    final monthlyLogs = foodLogService.monthlyLogs;
    final isLoadingMonthly = foodLogService.isLoadingMonthly;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await foodLogService.refresh();
        },
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Text(
                    'Statistics',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.navyBlue,
                    ),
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
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

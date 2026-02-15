import 'package:carolina_calories/models/daily_log.dart';
import 'package:carolina_calories/screens/homepage/components/nutrition/nutrition_summary.dart';
import 'package:carolina_calories/screens/homepage/components/welcome_header.dart';
import 'package:carolina_calories/screens/homepage/pages/food_log/embedded_food_log.dart';
import 'package:carolina_calories/services/user_service.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/app_theme.dart';

class TodayTab extends StatelessWidget {
  const TodayTab({super.key});

  @override
  Widget build(BuildContext context) {
    final userService = context.watch<UserService>();
    final foodLogService = context.watch<FoodLogService>();

    final nutritionTargets = userService.nutritionTargets;
    final isWeightGain = userService.isWeightGain;
    final weeklyLogs = foodLogService.weeklyLogs;

    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: const Text('Carolina Calories'),
        backgroundColor: AppTheme.carolinaBlue,
        automaticallyImplyLeading: false,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await foodLogService.refresh();
        },
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const WelcomeHeader(showAccountIcon: false),
                  const SizedBox(height: 24),
                  NutritionSummary(
                    dailyLog: weeklyLogs.isNotEmpty
                        ? weeklyLogs[0]
                        : DailyLog(),
                    nutritionTargets: nutritionTargets,
                    isWeightGain: isWeightGain,
                  ),
                  const SizedBox(height: 24),
                  EmbeddedFoodLog(
                    nutritionTargets: nutritionTargets,
                    isWeightGain: isWeightGain,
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

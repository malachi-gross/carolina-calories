import 'package:flutter/material.dart';
import 'package:carolina_calories/models/daily_log.dart';

import '../../../config/app_theme.dart';

class HealthInsights extends StatelessWidget {
  final List<DailyLog> weeklyLogs;
  final Map<String, dynamic>? nutritionTargets;

  const HealthInsights({
    super.key,
    required this.weeklyLogs,
    this.nutritionTargets,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.insights, color: AppTheme.carolinaBlue, size: 28),
              SizedBox(width: 12),
              Text('Health Insights'),
            ],
          ),
          const SizedBox(height: 24),
          _buildInsightCards(),
        ],
      ),
    );
  }

  Widget _buildInsightCards() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildInsightCard(
          'Calorie Trend',
          _analyzeCalorieTrend(),
          Icons.trending_up,
          AppTheme.carolinaBlue,
        ),
        _buildInsightCard(
          'Protein Goal',
          _analyzeProteinGoal(),
          Icons.fitness_center,
          AppTheme.darkGray,
        ),
        _buildInsightCard(
          'Nutrient Balance',
          _analyzeNutrientBalance(),
          Icons.balance,
          AppTheme.navyBlue,
        ),
        _buildInsightCard(
          'Weekly Progress',
          _analyzeWeeklyProgress(),
          Icons.calendar_today,
          Colors.orange,
        ),
      ],
    );
  }

  Widget _buildInsightCard(
      String title, String message, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.navyBlue.withOpacity(0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _analyzeCalorieTrend() {
    if (weeklyLogs.length < 2) return "Not enough data for trend analysis";

    final recentLogs = weeklyLogs.take(3).toList();
    final recentAvg = recentLogs.isEmpty
        ? 0
        : recentLogs.map((log) => log.totalCalories).reduce((a, b) => a + b) /
            recentLogs.length;
    final target = nutritionTargets?['calories'] ?? 2000;

    if ((recentAvg - target).abs() < 100) {
      return "🎯 Right on track with your calorie goal!";
    } else if (recentAvg > target) {
      return "📈 Slightly above target - consider lighter meals";
    } else {
      return "📉 Below target - try increasing portion sizes";
    }
  }

  String _analyzeProteinGoal() {
    if (weeklyLogs.isEmpty) return "No recent protein data";

    final recentProtein = weeklyLogs[0].totalProtein;
    final target = nutritionTargets?['macros']?['protein'] ?? 50;

    if (recentProtein >= target) {
      return "💪 Crushing your protein goals!";
    } else if (recentProtein >= target * 0.8) {
      return "🎯 Almost there - just a bit more protein needed";
    } else {
      return "🥩 Try adding more protein-rich foods";
    }
  }

  String _analyzeNutrientBalance() {
    if (weeklyLogs.isEmpty) return "No recent nutrient data";

    final today = weeklyLogs[0];
    final targets = nutritionTargets?['micros'];
    if (targets == null) return "Nutrient targets not set";

    List<String> deficientNutrients = [];
    List<String> goodNutrients = [];

    if (today.totalCalcium < (targets['calcium'] * 0.7)) {
      deficientNutrients.add("calcium");
    } else {
      goodNutrients.add("calcium");
    }
    if (today.totalIron < (targets['iron'] * 0.7)) {
      deficientNutrients.add("iron");
    } else {
      goodNutrients.add("iron");
    }

    if (deficientNutrients.isEmpty) {
      return "🌟 Great nutrient balance! Strong in ${goodNutrients.join(' and ')}";
    } else {
      return "💪 Consider foods rich in ${deficientNutrients.join(' and ')}";
    }
  }

  String _analyzeWeeklyProgress() {
    if (weeklyLogs.isEmpty) return "Start logging to see weekly progress";

    int daysLogged = weeklyLogs.length;
    return "📅 Logged $daysLogged/${daysLogged >= 7 ? '7' : '7'} days this week";
  }
}

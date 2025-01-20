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
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 800
            ? 3
            : constraints.maxWidth > 600
                ? 2
                : 1;

        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildQuickStats(),
              const SizedBox(height: 24),
              _buildInsightGrid(crossAxisCount, constraints.maxWidth),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.carolinaBlue.withOpacity(1),
            AppTheme.carolinaBlue.withOpacity(0.5),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.insights, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Health Insights',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Your wellness overview',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    if (weeklyLogs.isEmpty) return const SizedBox.shrink();

    final avgCalories = _calculateAverageCalories();
    final avgProtein = _calculateAverageProtein();
    final daysLogged = weeklyLogs.where((log) => log.totalCalories > 0).length;
    final consistency = (daysLogged / 7 * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildQuickStatItem(
            icon: Icons.local_fire_department,
            iconColor: Colors.orange,
            label: 'Avg. Calories',
            value: avgCalories.toString(),
            unit: 'kcal',
          ),
          _buildQuickStatItem(
            icon: Icons.fitness_center,
            iconColor: Colors.blue,
            label: 'Avg. Protein',
            value: avgProtein.toString(),
            unit: 'g',
          ),
          _buildQuickStatItem(
            icon: Icons.calendar_today,
            iconColor: Colors.green,
            label: 'Consistency',
            value: consistency.toString(),
            unit: '%',
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatItem({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String unit,
  }) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              style: TextStyle(
                color: Colors.grey[800],
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              children: [
                TextSpan(text: value),
                TextSpan(
                  text: ' $unit',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightGrid(int crossAxisCount, double maxWidth) {
    // Adjust aspect ratio and spacing for single column
    final aspectRatio = crossAxisCount == 1 ? 3.0 : 1.5;
    final horizontalPadding = crossAxisCount == 1 ? 0.0 : 16.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          childAspectRatio: aspectRatio,
          crossAxisSpacing: 16,
          mainAxisSpacing: crossAxisCount == 1 ? 12 : 16,
        ),
        itemCount: 6,
        itemBuilder: (context, index) {
          final insights = [
            (
              'Calorie Trend',
              _analyzeCalorieTrend(),
              Icons.trending_up,
              AppTheme.carolinaBlue
            ),
            (
              'Protein Progress',
              _analyzeProteinGoal(),
              Icons.fitness_center,
              Colors.orange
            ),
            (
              'Nutrient Balance',
              _analyzeNutrientBalance(),
              Icons.balance,
              Colors.green
            ),
            (
              'Consistency',
              _analyzeConsistency(),
              Icons.calendar_today,
              Colors.purple
            ),
            (
              'Macro Balance',
              _analyzeMacroBalance(),
              Icons.pie_chart,
              Colors.teal
            ),
            (
              'Goal Progress',
              _analyzeGoalProgress(),
              Icons.track_changes,
              Colors.indigo
            ),
          ];

          final (title, message, icon, color) = insights[index];
          return _buildInsightCard(
            title,
            message,
            icon,
            color,
            isSingleColumn: crossAxisCount == 1,
          );
        },
      ),
    );
  }

  Widget _buildInsightCard(
    String title,
    String message,
    IconData icon,
    Color color, {
    bool isSingleColumn = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.all(isSingleColumn ? 20 : 16),
      child: isSingleColumn
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[800],
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[800],
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  int _calculateAverageCalories() {
    final values = weeklyLogs.where((log) => log.totalCalories > 0);
    if (values.isEmpty) return 0;
    final total =
        values.map((log) => log.totalCalories).reduce((a, b) => a + b);
    return (total / values.length).round();
  }

  int _calculateAverageProtein() {
    final values = weeklyLogs.where((log) => log.totalCalories > 0);
    if (values.isEmpty) return 0;
    final total = values.map((log) => log.totalProtein).reduce((a, b) => a + b);
    return (total / values.length).round();
  }

  String _analyzeCalorieTrend() {
    final values = weeklyLogs.where((log) => log.totalCalories > 0);
    if (values.length < 2) return "Not enough data for trend analysis";

    final recentLogs = values.take(3).toList();
    final recentAvg = recentLogs.isEmpty
        ? 0
        : recentLogs.map((log) => log.totalCalories).reduce((a, b) => a + b) /
            recentLogs.length;
    final target = nutritionTargets?['calories'] ?? 2000;
    final percentDiff = ((recentAvg - target) / target * 100).round();

    if (percentDiff.abs() < 5) {
      return "🎯 On target! Average: ${recentAvg.round()} kcal";
    } else if (percentDiff > 0) {
      return "📈 $percentDiff% above target (${recentAvg.round()} kcal)";
    } else {
      return "📉 ${percentDiff.abs()}% below target (${recentAvg.round()} kcal)";
    }
  }

  String _analyzeProteinGoal() {
    final values = weeklyLogs.where((log) => log.totalCalories > 0);
    if (values.isEmpty) return "No recent protein data";

    final avgProtein = _calculateAverageProtein();
    final target = nutritionTargets?['protein'] ?? 50;
    final percentOfGoal = (avgProtein / target * 100).round();

    if (percentOfGoal >= 100) {
      return "💪 Averaging ${avgProtein}g ($percentOfGoal% of goal)";
    } else if (percentOfGoal >= 80) {
      return "🎯 ${avgProtein}g/day ($percentOfGoal% of ${target}g goal)";
    } else {
      return "🥩 ${avgProtein}g/day (need ${target - avgProtein}g more)";
    }
  }

  String _analyzeNutrientBalance() {
    if (weeklyLogs.isEmpty) return "No recent nutrient data";

    final today = weeklyLogs[0];
    final targets = nutritionTargets;
    if (targets == null) return "Nutrient targets not set";

    // Focus on most critical nutrients
    Map<String, (double value, double target, String emoji)> nutrients = {
      'Protein': (today.totalProtein, targets['protein'].toDouble(), '💪'),
      'Fiber': (today.totalFiber, targets['fiber'].toDouble(), '🌾'),
      'Iron': (today.totalIron, targets['iron'].toDouble(), '🔴'),
      'Calcium': (today.totalCalcium, targets['calcium'].toDouble(), '🦴'),
      'Potassium': (
        today.totalPotassium,
        targets['potassium'].toDouble(),
        '🍌'
      ),
    };

    List<String> insights = [];

    nutrients.forEach((nutrient, details) {
      final (value, target, emoji) = details;
      final progress = value / target;

      if (progress < 0.7) {
        insights.add('$emoji $nutrient (${(progress * 100).round()}%)');
      }
    });

    if (insights.isEmpty) {
      return "🌟 Great balance! Key nutrients on track";
    } else if (insights.length == 5) {
      return "Need more: Protein • Fiber • Iron • Calcium • Potassium";
    } else {
      return "Need more: ${insights.join(' • ')}";
    }
  }

  String _analyzeConsistency() {
    final daysLogged = weeklyLogs.where((log) => log.totalCalories > 0).length;
    final consistency = (daysLogged / 7 * 100).round();

    if (daysLogged == 7) {
      return "🏆 Perfect week! All 7 days logged";
    } else if (daysLogged >= 5) {
      return "📅 Good consistency! $daysLogged/7 days ($consistency%)";
    } else {
      return "📝 Logged $daysLogged/7 days this week ($consistency%)";
    }
  }

  String _analyzeMacroBalance() {
    if (weeklyLogs.isEmpty) return "No macro data available";

    final weeklyProtein =
        weeklyLogs.map((log) => log.totalProtein).reduce((a, b) => a + b);
    final weeklyCarbs =
        weeklyLogs.map((log) => log.totalCarbs).reduce((a, b) => a + b);
    final weeklyFat =
        weeklyLogs.map((log) => log.totalFat).reduce((a, b) => a + b);
    final weeklyCals =
        weeklyLogs.map((log) => log.totalCalories).reduce((a, b) => a + b);

    final today = weeklyLogs[0];
    final totalCals = today.totalCalories;

    if (weeklyCals == 0) {
      return "Today - N/A\n"
          "Weekly - N/A\n";
    }

    final weeklyProteinPct = (weeklyProtein * 4 / weeklyCals * 100).round();
    final weeklyCarbsPct = (weeklyCarbs * 4 / weeklyCals * 100).round();
    final weeklyFatPct = (weeklyFat * 9 / weeklyCals * 100).round();

    if (totalCals == 0) {
      return "Today - N/A\n"
          "Weekly - P: $weeklyProteinPct% • C: $weeklyCarbsPct% • F: $weeklyFatPct%";
    }

    final proteinCals = today.totalProtein * 4;
    final carbsCals = today.totalCarbs * 4;
    final fatCals = today.totalFat * 9;

    final proteinPct = (proteinCals / totalCals * 100).round();
    final carbsPct = (carbsCals / totalCals * 100).round();
    final fatPct = (fatCals / totalCals * 100).round();

    return "Today - P: $proteinPct% • C: $carbsPct% • F: $fatPct%\n"
        "Weekly - P: $weeklyProteinPct% • C: $weeklyCarbsPct% • F: $weeklyFatPct%";
  }

  String _analyzeGoalProgress() {
    if (weeklyLogs.isEmpty || nutritionTargets == null) {
      return "Set goals to track progress";
    }

    final calorieGoal = nutritionTargets!['calories'] ?? 2000;
    final avgCalories = _calculateAverageCalories();
    final weekProgress = (avgCalories / calorieGoal * 100).round();

    if (weekProgress > 90 && weekProgress < 110) {
      return "🎯 On track! $weekProgress% of calorie goal";
    } else if (weekProgress >= 110) {
      return "⚠️ ${weekProgress - 100}% over calorie goal";
    } else {
      return "📉 ${100 - weekProgress}% under calorie goal";
    }
  }
}

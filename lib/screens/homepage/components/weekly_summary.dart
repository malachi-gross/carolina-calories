import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/daily_log.dart';

import '../../../config/app_theme.dart';

class WeeklySummary extends StatefulWidget {
  final List<DailyLog> weeklyLogs;

  const WeeklySummary({
    super.key,
    required this.weeklyLogs,
  });

  @override
  State<WeeklySummary> createState() => _WeeklySummaryState();
}

class _WeeklySummaryState extends State<WeeklySummary> {
  String selectedMetric = 'totalCalories';

  final Map<String, String> metricLabels = {
    'totalCalories': 'Calories (kcal)',
    'totalProtein': 'Protein (g)',
    'totalCarbs': 'Carbs (g)',
    'totalFat': 'Fat (g)',
    'totalCholesterol': 'Cholesterol (mg)',
    'totalFiber': 'Fiber (g)',
    'totalSugar': 'Sugar (g)',
    'totalCalcium': 'Calcium (mg)',
    'totalIron': 'Iron (mg)',
    'totalPotassium': 'Potassium (mg)',
    'totalVitaminD': 'Vitamin D (IU)',
    'totalSodium': 'Sodium (mg)',
  };

  double getMetricValue(DailyLog log) {
    switch (selectedMetric) {
      case 'totalCalories':
        return log.totalCalories;
      case 'totalProtein':
        return log.totalProtein;
      case 'totalCarbs':
        return log.totalCarbs;
      case 'totalFat':
        return log.totalFat;
      case 'totalCholesterol':
        return log.totalCholesterol;
      case 'totalFiber':
        return log.totalFiber;
      case 'totalSugar':
        return log.totalSugar;
      case 'totalCalcium':
        return log.totalCalcium;
      case 'totalIron':
        return log.totalIron;
      case 'totalPotassium':
        return log.totalPotassium;
      case 'totalVitaminD':
        return log.totalVitaminD;
      case 'totalSodium':
        return log.totalSodium;
      default:
        return 0.0;
    }
  }

  double getInterval() {
    // Define appropriate intervals for different metrics
    switch (selectedMetric) {
      case 'totalCalories':
        return 500;
      case 'totalProtein':
      case 'totalCarbs':
      case 'totalFat':
      case 'totalFiber':
      case 'totalSugar':
        return 20;
      case 'totalCholesterol':
        return 50;
      case 'totalCalcium':
      case 'totalPotassium':
      case 'totalSodium':
        return 200;
      case 'totalIron':
        return 5;
      case 'totalVitaminD':
        return 100;
      default:
        return 100;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.timeline, color: AppTheme.carolinaBlue, size: 28),
                  SizedBox(width: 12),
                  Text('Weekly Summary'),
                ],
              ),
              _buildMetricSelector(),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 250,
            child: LineChart(_createChartData()),
          ),
          const SizedBox(height: 16),
          _buildWeeklyStats(),
        ],
      ),
    );
  }

  Widget _buildMetricSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.carolinaBlue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButton<String>(
        value: selectedMetric,
        icon: const Icon(Icons.arrow_drop_down, color: AppTheme.carolinaBlue),
        underline: const SizedBox(),
        style: const TextStyle(color: AppTheme.navyBlue),
        onChanged: (String? newValue) {
          if (newValue != null) {
            setState(() {
              selectedMetric = newValue;
            });
          }
        },
        items: metricLabels.entries
            .map<DropdownMenuItem<String>>((MapEntry<String, String> entry) {
          return DropdownMenuItem<String>(
            value: entry.key,
            child: Text(entry.value),
          );
        }).toList(),
      ),
    );
  }

  LineChartData _createChartData() {
    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: getInterval(),
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: Colors.grey.withOpacity(0.1),
            strokeWidth: 1,
          );
        },
      ),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: getInterval(),
            getTitlesWidget: (value, meta) {
              return Text(
                value.toInt().toString(),
                style: TextStyle(
                  color: AppTheme.navyBlue.withOpacity(0.6),
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final date =
                  DateTime.now().subtract(Duration(days: (6 - value).toInt()));
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  DateFormat('E').format(date),
                  style: TextStyle(
                    color: AppTheme.navyBlue.withOpacity(0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            },
          ),
        ),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: List.generate(widget.weeklyLogs.length, (index) {
            return FlSpot(
              6 - index.toDouble(),
              getMetricValue(widget.weeklyLogs[index]),
            );
          }),
          isCurved: true,
          color: AppTheme.carolinaBlue,
          barWidth: 3,
          //preventCurveOverShooting: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) {
              return FlDotCirclePainter(
                radius: 4,
                color: Colors.white,
                strokeWidth: 2,
                strokeColor: AppTheme.carolinaBlue,
              );
            },
          ),
          belowBarData: BarAreaData(
            show: true,
            color: AppTheme.carolinaBlue.withOpacity(0.1),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyStats() {
    final values = widget.weeklyLogs
        .where((log) => log.totalCalories > 0)
        .map((log) => getMetricValue(log));

    if (values.isEmpty) return const SizedBox.shrink();
    final avgValue = values.reduce((a, b) => a + b) / values.length;
    final maxValue = values.reduce((a, b) => a > b ? a : b);

    final unit =
        metricLabels[selectedMetric]?.replaceAll(RegExp(r'.*\(|\)'), '') ?? '';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatCard('Avg. Daily', '${avgValue.round()} $unit'),
        _buildStatCard('Peak Day', '${maxValue.round()} $unit'),
        _buildStatCard('Days Logged', '${values.length}'),
      ],
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.carolinaBlue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppTheme.navyBlue.withOpacity(0.6),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.navyBlue,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

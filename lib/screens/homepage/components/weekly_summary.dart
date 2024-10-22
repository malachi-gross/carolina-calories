import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/daily_log.dart';

import '../../../config/app_theme.dart';

class WeeklySummary extends StatelessWidget {
  final List<DailyLog> weeklyLogs;

  const WeeklySummary({
    super.key,
    required this.weeklyLogs,
  });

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
              _buildLegend(),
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

  Widget _buildLegend() {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: AppTheme.carolinaBlue,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Calories',
          style: TextStyle(
            color: AppTheme.navyBlue.withOpacity(0.8),
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  LineChartData _createChartData() {
    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 500,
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
            interval: 500,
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
          spots: List.generate(weeklyLogs.length, (index) {
            return FlSpot(
              6 - index.toDouble(),
              weeklyLogs[index].totalCalories,
            );
          }),
          isCurved: true,
          color: AppTheme.carolinaBlue,
          barWidth: 3,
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
    if (weeklyLogs.isEmpty) return const SizedBox.shrink();

    final avgCalories =
        weeklyLogs.map((log) => log.totalCalories).reduce((a, b) => a + b) /
            weeklyLogs.length;
    final maxCalories = weeklyLogs
        .map((log) => log.totalCalories)
        .reduce((a, b) => a > b ? a : b);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatCard('Avg. Daily', '${avgCalories.toInt()} kcal'),
        _buildStatCard('Peak Day', '${maxCalories.toInt()} kcal'),
        _buildStatCard('Days Logged', '${weeklyLogs.length}'),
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

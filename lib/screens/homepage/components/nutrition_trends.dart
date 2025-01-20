import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/daily_log.dart';

import '../../../config/app_theme.dart';

class NutritionTrends extends StatefulWidget {
  final List<DailyLog> weeklyLogs;
  final List<DailyLog> monthlyLogs;
  final Map<String, dynamic>? nutritionTargets;
  final bool isLoadingMonthly;

  const NutritionTrends({
    super.key,
    required this.weeklyLogs,
    required this.monthlyLogs,
    required this.nutritionTargets,
    required this.isLoadingMonthly,
  });

  @override
  State<NutritionTrends> createState() => _NutritionTrendsState();
}

class _NutritionTrendsState extends State<NutritionTrends> {
  String selectedMetric = 'totalCalories';
  bool showAsPercentage = false;
  bool showWeekly = true;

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
    'totalVitaminD': 'Vitamin D (mcg)',
    'totalSodium': 'Sodium (mg)',
  };

  Map<String, double> recommendedValues = {};

  @override
  void initState() {
    super.initState();
    recommendedValues = {
      'totalCalories': widget.nutritionTargets?['calories'].toDouble() ?? 2000,
      'totalProtein': widget.nutritionTargets?['protein'].toDouble() ?? 50,
      'totalCarbs': widget.nutritionTargets?['carbs'].toDouble() ?? 275,
      'totalFat': widget.nutritionTargets?['fat'].toDouble() ?? 60,
      'totalCholesterol':
          widget.nutritionTargets?['cholesterol'].toDouble() ?? 60,
      'totalFiber': widget.nutritionTargets?['fiber'].toDouble() ?? 28,
      'totalSugar': widget.nutritionTargets?['sugar'].toDouble() ?? 50,
      'totalCalcium': widget.nutritionTargets?['calcium'].toDouble() ?? 1000,
      'totalIron': widget.nutritionTargets?['iron'].toDouble() ?? 18,
      'totalPotassium':
          widget.nutritionTargets?['potassium'].toDouble() ?? 3500,
      'totalVitaminD': widget.nutritionTargets?['vitaminD'].toDouble() ?? 15,
      'totalSodium': widget.nutritionTargets?['sodium'].toDouble() ?? 2300,
    };
  }

  double getMetricValue(DailyLog log) {
    final absoluteValue = switch (selectedMetric) {
      'totalCalories' => log.totalCalories,
      'totalProtein' => log.totalProtein,
      'totalCarbs' => log.totalCarbs,
      'totalFat' => log.totalFat,
      'totalCholesterol' => log.totalCholesterol,
      'totalFiber' => log.totalFiber,
      'totalSugar' => log.totalSugar,
      'totalCalcium' => log.totalCalcium,
      'totalIron' => log.totalIron,
      'totalPotassium' => log.totalPotassium,
      'totalVitaminD' => log.totalVitaminD,
      'totalSodium' => log.totalSodium,
      _ => 0.0,
    };

    if (!showAsPercentage) return absoluteValue;

    final target = recommendedValues[selectedMetric] ?? 1.0;
    return (absoluteValue / target) * 100;
  }

  double getInterval() {
    if (showAsPercentage) return 25.0;

    return switch (selectedMetric) {
      'totalCalories' => 500.0,
      'totalProtein' => 20.0,
      'totalCarbs' => 50.0,
      'totalFat' => 20.0,
      'totalCholesterol' => 50.0,
      'totalFiber' => 5.0,
      'totalSugar' => 5.0,
      'totalCalcium' => 200.0,
      'totalIron' => 2.0,
      'totalPotassium' => 500.0,
      'totalVitaminD' => 5.0,
      'totalSodium' => 200.0,
      _ => 100.0,
    };
  }

  (double, double) getAxisRange() {
    final logs = showWeekly ? widget.weeklyLogs : widget.monthlyLogs;
    final values = logs
        .map((log) => getMetricValue(log))
        .where((value) => value > 0)
        .toList();

    if (showAsPercentage) {
      double maxValue =
          values.isEmpty ? 100.0 : values.reduce((a, b) => a > b ? a : b);
      maxValue = (maxValue * 1.2).clamp(100.0, 500.0);
      final interval = getInterval();
      maxValue = (maxValue / interval).ceil() * interval;
      return (0, maxValue);
    }

    final recommendedValue = recommendedValues[selectedMetric] ?? 0.0;
    double maxValue = values.isEmpty
        ? recommendedValue
        : values.reduce((a, b) => a > b ? a : b);
    double maxY = maxValue > recommendedValue ? maxValue : recommendedValue;
    maxY = maxY * 1.2;
    final interval = getInterval();
    maxY = (maxY / interval).ceil() * interval;

    return (0, maxY);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          _buildMetricSelector(),
          const SizedBox(height: 32),
          _buildChartCard(),
          const SizedBox(height: 24),
          _buildStats(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final startDate = DateTime.now().subtract(
      Duration(days: showWeekly ? 6 : 29),
    );
    final endDate = DateTime.now();

    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nutrition Trends',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppTheme.carolinaBlue,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${DateFormat('MMM d').format(startDate)} - ${DateFormat('MMM d').format(endDate)}',
              style: TextStyle(
                fontSize: 16,
                color: AppTheme.navyBlue.withOpacity(0.6),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricSelector() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.carolinaBlue.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonHideUnderline(
              child: ButtonTheme(
                alignedDropdown: true,
                child: DropdownButton<String>(
                  value: selectedMetric,
                  icon: Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.carolinaBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  elevation: 16,
                  style: const TextStyle(
                    color: AppTheme.navyBlue,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  menuMaxHeight: 300,
                  items: metricLabels.entries.map<DropdownMenuItem<String>>(
                    (MapEntry<String, String> entry) {
                      final isSelected = selectedMetric == entry.key;
                      return DropdownMenuItem<String>(
                        value: entry.key,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.value,
                                style: TextStyle(
                                  color: isSelected
                                      ? AppTheme.carolinaBlue
                                      : AppTheme.navyBlue.withOpacity(0.8),
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  fontSize: 16,
                                ),
                              ),
                              if (isSelected)
                                Container(
                                  padding: const EdgeInsets.only(left: 16),
                                  child: const Icon(
                                    Icons.check_circle,
                                    color: AppTheme.carolinaBlue,
                                    size: 20,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        selectedMetric = newValue;
                      });
                    }
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard() {
    return Column(
      children: [
        Row(
          children: [
            Text(
              metricLabels[selectedMetric] ?? '',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.navyBlue,
              ),
            ),
            const Spacer(),
            Text(
              'Target: ${showAsPercentage ? '100%' : '${recommendedValues[selectedMetric]?.round() ?? 0.0}'}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.navyBlue,
              ),
            )
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 300,
          child: LineChart(_createChartData()),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            GestureDetector(
              onTap: () {
                if (!widget.isLoadingMonthly) {
                  setState(() {
                    showWeekly = !showWeekly;
                  });
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: widget.isLoadingMonthly
                      ? Colors.grey[300]
                      : AppTheme.carolinaBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: widget.isLoadingMonthly
                          ? Colors.grey
                          : AppTheme.carolinaBlue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      showWeekly ? 'Weekly' : 'Monthly',
                      style: TextStyle(
                        color: widget.isLoadingMonthly
                            ? Colors.grey
                            : AppTheme.carolinaBlue,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                setState(() {
                  showAsPercentage = !showAsPercentage;
                });
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: showAsPercentage
                      ? AppTheme.carolinaBlue
                      : AppTheme.carolinaBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(width: 4),
                    Text(
                      'Show',
                      style: TextStyle(
                        color: showAsPercentage
                            ? Colors.white
                            : AppTheme.carolinaBlue,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.percent_rounded,
                      size: 16,
                      color: showAsPercentage
                          ? Colors.white
                          : AppTheme.carolinaBlue,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  LineChartData _createChartData() {
    final logs = showWeekly ? widget.weeklyLogs : widget.monthlyLogs;
    final daysToShow = showWeekly ? 7 : 30;
    final targetValue =
        showAsPercentage ? 100.0 : (recommendedValues[selectedMetric] ?? 0.0);
    final (minY, maxY) = getAxisRange();

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: getInterval(),
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: AppTheme.navyBlue.withOpacity(0.05),
            strokeWidth: 1,
          );
        },
      ),
      extraLinesData: ExtraLinesData(
        horizontalLines: [
          HorizontalLine(
            y: targetValue,
            color: AppTheme.navyBlue.withOpacity(0.3),
            strokeWidth: 2,
            dashArray: [8, 4],
            label: HorizontalLineLabel(
              show: true,
              alignment: Alignment.topRight,
              padding: const EdgeInsets.only(right: 8, bottom: 4),
              style: TextStyle(
                color: AppTheme.navyBlue.withOpacity(0.6),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              labelResolver: (line) => '',
            ),
          ),
        ],
      ),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: getInterval(),
            reservedSize: 40,
            getTitlesWidget: (value, meta) {
              return Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  showAsPercentage
                      ? '${value.round()}%'
                      : value.toInt().toString(),
                  style: TextStyle(
                    color: AppTheme.navyBlue.withOpacity(0.6),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: showWeekly ? 1 : 5,
            reservedSize: 32,
            getTitlesWidget: (value, meta) {
              final date = DateTime.now()
                  .subtract(Duration(days: (daysToShow - 1 - value).toInt()));
              return SideTitleWidget(
                axisSide: meta.axisSide,
                space: 16,
                child: Text(
                  showWeekly
                      ? DateFormat('E').format(date)
                      : DateFormat('MMM d').format(date),
                  style: TextStyle(
                    color: AppTheme.navyBlue.withOpacity(0.8),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            },
          ),
        ),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: List.generate(logs.length, (index) {
            return FlSpot(
              (daysToShow - 1 - index).toDouble(),
              getMetricValue(logs[index]),
            );
          }),
          isCurved: true,
          color: AppTheme.carolinaBlue,
          barWidth: 3,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) {
              return FlDotCirclePainter(
                radius: 5,
                color: Colors.white,
                strokeWidth: 2.5,
                strokeColor: AppTheme.carolinaBlue,
              );
            },
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                AppTheme.carolinaBlue.withOpacity(0.5),
                AppTheme.carolinaBlue.withOpacity(0.1),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
      minX: 0,
      maxX: daysToShow - 1.0,
      minY: minY,
      maxY: maxY,
      lineTouchData: LineTouchData(
        enabled: true,
        touchTooltipData: LineTouchTooltipData(
          tooltipRoundedRadius: 8,
          tooltipPadding: const EdgeInsets.all(12),
          getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
            return touchedBarSpots.map((barSpot) {
              final date = DateTime.now().subtract(
                  Duration(days: (daysToShow - 1 - barSpot.x).toInt()));
              return LineTooltipItem(
                '${DateFormat('MMM d').format(date)}\n',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                children: [
                  TextSpan(
                    text: showAsPercentage
                        ? '${barSpot.y.toStringAsFixed(1)}%'
                        : '${barSpot.y.toStringAsFixed(1)} ${metricLabels[selectedMetric]?.replaceAll(RegExp(r'.*\(|\)'), '')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              );
            }).toList();
          },
        ),
        touchCallback:
            (FlTouchEvent event, LineTouchResponse? touchResponse) {},
        handleBuiltInTouches: true,
      ),
    );
  }

  Widget _buildStats() {
    final logs = showWeekly ? widget.weeklyLogs : widget.monthlyLogs;
    final values = logs
        .where((log) => getMetricValue(log) > 0)
        .map((log) => getMetricValue(log));

    if (values.isEmpty) return const SizedBox.shrink();

    final avgValue = values.reduce((a, b) => a + b) / values.length;
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final recommendedValue = recommendedValues[selectedMetric] ?? 0.0;
    final unit = showAsPercentage
        ? '%'
        : metricLabels[selectedMetric]?.replaceAll(RegExp(r'.*\(|\)'), '') ??
            '';
    final progressPercentage =
        ((avgValue / (showAsPercentage ? 100 : recommendedValue)) * 100)
            .round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${showWeekly ? 'Weekly' : 'Monthly'} Overview',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppTheme.navyBlue,
          ),
        ),
        const SizedBox(height: 16),
        Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.analytics_outlined,
                    label: 'Average Daily',
                    value: avgValue.round().toString(),
                    unit: unit,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.arrow_upward_rounded,
                    label: 'Peak Day',
                    value: maxValue.round().toString(),
                    unit: unit,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.calendar_today_outlined,
                    label: 'Days Logged',
                    value: values.length.toString(),
                    unit: 'days',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildProgressCard(
                    progressPercentage: progressPercentage,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required String unit,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navyBlue.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.carolinaBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 20,
              color: AppTheme.carolinaBlue,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              color: AppTheme.navyBlue.withOpacity(0.6),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    color: AppTheme.navyBlue,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: TextStyle(
                    color: AppTheme.navyBlue.withOpacity(0.6),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard({
    required int progressPercentage,
  }) {
    final Color progressColor = progressPercentage >= 100
        ? Colors.green
        : progressPercentage >= 80
            ? AppTheme.carolinaBlue
            : progressPercentage >= 50
                ? Colors.orange
                : Colors.red;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navyBlue.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: progressColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.track_changes_outlined,
              size: 20,
              color: progressColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Target Progress',
            style: TextStyle(
              color: AppTheme.navyBlue.withOpacity(0.6),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Stack(
            children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: progressColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Container(
                height: 8,
                width: (progressPercentage > 100 ? 100 : progressPercentage) *
                    0.01 *
                    MediaQuery.of(context).size.width *
                    0.35,
                decoration: BoxDecoration(
                  color: progressColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$progressPercentage',
                  style: TextStyle(
                    color: progressColor,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: '%',
                  style: TextStyle(
                    color: progressColor.withOpacity(0.6),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

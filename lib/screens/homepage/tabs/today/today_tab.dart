import 'package:carolina_calories/models/daily_log.dart';
import 'package:carolina_calories/screens/homepage/tabs/today/widgets/nutrition_summary.dart';
import 'package:carolina_calories/screens/homepage/tabs/today/widgets/food_log.dart';
import 'package:carolina_calories/services/user_service.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../config/app_theme.dart';

class TodayTab extends StatefulWidget {
  const TodayTab({super.key});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  late DateTime _selectedDate;
  DailyLog? _loadedLog;
  bool _isLoadingLog = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
  }

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  int get _daysAgo {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    return today.difference(selected).inDays;
  }

  Future<void> _loadLogForDate(DateTime date) async {
    if (!mounted) return;

    final foodLogService = context.read<FoodLogService>();
    final daysAgo = _daysAgo;

    // If within the weekly cache, use it directly
    if (daysAgo >= 0 && daysAgo < foodLogService.weeklyLogs.length) {
      setState(() {
        _loadedLog = foodLogService.weeklyLogs[daysAgo];
        _isLoadingLog = false;
      });
      return;
    }

    // Otherwise fetch from Firestore
    setState(() => _isLoadingLog = true);
    try {
      final log = await foodLogService.getLogForDate(date);
      if (mounted) {
        setState(() {
          _loadedLog = log;
          _isLoadingLog = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadedLog = DailyLog();
          _isLoadingLog = false;
        });
      }
    }
  }

  Future<void> _showDatePicker() async {
    final now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: now,
    );

    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
      _loadLogForDate(picked);
    }
  }

  String _getTitle() {
    if (_isToday) {
      return 'Today';
    }
    return DateFormat('EEEE, MMM d').format(_selectedDate);
  }

  @override
  Widget build(BuildContext context) {
    final userService = context.watch<UserService>();
    final foodLogService = context.watch<FoodLogService>();

    final nutritionTargets = userService.nutritionTargets;
    final isWeightGain = userService.isWeightGain;
    final weeklyLogs = foodLogService.weeklyLogs;

    // Determine which log to display
    DailyLog dailyLog;
    if (_isToday) {
      dailyLog = weeklyLogs.isNotEmpty ? weeklyLogs[0] : DailyLog();
    } else if (_daysAgo > 0 && _daysAgo < weeklyLogs.length) {
      dailyLog = weeklyLogs[_daysAgo];
    } else {
      dailyLog = _loadedLog ?? DailyLog();
    }

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await foodLogService.refresh();
          if (!_isToday) {
            await _loadLogForDate(_selectedDate);
          }
        },
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _getTitle(),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.navyBlue,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.calendar_month_outlined),
                      onPressed: _showDatePicker,
                      color: AppTheme.navyBlue,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isLoadingLog
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 24),
                              NutritionSummary(
                                dailyLog: dailyLog,
                                nutritionTargets: nutritionTargets,
                                isWeightGain: isWeightGain,
                              ),
                              const SizedBox(height: 24),
                              FoodLog(
                                nutritionTargets: nutritionTargets,
                                isWeightGain: isWeightGain,
                                dailyLog: dailyLog,
                                date: _selectedDate,
                                isToday: _isToday,
                                onLogUpdated: _isToday ? null : () => _loadLogForDate(_selectedDate),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

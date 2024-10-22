import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:carolina_calories/utils/void_methods/success_message.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/daily_log.dart';
import 'package:carolina_calories/models/food_entry.dart';

import '../../../config/app_theme.dart';

class FoodLog extends StatefulWidget {
  final Map<String, dynamic>? nutritionTargets;

  const FoodLog({super.key, required this.nutritionTargets});

  @override
  State<FoodLog> createState() => _FoodLogState();
}

class _FoodLogState extends State<FoodLog> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  DateTime _selectedDate = DateTime.now();
  DailyLog? _dailyLog;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDailyLog();
  }

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  Future<void> _loadDailyLog() async {
    setState(() => _isLoading = true);

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final logDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(dateStr)
          .get();

      setState(() {
        _dailyLog =
            logDoc.exists ? DailyLog.fromJson(logDoc.data()!) : DailyLog();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading daily log: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _removeEntry(FoodEntry entry) async {
    if (!_isToday || _dailyLog == null) return;

    try {
      // Create a new list without the removed entry
      final updatedEntries =
          _dailyLog!.entries.where((e) => e != entry).toList();

      // Update the daily log
      setState(() {
        _dailyLog!.entries = updatedEntries;
      });

      // Update Firestore
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(dateStr)
          .set(_dailyLog!.toJson());

      if (!mounted) return;
      showSuccessMessage('', context);
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('', context);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _loadDailyLog();
    }
  }

  Widget _buildNutrientIndicator(
      String label, double value, double maxValue, Color color) {
    final percentage = (value / maxValue * 100).clamp(0.0, double.infinity);
    final isOverLimit = value > maxValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${value.toStringAsFixed(1)}g',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isOverLimit ? Colors.red : null,
                  ),
                ),
                Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 10,
                    color: isOverLimit ? Colors.red : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 4),
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (value / maxValue).clamp(0.0, 1.0),
                backgroundColor: color.withOpacity(0.2),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOverLimit ? Colors.red : color,
                ),
                minHeight: 8,
              ),
            ),
            if (isOverLimit)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 2,
                  color: Colors.red,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDailySummaryCard() {
    final totalCals = _dailyLog?.totalCalories ?? 0;
    final targetCals =
        widget.nutritionTargets?['calories'].toDouble() ?? 2000.0;
    final caloriePercentage =
        (totalCals / targetCals * 100).clamp(0.0, double.infinity);
    final isOverCalories = totalCals > targetCals;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Summary',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('EEEE, MMMM d').format(_selectedDate),
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: () => _selectDate(context),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 120,
                  width: 120,
                  child: CircularProgressIndicator(
                    value: (totalCals / targetCals).clamp(0.0, 1.0),
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isOverCalories
                          ? Colors.red
                          : Theme.of(context).primaryColor,
                    ),
                    strokeWidth: 12,
                  ),
                ),
                Column(
                  children: [
                    Text(
                      totalCals.toStringAsFixed(0),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isOverCalories ? Colors.red : null,
                      ),
                    ),
                    Text(
                      '${caloriePercentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 14,
                        color: isOverCalories ? Colors.red : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildNutrientIndicator(
                    'Protein',
                    _dailyLog?.totalProtein ?? 0,
                    widget.nutritionTargets?['macros']?['protein'].toDouble() ??
                        50,
                    AppTheme.protein,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildNutrientIndicator(
                    'Carbs',
                    _dailyLog?.totalCarbs ?? 0,
                    widget.nutritionTargets?['macros']?['carbs'].toDouble() ??
                        250,
                    AppTheme.carbs,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildNutrientIndicator(
                    'Fat',
                    _dailyLog?.totalFat ?? 0,
                    widget.nutritionTargets?['macros']?['fat'].toDouble() ?? 70,
                    AppTheme.fats,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodEntryCard(FoodEntry entry) {
    final cardContent = Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        shape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              '${entry.calories.toStringAsFixed(0)}\ncal',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ),
        ),
        title: Text(
          entry.foodItem,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(),
              const SizedBox(height: 12),
              // Macronutrients Section
              Text(
                'Macronutrients',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildMacroIndicator(
                      'Protein',
                      entry.protein,
                      widget.nutritionTargets?['macros']?['protein']
                              .toDouble() ??
                          50,
                      AppTheme.protein,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMacroIndicator(
                      'Carbs',
                      entry.carbs,
                      widget.nutritionTargets?['macros']?['carbs'].toDouble() ??
                          250,
                      AppTheme.carbs,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMacroIndicator(
                      'Fat',
                      entry.fat,
                      widget.nutritionTargets?['macros']?['fat'].toDouble() ??
                          70,
                      AppTheme.fats,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Sub-macros Section
              Text(
                'Dietary Components',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildNutrientDetail(
                      'Cholesterol',
                      entry.cholesterol,
                      widget.nutritionTargets?['macros']['cholesterol']
                              ?.toDouble() ??
                          300,
                      'mg',
                      Icons.monitor_heart_outlined,
                      Colors.red[400]!,
                    ),
                  ),
                  Expanded(
                    child: _buildNutrientDetail(
                      'Fiber',
                      entry.fiber,
                      widget.nutritionTargets?['macros']['fiber']?.toDouble() ??
                          25,
                      'g',
                      Icons.grass_outlined,
                      Colors.green,
                    ),
                  ),
                  Expanded(
                    child: _buildNutrientDetail(
                      'Sugar',
                      entry.sugar,
                      widget.nutritionTargets?['macros']['sugar']?.toDouble() ??
                          25,
                      'g',
                      Icons.cookie_outlined,
                      Colors.pink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Minerals Section
              Text(
                'Minerals & Vitamins',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildNutrientDetail(
                      'Calcium',
                      entry.calcium,
                      widget.nutritionTargets?['micros']['calcium']
                              ?.toDouble() ??
                          1000,
                      'mg',
                      Icons.bubble_chart_outlined,
                      Colors.blue[300]!,
                    ),
                  ),
                  Expanded(
                    child: _buildNutrientDetail(
                      'Iron',
                      entry.iron,
                      widget.nutritionTargets?['micros']['iron']?.toDouble() ??
                          18,
                      'mg',
                      Icons.fitness_center_outlined,
                      Colors.brown,
                    ),
                  ),
                  Expanded(
                    child: _buildNutrientDetail(
                      'Potassium',
                      entry.potassium,
                      widget.nutritionTargets?['micros']['potassium']
                              ?.toDouble() ??
                          3500,
                      'mg',
                      Icons.bolt_outlined,
                      Colors.purple,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildNutrientDetail(
                      'Vitamin D',
                      entry.vitaminD,
                      widget.nutritionTargets?['micros']['vitaminD']
                              ?.toDouble() ??
                          20,
                      'mcg',
                      Icons.wb_sunny_outlined,
                      Colors.orange,
                    ),
                  ),
                  Expanded(
                    child: _buildNutrientDetail(
                      'Sodium',
                      entry.sodium,
                      widget.nutritionTargets?['micros']['sodium']
                              ?.toDouble() ??
                          2300,
                      'mg',
                      Icons.water_drop_outlined,
                      Colors.blue,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    if (_isToday) {
      return Dismissible(
        key: Key(entry.hashCode.toString()),
        background: Container(
          decoration: BoxDecoration(
            color: Colors.red[400],
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 16.0),
          child: const Icon(
            Icons.delete_outline,
            color: Colors.white,
          ),
        ),
        direction: DismissDirection.endToStart,
        confirmDismiss: (direction) async {
          return await showDialog(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: const Text('Confirm Delete'),
                content:
                    const Text('Are you sure you want to remove this entry?'),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('CANCEL'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('DELETE'),
                  ),
                ],
              );
            },
          );
        },
        onDismissed: (direction) => _removeEntry(entry),
        child: cardContent,
      );
    }

    return cardContent;
  }

  Widget _buildMacroIndicator(
      String label, double value, double maxValue, Color color) {
    final percentage = (value / maxValue * 100).clamp(0.0, double.infinity);
    final isOverLimit = value > maxValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (value / maxValue).clamp(0.0, 1.0),
                backgroundColor: color.withOpacity(0.2),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOverLimit ? Colors.red : color,
                ),
                minHeight: 8,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${value.toStringAsFixed(1)}g',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isOverLimit ? Colors.red : null,
              ),
            ),
            Text(
              '${percentage.toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 10,
                color: isOverLimit ? Colors.red : Colors.grey[600],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNutrientDetail(String label, double value, double target,
      String unit, IconData icon, Color color) {
    final percentage = (value / target * 100).clamp(0.0, double.infinity);
    final isOverLimit = value > target;

    return Column(
      children: [
        Icon(
          icon,
          color: isOverLimit ? Colors.red : color,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${value.toStringAsFixed(1)}$unit',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isOverLimit ? Colors.red : null,
          ),
        ),
        Text(
          '${percentage.toStringAsFixed(0)}%',
          style: TextStyle(
            fontSize: 10,
            color: isOverLimit ? Colors.red : Colors.grey[600],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Food Log',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Theme.of(context).primaryColor,
                    Theme.of(context).scaffoldBackgroundColor,
                  ],
                  stops: const [0.0, 0.2],
                ),
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: _buildDailySummaryCard(),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 8.0,
                        ),
                        child: Text(
                          'Food Entries',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                      ),
                      if (_dailyLog?.entries.isEmpty ?? true)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.no_food_outlined,
                                  size: 48,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No food entries found',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _dailyLog?.entries.length ?? 0,
                          padding: const EdgeInsets.all(16),
                          itemBuilder: (context, index) {
                            return _buildFoodEntryCard(
                                _dailyLog!.entries[index]);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

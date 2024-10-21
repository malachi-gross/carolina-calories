import 'package:carolina_calories/menu.dart';
import 'package:flutter/material.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/models/daily_log.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  DailyLog dailyLog = DailyLog();
  Map<String, dynamic> _userProfile = {};
  List<Map<String, dynamic>> _weeklyData = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      // Load user profile
      final userDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();

      if (userDoc.exists) {
        setState(() {
          _userProfile = userDoc.data()!;
        });
      }

      // Load today's log
      await _loadTodayLog();

      // Load weekly data
      await _loadWeeklyData();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading user data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadTodayLog() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final logDoc = await _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('logs')
        .doc(today)
        .get();

    if (logDoc.exists) {
      final data = logDoc.data()!;
      setState(() {
        dailyLog = DailyLog.fromJson(data);
      });
    }
  }

  Future<void> _loadWeeklyData() async {
    final now = DateTime.now();
    final weeklyLogs = [];

    // Get logs for the past 7 days
    for (var i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(date);

      final logDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(dateStr)
          .get();

      if (logDoc.exists) {
        weeklyLogs.add({
          'date': dateStr,
          'calories': logDoc.data()!['totalCalories'] ?? 0,
        });
      } else {
        weeklyLogs.add({
          'date': dateStr,
          'calories': 0,
        });
      }
    }

    setState(() {
      _weeklyData = List<Map<String, dynamic>>.from(weeklyLogs);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCombinedMacroProgress(context),
                  const SizedBox(height: 24),
                  _buildWeeklyChart(),
                  const SizedBox(height: 24),
                  _buildDailyIntakeList(),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToMenuPage(context),
        backgroundColor: const Color(0xFF4B9CD3),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120.0,
      floating: false,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          'Welcome, ${_userProfile['name'] ?? 'User'}',
          style: const TextStyle(
            fontSize: 24,
            color: Colors.white,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF4B9CD3),
          ),
        ),
      ),
    );
  }

  Widget _buildCombinedMacroProgress(BuildContext context) {
    final targetCalories = _userProfile['targetCalories'] ?? 2000;
    final macros = _userProfile['macros'] ??
        {
          'protein': 150,
          'carbs': 250,
          'fat': 65,
        };

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Daily Nutrition Summary',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCircularProgress('Calories', dailyLog.totalCalories,
                    targetCalories.toDouble(), Colors.orange),
                _buildCircularProgress('Protein', dailyLog.totalProtein,
                    macros['protein'].toDouble(), Colors.red),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCircularProgress('Carbs', dailyLog.totalCarbs,
                    macros['carbs'].toDouble(), Colors.green),
                _buildCircularProgress('Fat', dailyLog.totalFat,
                    macros['fat'].toDouble(), Colors.blue),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularProgress(
      String label, double value, double goal, Color color) {
    double percent = (value / goal).clamp(0.0, 1.0);
    return Column(
      children: [
        CircularPercentIndicator(
          radius: 60.0,
          lineWidth: 10.0,
          percent: percent,
          center: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value.toStringAsFixed(0),
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Text(
                '/${goal.toStringAsFixed(0)}',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
          progressColor: color,
          backgroundColor: color.withOpacity(0.2),
          circularStrokeCap: CircularStrokeCap.round,
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildWeeklyChart() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Calorie Intake',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value >= 0 && value < _weeklyData.length) {
                            return Text(
                              DateFormat('E').format(
                                DateFormat('yyyy-MM-dd')
                                    .parse(_weeklyData[value.toInt()]['date']),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: 6,
                  minY: 0,
                  maxY: (_userProfile['targetCalories'] ?? 2000) * 1.2,
                  lineBarsData: [
                    LineChartBarData(
                      spots: _weeklyData
                          .asMap()
                          .entries
                          .map((entry) => FlSpot(
                                entry.key.toDouble(),
                                entry.value['calories'].toDouble(),
                              ))
                          .toList(),
                      isCurved: true,
                      color: const Color(0xFF4B9CD3),
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: const Color(0xFF4B9CD3).withOpacity(0.2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyIntakeList() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Today\'s Food Intake',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: dailyLog.entries.length,
              itemBuilder: (context, index) {
                final entry = dailyLog.entries[index];
                return Dismissible(
                  key: Key(entry.foodItem + index.toString()),
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  direction: DismissDirection.endToStart,
                  onDismissed: (direction) {
                    _removeEntry(index);
                  },
                  child: ListTile(
                    title: Text(entry.foodItem),
                    subtitle: Text(
                      '${entry.calories} cal, ${entry.protein}g protein, ${entry.carbs}g carbs, ${entry.fat}g fat',
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _navigateToMenuPage(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MenuPage()),
    );

    if (result != null && result is FoodEntry) {
      setState(() {
        dailyLog.addEntry(result);
      });

      // Save updated log to Firebase
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(today)
          .set(dailyLog.toJson());

      // Reload weekly data to update the chart
      await _loadWeeklyData();
    }
  }

  Future<void> _removeEntry(int index) async {
    setState(() {
      dailyLog.removeEntry(index);
    });

    // Save updated log to Firebase
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('logs')
        .doc(today)
        .set(dailyLog.toJson());

    // Reload weekly data to update the chart
    await _loadWeeklyData();
  }
}

import 'package:carolina_calories/screens/homepage/components/favorites_page.dart';
import 'package:carolina_calories/screens/homepage/components/food_log.dart';
import 'package:carolina_calories/screens/homepage/components/health_insights.dart';
import 'package:carolina_calories/screens/homepage/components/nutrition/nutrition_summary.dart';
import 'package:carolina_calories/screens/homepage/components/weekly_summary.dart';
import 'package:carolina_calories/models/daily_log.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../meal_finder/selection_page.dart';
import 'components/welcome_header.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Map<String, dynamic>? _nutritionTargets;
  final List<DailyLog> _weeklyLogs = [];
  bool _isLoading = true;
  bool _isWeightGain = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();
      final goal = userDoc.data()?['goal'];
      setState(() {
        _nutritionTargets = userDoc.data()?['nutritionTargets'];
        _isWeightGain = goal == 'Gain Weight';
      });

      final now = DateTime.now();
      for (int i = 0; i < 7; i++) {
        final date = now.subtract(Duration(days: i));
        final dateStr = DateFormat('yyyy-MM-dd').format(date);

        final logDoc = await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('logs')
            .doc(dateStr)
            .get();

        if (logDoc.exists) {
          _weeklyLogs.add(DailyLog.fromJson(logDoc.data()!));
        }
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  Future<void> _navigateToMenuPage(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectionPage(
          nutritionTargets: _nutritionTargets,
        ),
      ),
    );

    if (result != null && result is FoodEntry) {
      setState(() {
        if (_weeklyLogs.isEmpty) {
          _weeklyLogs.add(DailyLog());
        }
        _weeklyLogs[0].addEntry(result);
      });

      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(today)
          .set(_weeklyLogs[0].toJson());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: const Text('Carolina Calories'),
        backgroundColor: const Color(0xFF4B9CD3),
        leading: IconButton(
          icon: const Icon(Icons.history),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => FoodLog(
                  nutritionTargets: _nutritionTargets,
                ),
              ),
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FavoritesPage(
                    nutritionTargets: _nutritionTargets,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _navigateToMenuPage(context),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const WelcomeHeader(),
                    const SizedBox(height: 24),
                    NutritionSummary(
                      dailyLog:
                          _weeklyLogs.isNotEmpty ? _weeklyLogs[0] : DailyLog(),
                      nutritionTargets: _nutritionTargets,
                      isWeightGain: _isWeightGain,
                    ),
                    const SizedBox(height: 24),
                    WeeklySummary(weeklyLogs: _weeklyLogs),
                    const SizedBox(height: 24),
                    HealthInsights(
                      weeklyLogs: _weeklyLogs,
                      nutritionTargets: _nutritionTargets,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

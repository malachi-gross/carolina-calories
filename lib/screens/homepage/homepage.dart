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
import 'dart:async';

import '../meal_finder/selection_page.dart';
import 'components/meal_planner.dart';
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
  StreamSubscription<DocumentSnapshot>? _todayLogSubscription;
  StreamSubscription<DocumentSnapshot>? _userSubscription;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _todayLogSubscription?.cancel();
    _userSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      // Load historical logs (last 6 days)
      final now = DateTime.now();
      for (int i = 1; i < 7; i++) {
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
        } else {
          _weeklyLogs.add(DailyLog());
        }
      }

      // Set up real-time listener for today's log
      final today = DateFormat('yyyy-MM-dd').format(now);
      _todayLogSubscription = _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(today)
          .snapshots()
          .listen((snapshot) {
        setState(() {
          // Update today's log in the weekly logs list
          if (_weeklyLogs.length == 6) {
            _weeklyLogs.insert(
                0,
                snapshot.exists
                    ? DailyLog.fromJson(snapshot.data()!)
                    : DailyLog());
          } else if (_weeklyLogs.isNotEmpty) {
            _weeklyLogs[0] = snapshot.exists
                ? DailyLog.fromJson(snapshot.data()!)
                : DailyLog();
          } else {
            _weeklyLogs.add(snapshot.exists
                ? DailyLog.fromJson(snapshot.data()!)
                : DailyLog());
          }
          _isLoading = false;
        });
      });

      // Set up real-time listener for user data
      _userSubscription = _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .snapshots()
          .listen((snapshot) {
        setState(() {
          _nutritionTargets = snapshot.data()?['nutritionTargets'];
          _isWeightGain = snapshot.data()?['goal'] == 'Gain Weight';
        });
      });
    } catch (e) {
      debugPrint('Error loading user data: $e');
      setState(() => _isLoading = false);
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
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

      // Get the current log or create a new one
      DailyLog todayLog;
      if (_weeklyLogs.isNotEmpty) {
        todayLog = _weeklyLogs[0];
      } else {
        todayLog = DailyLog();
        _weeklyLogs.insert(0, todayLog);
      }

      // Add the entry
      todayLog.addEntry(result);

      // Update Firestore - the snapshot listener will automatically update the UI
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(today)
          .set(todayLog.toJson());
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
            icon: const Icon(Icons.calendar_month),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MealPlanner(),
                ),
              );
            },
          ),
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
                    WeeklySummary(
                      weeklyLogs: _weeklyLogs,
                      nutritionTargets: _nutritionTargets,
                    ),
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

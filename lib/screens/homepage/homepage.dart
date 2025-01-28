import 'package:carolina_calories/screens/homepage/components/health_insights.dart';
import 'package:carolina_calories/screens/homepage/components/menu_drawer.dart';
import 'package:carolina_calories/screens/homepage/components/nutrition/nutrition_summary.dart';
import 'package:carolina_calories/models/daily_log.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/screens/homepage/components/nutrition_trends.dart';
import 'package:carolina_calories/screens/homepage/components/weight_tracker.dart';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'dart:async';

import '../../config/app_theme.dart';
import 'components/welcome_header.dart';

class Homepage extends StatefulWidget {
  final Map<String, dynamic>? navigationArgs;

  const Homepage({
    super.key,
    this.navigationArgs,
  });

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Map<String, dynamic>? _nutritionTargets;
  final List<DailyLog> _weeklyLogs = [];
  final List<DailyLog> _monthlyLogs = [];
  bool _isLoading = true;
  bool _isLoadingMonthly = true;
  bool _isWeightGain = false;
  StreamSubscription<DocumentSnapshot>? _todayLogSubscription;
  StreamSubscription<DocumentSnapshot>? _userSubscription;

  @override
  void initState() {
    super.initState();
    _loadUserData();

    if (widget.navigationArgs != null) {
      Future.microtask(() {
        _handleNavigationArgs(widget.navigationArgs!);
      });
    }
  }

  Future<void> _loadUserData() async {
    try {
      // Load weekly logs first
      await _loadWeeklyLogs();

      // Then load monthly logs in the background
      _loadMonthlyLogs();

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
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadWeeklyLogs() async {
    final now = DateTime.now();

    // Load the last 6 days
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
  }

  Future<void> _loadMonthlyLogs() async {
    final now = DateTime.now();

    if (!mounted) return;

    for (int i = 7; i < 30; i++) {
      if (!mounted) return;

      final date = now.subtract(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(date);

      final logDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(dateStr)
          .get();

      if (logDoc.exists) {
        _monthlyLogs.add(DailyLog.fromJson(logDoc.data()!));
      } else {
        _monthlyLogs.add(DailyLog());
      }
    }

    if (!mounted) return;

    _monthlyLogs.insertAll(0, _weeklyLogs);

    setState(() {
      _isLoadingMonthly = false;
    });
  }

  Future<void> _handleNavigationArgs(Map<String, dynamic> args) async {
    if (args.containsKey('foodEntries')) {
      for (final entry in args['foodEntries'] as List<FoodEntry>) {
        await _handleFoodEntryFromMenu(entry);
      }

      if (args['showMenuReturn'] == true &&
          args['lastMenuParams'] != null &&
          mounted) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _showReturnToMenuDialog(args['lastMenuParams']);
          }
        });
      }
    }
  }

  void _showReturnToMenuDialog(Map<String, dynamic> menuParams) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Expanded(
              child: Text(
                'Return to menu to add more items?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('Dismiss'),
            ),
            ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                _returnToLastMenu(menuParams);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.navyBlue,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: const Text('Return'),
            ),
          ],
        ),
        backgroundColor: AppTheme.navyBlue,
        duration: const Duration(seconds: 4),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        margin: const EdgeInsets.all(16),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        dismissDirection: DismissDirection.horizontal,
        elevation: 6,
      ),
    );
  }

  void _returnToLastMenu(Map<String, dynamic> menuParams) {
    if (menuParams.containsKey('urlIdentifier')) {
      context.pushReplacement('/carolina-menu', extra: menuParams);
    } else if (menuParams.containsKey('menuModel')) {
      context.pushReplacement('/external-menu', extra: menuParams);
    }
  }

  Future<void> _handleFoodEntryFromMenu(FoodEntry entry) async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    try {
      // Get the current log document
      final logRef = _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(today);

      final logDoc = await logRef.get();

      // Create or update the log
      DailyLog todayLog;
      if (logDoc.exists) {
        todayLog = DailyLog.fromJson(logDoc.data()!);
      } else {
        todayLog = DailyLog();
      }

      // Add the entry
      todayLog.addEntry(entry);

      // Update Firestore
      await logRef.set(todayLog.toJson());

      // The stream listener will automatically update the UI
    } catch (e) {
      // You might want to show an error message to the user here
      if (!mounted) return;
      showErrorMessage('', context);
    }
  }

  @override
  void dispose() {
    _todayLogSubscription?.cancel();
    _userSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: const Text('Carolina Calories'),
        backgroundColor: AppTheme.carolinaBlue,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              context.push('/select-area', extra: _nutritionTargets);
            },
          ),
        ],
      ),
      drawer: MenuDrawer(
        nutritionTargets: _nutritionTargets,
        isWeightGain: _isWeightGain,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                setState(() {});
              },
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const WelcomeHeader(),
                        const SizedBox(height: 24),
                        NutritionSummary(
                          dailyLog: _weeklyLogs.isNotEmpty
                              ? _weeklyLogs[0]
                              : DailyLog(),
                          nutritionTargets: _nutritionTargets,
                          isWeightGain: _isWeightGain,
                        ),
                        const SizedBox(height: 24),
                        NutritionTrends(
                          weeklyLogs: _weeklyLogs,
                          monthlyLogs: _monthlyLogs,
                          nutritionTargets: _nutritionTargets,
                          isLoadingMonthly: _isLoadingMonthly,
                        ),
                        const SizedBox(height: 24),
                        WeightTracker(
                          isWeightGain: _isWeightGain,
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
              ),
            ),
    );
  }
}

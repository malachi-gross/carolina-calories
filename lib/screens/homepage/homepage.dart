import 'package:carolina_calories/screens/homepage/components/health_insights.dart';
import 'package:carolina_calories/screens/homepage/components/nutrition/nutrition_summary.dart';
import 'package:carolina_calories/screens/homepage/components/weekly_summary.dart';
import 'package:carolina_calories/models/daily_log.dart';
import 'package:carolina_calories/models/food_entry.dart';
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
  final ScrollController _scrollController = ScrollController();

  Map<String, dynamic>? _nutritionTargets;
  final List<DailyLog> _weeklyLogs = [];
  bool _isLoading = true;
  bool _isWeightGain = false;
  bool _isQuickNavOpen = false;
  StreamSubscription<DocumentSnapshot>? _todayLogSubscription;
  StreamSubscription<DocumentSnapshot>? _userSubscription;

  // Add keys for each section
  final GlobalKey _nutritionKey = GlobalKey();
  final GlobalKey _weeklyKey = GlobalKey();
  final GlobalKey _weightKey = GlobalKey();
  final GlobalKey _insightsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Reset scroll position when returning to homepage
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
    _loadUserData();

    if (widget.navigationArgs != null) {
      Future.microtask(() {
        _handleNavigationArgs(widget.navigationArgs!);
      });
    }
  }

  // Add scroll to section method
  void _scrollToSection(GlobalKey key) {
    final RenderObject? renderObject = key.currentContext?.findRenderObject();
    if (renderObject is RenderBox) {
      final position = renderObject.localToGlobal(Offset.zero);
      final offset =
          position.dy - MediaQuery.of(context).padding.top - kToolbarHeight;

      _scrollController.animateTo(
        offset.clamp(0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
    setState(() => _isQuickNavOpen = false);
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
    if (menuParams.containsKey('menuUrl')) {
      context.pushReplacement('/carolina-menu', extra: menuParams);
    } else if (menuParams.containsKey('menuModel')) {
      context.pushReplacement('/external-menu', extra: menuParams);
    }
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
      setState(() => _isLoading = false);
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reset scroll position when returning to homepage
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _todayLogSubscription?.cancel();
    _userSubscription?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: const Text('Carolina Calories'),
        backgroundColor: AppTheme.carolinaBlue,
        leading: IconButton(
          icon: const Icon(Icons.history),
          onPressed: () {
            context.push('/food-log', extra: _nutritionTargets);
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite),
            onPressed: () {
              context.push('/favorites-page', extra: _nutritionTargets);
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              context.push('/select-area', extra: _nutritionTargets);
            },
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_isQuickNavOpen) ...[
            _buildQuickNavButton(
              'Nutrition',
              Icons.restaurant,
              () => _scrollToSection(_nutritionKey),
            ),
            const SizedBox(height: 8),
            _buildQuickNavButton(
              'Weekly',
              Icons.calendar_today,
              () => _scrollToSection(_weeklyKey),
            ),
            const SizedBox(height: 8),
            _buildQuickNavButton(
              'Weight',
              Icons.monitor_weight,
              () => _scrollToSection(_weightKey),
            ),
            const SizedBox(height: 8),
            _buildQuickNavButton(
              'Insights',
              Icons.insights,
              () => _scrollToSection(_insightsKey),
            ),
            const SizedBox(height: 16),
          ],
          FloatingActionButton(
            onPressed: () {
              setState(() => _isQuickNavOpen = !_isQuickNavOpen);
            },
            backgroundColor: AppTheme.navyBlue,
            child: Icon(
              _isQuickNavOpen ? Icons.close : Icons.navigation,
              color: Colors.white,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : GestureDetector(
              onTap: () => setState(() => _isQuickNavOpen = false),
              child: SingleChildScrollView(
                controller: _scrollController,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WelcomeHeader(),
                      const SizedBox(height: 24),
                      NutritionSummary(
                        key: _nutritionKey,
                        dailyLog: _weeklyLogs.isNotEmpty
                            ? _weeklyLogs[0]
                            : DailyLog(),
                        nutritionTargets: _nutritionTargets,
                        isWeightGain: _isWeightGain,
                      ),
                      const SizedBox(height: 24),
                      WeeklySummary(
                        key: _weeklyKey,
                        weeklyLogs: _weeklyLogs,
                        nutritionTargets: _nutritionTargets,
                      ),
                      const SizedBox(height: 24),
                      WeightTracker(
                        key: _weightKey,
                        isWeightGain: _isWeightGain,
                      ),
                      const SizedBox(height: 24),
                      HealthInsights(
                        key: _insightsKey,
                        weeklyLogs: _weeklyLogs,
                        nutritionTargets: _nutritionTargets,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildQuickNavButton(
      String label, IconData icon, VoidCallback onPressed) {
    return SizedBox(
      height: 40,
      width: 120,
      child: FloatingActionButton.extended(
        heroTag: label, // Unique tag for each FAB
        onPressed: onPressed,
        backgroundColor: AppTheme.navyBlue,
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

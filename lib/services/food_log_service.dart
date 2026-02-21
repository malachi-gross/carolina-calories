import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/daily_log.dart';
import 'package:carolina_calories/models/food_entry.dart';

/// Service that manages food logging with real-time updates.
/// Consolidates food logging from food_log_page.dart and homepage.dart.
class FoodLogService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  StreamSubscription<DocumentSnapshot>? _todayLogSubscription;

  // Today's log with real-time updates
  DailyLog _todayLog = DailyLog();

  // Historical logs for trends
  final List<DailyLog> _weeklyLogs = [];
  final List<DailyLog> _monthlyLogs = [];

  bool _isLoading = true;
  bool _isLoadingMonthly = true;
  bool _isInitialized = false;

  // Optimistic lock to prevent listener from overwriting pending writes
  int _pendingWrites = 0;

  // Getters
  DailyLog get todayLog => _todayLog;
  List<DailyLog> get weeklyLogs => _weeklyLogs;
  List<DailyLog> get monthlyLogs => _monthlyLogs;
  bool get isLoading => _isLoading;
  bool get isLoadingMonthly => _isLoadingMonthly;
  bool get isInitialized => _isInitialized;

  String? get currentUserId => _auth.currentUser?.uid;

  /// Initialize the service and start listening to today's log
  Future<void> initialize() async {
    if (_isInitialized) return;
    if (_auth.currentUser == null) return;

    try {
      // Load weekly logs first
      await _loadWeeklyLogs();

      // Then load monthly logs in background
      _loadMonthlyLogs();

      _isInitialized = true;
    } catch (e) {
      debugPrint('Error initializing FoodLogService: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadWeeklyLogs() async {
    final now = DateTime.now();
    _weeklyLogs.clear();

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
    _todayLogSubscription?.cancel();
    _todayLogSubscription = _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('logs')
        .doc(today)
        .snapshots()
        .listen((snapshot) {
      // Skip update if we have pending writes to avoid race conditions
      if (_pendingWrites > 0) return;

      _todayLog = snapshot.exists
          ? DailyLog.fromJson(snapshot.data()!)
          : DailyLog();

      // Keep weekly logs in sync - today is at index 0
      if (_weeklyLogs.length == 6) {
        _weeklyLogs.insert(0, _todayLog);
      } else if (_weeklyLogs.isNotEmpty) {
        _weeklyLogs[0] = _todayLog;
      } else {
        _weeklyLogs.add(_todayLog);
      }

      _isLoading = false;
      notifyListeners();
    }, onError: (e) {
      debugPrint('Error listening to today\'s log: $e');
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> _loadMonthlyLogs() async {
    final now = DateTime.now();
    _monthlyLogs.clear();

    for (int i = 7; i < 30; i++) {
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

    // Insert weekly logs at the beginning
    _monthlyLogs.insertAll(0, _weeklyLogs);

    _isLoadingMonthly = false;
    notifyListeners();
  }

  /// Get log for a specific date
  Future<DailyLog> getLogForDate(DateTime date) async {
    if (_auth.currentUser == null) return DailyLog();

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      final logDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(dateStr)
          .get();

      return logDoc.exists ? DailyLog.fromJson(logDoc.data()!) : DailyLog();
    } catch (e) {
      debugPrint('Error loading daily log: $e');
      return DailyLog();
    }
  }

  /// Add a food entry to today's log
  Future<void> addEntry(FoodEntry entry) async {
    if (_auth.currentUser == null) return;

    _pendingWrites++;
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final logRef = _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(today);

      // Use local copy for optimistic update
      _todayLog.addEntry(entry);
      notifyListeners();

      // Update Firestore
      await logRef.set(_todayLog.toJson());
    } catch (e) {
      debugPrint('Error adding entry: $e');
      // Revert on error by reloading
      _loadWeeklyLogs();
      rethrow;
    } finally {
      _pendingWrites--;
    }
  }

  /// Quick add - increase multiplier by 0.5
  Future<void> quickAdd(FoodEntry entry) async {
    if (_auth.currentUser == null) return;

    _pendingWrites++;
    try {
      _todayLog.increaseMultiplier(entry);
      notifyListeners();

      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(today)
          .set(_todayLog.toJson());
    } catch (e) {
      debugPrint('Error quick adding: $e');
      rethrow;
    } finally {
      _pendingWrites--;
    }
  }

  /// Remove entry - decrease multiplier by 0.5
  Future<void> removeEntry(FoodEntry entry) async {
    if (_auth.currentUser == null) return;

    _pendingWrites++;
    try {
      _todayLog.decreaseMultiplier(entry);
      notifyListeners();

      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(today)
          .set(_todayLog.toJson());
    } catch (e) {
      debugPrint('Error removing entry: $e');
      rethrow;
    } finally {
      _pendingWrites--;
    }
  }

  /// Delete entry completely
  Future<void> deleteEntry(FoodEntry entry) async {
    if (_auth.currentUser == null) return;

    _pendingWrites++;
    try {
      int index = _todayLog.entries.indexOf(entry);
      if (index != -1) {
        _todayLog.removeEntry(index);
        notifyListeners();

        final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('logs')
            .doc(today)
            .set(_todayLog.toJson());
      }
    } catch (e) {
      debugPrint('Error deleting entry: $e');
      rethrow;
    } finally {
      _pendingWrites--;
    }
  }

  /// Refresh all data
  Future<void> refresh() async {
    _isLoading = true;
    _isLoadingMonthly = true;
    notifyListeners();

    await _loadWeeklyLogs();
    _loadMonthlyLogs();
  }

  @override
  void dispose() {
    _todayLogSubscription?.cancel();
    super.dispose();
  }
}

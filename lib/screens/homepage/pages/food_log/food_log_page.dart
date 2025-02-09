import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/daily_log.dart';
import '../../../../models/food_entry.dart';
import '../../../../utils/void_methods/error_message.dart';
import 'widgets/daily_summary.dart';
import 'widgets/entry_card.dart';
import 'widgets/empty_food_log.dart';

class FoodLog extends StatefulWidget {
  final Map<String, dynamic>? nutritionTargets;
  final bool isWeightGain;

  const FoodLog({
    super.key,
    required this.nutritionTargets,
    required this.isWeightGain,
  });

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

  Future<void> _quickAdd(FoodEntry entry) async {
    if (!_isToday || _dailyLog == null) return;

    try {
      // Add to daily log
      setState(() {
        _dailyLog!.increaseMultiplier(entry);
      });

      // Update Firestore
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(dateStr)
          .set(_dailyLog!.toJson());
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('Failed to add item', context);
    }
  }

  Future<void> _removeEntry(FoodEntry entry) async {
    if (!_isToday || _dailyLog == null) return;

    try {
      setState(() {
        _dailyLog!.decreaseMultiplier(entry);
      });

      // Update Firestore
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(dateStr)
          .set(_dailyLog!.toJson());
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('Failed to remove item', context);
    }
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
                        child: DailySummary(
                          dailyLog: _dailyLog,
                          selectedDate: _selectedDate,
                          nutritionTargets: widget.nutritionTargets,
                          isWeightGain: widget.isWeightGain,
                          onDateSelect: () => _selectDate(context),
                        ),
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
                        const EmptyFoodLog()
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _dailyLog!.entries.length,
                          padding: const EdgeInsets.all(16),
                          itemBuilder: (context, index) {
                            return EntryCard(
                              entry: _dailyLog!.entries[index],
                              nutritionTargets: widget.nutritionTargets,
                              isToday: _isToday,
                              onRemove: _removeEntry,
                              onAdd: _quickAdd,
                            );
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

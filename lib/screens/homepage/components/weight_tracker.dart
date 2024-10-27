import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:carolina_calories/utils/void_methods/success_message.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../../config/app_theme.dart';

// Time range option model
class TimeRangeOption {
  final String label;
  final String value;

  TimeRangeOption({required this.label, required this.value});
}

class WeightTracker extends StatefulWidget {
  final bool isWeightGain;

  const WeightTracker({
    super.key,
    required this.isWeightGain,
  });

  @override
  State<WeightTracker> createState() => _WeightTrackerState();
}

class _WeightTrackerState extends State<WeightTracker> {
  final TextEditingController _weightController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<WeightEntry> _weightEntries = [];
  String _selectedTimeRange = '30';
  bool _isLoading = true;

  // Updated time range options to include All Time
  final List<TimeRangeOption> _timeRangeOptions = [
    TimeRangeOption(label: '7D', value: '7'),
    TimeRangeOption(label: '30D', value: '30'),
    TimeRangeOption(label: '90D', value: '90'),
    TimeRangeOption(label: 'All', value: 'all'),
  ];

  @override
  void initState() {
    super.initState();
    _loadWeightData();
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _loadWeightData() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('weight_logs')
          .orderBy('date', descending: true)
          .get();

      setState(() {
        _weightEntries = snapshot.docs
            .map((doc) => WeightEntry.fromJson(doc.data(), doc.id))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  String _getDocumentIdForDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  Future<void> _addWeightEntry() async {
    if (_weightController.text.isEmpty) return;

    final weight = double.tryParse(_weightController.text);
    if (weight == null) return;

    final now = DateTime.now();
    final docId = _getDocumentIdForDate(now);

    try {
      final docRef = _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('weight_logs')
          .doc(docId);

      final entry = WeightEntry(
        id: docId,
        weight: weight,
        date: DateTime(now.year, now.month, now.day),
      );

      await docRef.set(entry.toJson(), SetOptions(merge: true));

      _weightController.clear();
      await _loadWeightData();

      if (!mounted) return;
      showSuccessMessage('weight-logged', context);
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('weight-entry-failed', context);
    }
  }

  String _getWeightTrend() {
    if (_weightEntries.length < 2) return 'N/A';

    final recentEntries = _weightEntries.take(5).toList();
    final firstWeight = recentEntries.last.weight;
    final lastWeight = recentEntries.first.weight;

    final difference = lastWeight - firstWeight;
    if (difference.abs() < 0.5) return 'Maintaining';
    return difference > 0 ? 'Trending Up' : 'Trending Down';
  }

  // Updated filtering logic to handle "all" option
  List<WeightEntry> _getFilteredEntries() {
    if (_selectedTimeRange == 'all') {
      return _weightEntries.reversed.toList();
    }

    final cutoffDate = DateTime.now().subtract(
      Duration(days: int.parse(_selectedTimeRange)),
    );
    return _weightEntries
        .where((entry) => entry.date.isAfter(cutoffDate))
        .toList()
        .reversed
        .toList();
  }

  Color _getTrendColor(String trend) {
    switch (trend) {
      case 'Trending Up':
        return widget.isWeightGain ? Colors.green : Colors.red;
      case 'Trending Down':
        return widget.isWeightGain ? Colors.red : Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _getTrendIcon(String trend) {
    switch (trend) {
      case 'Trending Up':
        return Icons.trending_up_rounded;
      case 'Trending Down':
        return Icons.trending_down_rounded;
      default:
        return Icons.trending_flat_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredEntries = _getFilteredEntries();
    final trend = _getWeightTrend();
    final latestWeight =
        _weightEntries.isNotEmpty ? _weightEntries.first.weight : null;
    final trendColor = _getTrendColor(trend);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Section with Gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).primaryColor.withOpacity(0.8),
                    Theme.of(context).primaryColor,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Weight Tracker',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                          ),
                          if (latestWeight != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  latestWeight.toStringAsFixed(1),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                Text(
                                  ' lbs',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(
                                        color: Colors.white.withOpacity(0.8),
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: trendColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getTrendIcon(trend),
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              trend,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Input Section
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _weightController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Weight (lbs)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Theme.of(context).colorScheme.surface,
                            prefixIcon: Icon(
                              Icons.monitor_weight_rounded,
                              color: Theme.of(context).primaryColor,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Theme.of(context).dividerColor,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Theme.of(context).primaryColor,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: _addWeightEntry,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Log Weight',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Time Range Selector
                  Center(
                    child: SegmentedButton<String>(
                      selected: {_selectedTimeRange},
                      onSelectionChanged: (Set<String> selection) {
                        setState(() => _selectedTimeRange = selection.first);
                      },
                      segments: _timeRangeOptions
                          .map(
                            (option) => ButtonSegment<String>(
                              value: option.value,
                              label: Text(
                                option.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      style: ButtonStyle(
                        backgroundColor:
                            MaterialStateProperty.resolveWith<Color>(
                          (Set<MaterialState> states) {
                            if (states.contains(MaterialState.selected)) {
                              return Theme.of(context).primaryColor;
                            }
                            return Theme.of(context).colorScheme.surface;
                          },
                        ),
                        foregroundColor:
                            MaterialStateProperty.resolveWith<Color>(
                          (Set<MaterialState> states) {
                            if (states.contains(MaterialState.selected)) {
                              return Colors.white;
                            }
                            return Theme.of(context).primaryColor;
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Chart Section
            Container(
              height: 300,
              padding: const EdgeInsets.all(24),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredEntries.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.timeline_rounded,
                                size: 48,
                                color: Theme.of(context).colorScheme.outline,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No weight data available',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.outline,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        )
                      : LineChart(
                          LineChartData(
                            gridData: const FlGridData(show: false),
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 30,
                                  getTitlesWidget: (value, meta) {
                                    if (value.toInt() >=
                                        filteredEntries.length) {
                                      return const Text('');
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Text(
                                        DateFormat('MM/dd').format(
                                          filteredEntries[value.toInt()].date,
                                        ),
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .outline,
                                          fontSize: 12,
                                        ),
                                      ),
                                    );
                                  },
                                  interval: 1,
                                ),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 40,
                                  getTitlesWidget: (value, meta) {
                                    return Text(
                                      value.toStringAsFixed(0),
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .outline,
                                        fontSize: 12,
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
                                spots: List.generate(
                                  filteredEntries.length,
                                  (index) => FlSpot(
                                    index.toDouble(),
                                    filteredEntries[index].weight,
                                  ),
                                ),
                                isCurved: true,
                                color: Theme.of(context).primaryColor,
                                barWidth: 3,
                                dotData: FlDotData(
                                  show: true,
                                  getDotPainter:
                                      (spot, percent, barData, index) {
                                    return FlDotCirclePainter(
                                      radius: 4,
                                      color: Theme.of(context).primaryColor,
                                      strokeWidth: 2,
                                      strokeColor:
                                          Theme.of(context).colorScheme.surface,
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
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class WeightEntry {
  final String id;
  final double weight;
  final DateTime date;

  WeightEntry({
    required this.id,
    required this.weight,
    required this.date,
  });

  factory WeightEntry.fromJson(Map<String, dynamic> json, String id) {
    return WeightEntry(
      id: id,
      weight: json['weight'].toDouble(),
      date: (json['date'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weight': weight,
      'date': Timestamp.fromDate(date),
    };
  }
}

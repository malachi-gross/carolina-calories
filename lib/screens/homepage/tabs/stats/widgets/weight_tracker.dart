import 'dart:math';

import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:carolina_calories/utils/void_methods/success_message.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../../config/app_theme.dart';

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
      final batch = _firestore.batch();

      final logRef = _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('weight_logs')
          .doc(docId);

      final userRef =
          _firestore.collection('users').doc(_auth.currentUser!.uid);

      final entry = WeightEntry(
        id: docId,
        weight: weight,
        date: DateTime(now.year, now.month, now.day),
      );

      batch.set(logRef, entry.toJson(), SetOptions(merge: true));
      batch.update(userRef, {'weight': weight});

      await batch.commit();

      _weightController.clear();
      await _loadWeightData();

      if (!mounted) return;
      showSuccessMessage('weight-logged', context);
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('weight-entry-failed', context);
    }
  }

  Future<void> _deleteWeightEntry(WeightEntry entry) async {
    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('weight_logs')
          .doc(entry.id)
          .delete();

      await _loadWeightData();

      if (!mounted) return;
      showSuccessMessage('weight-entry-deleted', context);
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('delete-failed', context);
    }
  }

  Future<void> _showDeleteConfirmation(WeightEntry entry) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Delete Entry?'),
          content: Text(
            'Are you sure you want to delete the weight entry for ${DateFormat('MMM d, yyyy').format(entry.date)}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteWeightEntry(entry);
              },
              child: Text(
                'Delete',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
          ],
        );
      },
    );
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

  Widget _buildWeightList() {
    final filteredEntries = _getFilteredEntries();

    return ExpansionTile(
      initiallyExpanded: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      title: Row(
        children: [
          const Icon(Icons.history_rounded),
          const SizedBox(width: 12),
          Text(
            'Weight History',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${filteredEntries.length} entries',
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      childrenPadding: EdgeInsets.zero,
      children: [
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredEntries.length,
          itemBuilder: (context, index) {
            final entry = filteredEntries[index];
            return Dismissible(
              key: Key(entry.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.white,
                ),
              ),
              confirmDismiss: (direction) async {
                await _showDeleteConfirmation(entry);
                return false;
              },
              child: Card(
                margin: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.5),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  title: Row(
                    children: [
                      Text(
                        '${entry.weight.toStringAsFixed(1)} lbs',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (index > 0) ...[
                        const SizedBox(width: 8),
                        _buildWeightDifference(
                            entry, filteredEntries[index - 1]),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    DateFormat('MMMM d, yyyy').format(entry.date),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_left_rounded,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeightDifference(WeightEntry current, WeightEntry previous) {
    final difference = current.weight - previous.weight;
    final isPositive = difference > 0;
    final color = widget.isWeightGain
        ? (isPositive ? Colors.green : Colors.red)
        : (isPositive ? Colors.red : Colors.green);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPositive
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            '${difference.abs().toStringAsFixed(1)} lbs',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredEntries = _getFilteredEntries();
    final trend = _getWeightTrend();
    final latestWeight =
        _weightEntries.isNotEmpty ? _weightEntries.first.weight : null;
    final trendColor = _getTrendColor(trend);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
                  Theme.of(context).primaryColor.withValues(alpha: 0.8),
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
                                      color:
                                          Colors.white.withValues(alpha: 0.8),
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _weightController,
                        autofocus: false,
                        onTapOutside: (_) =>
                            FocusManager.instance.primaryFocus?.unfocus(),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(
                              RegExp(r'^\d+(\.\d*)?')),
                        ],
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
                      backgroundColor: WidgetStateProperty.resolveWith<Color>(
                        (Set<WidgetState> states) {
                          if (states.contains(WidgetState.selected)) {
                            return Theme.of(context).primaryColor;
                          }
                          return Theme.of(context).colorScheme.surface;
                        },
                      ),
                      foregroundColor: WidgetStateProperty.resolveWith<Color>(
                        (Set<WidgetState> states) {
                          if (states.contains(WidgetState.selected)) {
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
                : filteredEntries.length < 2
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
                              'Not enough data available',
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
                            bottomTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                interval: 1, // Add this to ensure even spacing
                                getTitlesWidget: (value, meta) {
                                  // Only show the title if it's not the top-most value
                                  if (meta.max == value) {
                                    return const SizedBox.shrink();
                                  }
                                  return Text(
                                    value.toStringAsFixed(0),
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.outline,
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
                          minY:
                              filteredEntries.map((e) => e.weight).reduce(min) -
                                  1,
                          maxY:
                              filteredEntries.map((e) => e.weight).reduce(max) +
                                  1,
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
                                    (spot, percent, barData, index) =>
                                        FlDotCirclePainter(
                                  radius: 4,
                                  color: Theme.of(context).primaryColor,
                                  strokeWidth: 2,
                                  strokeColor:
                                      Theme.of(context).colorScheme.surface,
                                ),
                              ),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  colors: [
                                    AppTheme.carolinaBlue
                                        .withValues(alpha: 0.5),
                                    AppTheme.carolinaBlue
                                        .withValues(alpha: 0.1),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ],
                          lineTouchData: LineTouchData(
                            enabled: true,
                            touchTooltipData: LineTouchTooltipData(
                              fitInsideHorizontally: true,
                              fitInsideVertically: true,
                              getTooltipColor: (value) => Colors.white,
                              tooltipRoundedRadius: 12,
                              tooltipPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              tooltipBorder: BorderSide(
                                color: Theme.of(context)
                                    .primaryColor
                                    .withValues(alpha: 0.1),
                                width: 2,
                              ),
                              tooltipMargin: 4,
                              getTooltipItems: (touchedSpots) {
                                return touchedSpots.map((spot) {
                                  final index = spot.x.toInt();
                                  if (index >= 0 &&
                                      index < filteredEntries.length) {
                                    final entry = filteredEntries[index];

                                    String changeText = '';
                                    Color changeColor = Colors.grey;
                                    if (index > 0) {
                                      final previousWeight =
                                          filteredEntries[index - 1].weight;
                                      final change =
                                          entry.weight - previousWeight;
                                      final changeAbs =
                                          change.abs().toStringAsFixed(1);
                                      final changeSymbol =
                                          change >= 0 ? '+' : '-';
                                      changeColor = widget.isWeightGain
                                          ? (change >= 0
                                              ? Colors.green
                                              : Colors.red)
                                          : (change >= 0
                                              ? Colors.red
                                              : Colors.green);

                                      changeText =
                                          '\n$changeSymbol$changeAbs lbs';
                                    }

                                    return LineTooltipItem(
                                      DateFormat('MMM d, yyyy')
                                          .format(entry.date),
                                      TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.7),
                                        fontWeight: FontWeight.w500,
                                        fontSize: 12,
                                        height: 1.5,
                                      ),
                                      children: [
                                        const TextSpan(text: '\n'),
                                        TextSpan(
                                          text:
                                              '${entry.weight.toStringAsFixed(1)} lbs',
                                          style: TextStyle(
                                            color:
                                                Theme.of(context).primaryColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            height: 1.5,
                                          ),
                                        ),
                                        if (changeText.isNotEmpty)
                                          TextSpan(
                                            text: changeText,
                                            style: TextStyle(
                                              color: changeColor,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                              height: 1.5,
                                            ),
                                          ),
                                      ],
                                    );
                                  }
                                  return null;
                                }).toList();
                              },
                            ),
                            touchCallback: (FlTouchEvent event,
                                LineTouchResponse? touchResponse) {},
                            handleBuiltInTouches: true,
                          ),
                        ),
                      ),
          ),

          // Weight Entries List
          if (filteredEntries.isNotEmpty) _buildWeightList(),

          const SizedBox(height: 16),
        ],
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

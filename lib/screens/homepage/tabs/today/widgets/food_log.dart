import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:carolina_calories/models/daily_log.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import '../../../../../models/food_entry.dart';
import '../../../../../utils/void_methods/error_message.dart';
import 'entry_card.dart';
import 'empty_food_log.dart';

class FoodLog extends StatefulWidget {
  final Map<String, dynamic>? nutritionTargets;
  final bool isWeightGain;
  final DailyLog dailyLog;
  final DateTime date;
  final bool isToday;
  final VoidCallback? onLogUpdated;

  const FoodLog({
    super.key,
    required this.nutritionTargets,
    required this.isWeightGain,
    required this.dailyLog,
    required this.date,
    required this.isToday,
    this.onLogUpdated,
  });

  @override
  State<FoodLog> createState() => _FoodLogState();
}

class _FoodLogState extends State<FoodLog> {
  Future<void> _quickAdd(FoodEntry entry) async {
    try {
      final foodLogService = context.read<FoodLogService>();
      await foodLogService.quickAddForDate(entry, widget.date);
      widget.onLogUpdated?.call();
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('Failed to add item', context);
    }
  }

  Future<void> _removeEntry(FoodEntry entry) async {
    try {
      final foodLogService = context.read<FoodLogService>();
      await foodLogService.removeEntryForDate(entry, widget.date);
      widget.onLogUpdated?.call();
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('Failed to remove item', context);
    }
  }

  Future<void> _deleteEntry(FoodEntry entry) async {
    try {
      final foodLogService = context.read<FoodLogService>();
      await foodLogService.deleteEntryForDate(entry, widget.date);
      widget.onLogUpdated?.call();
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('Failed to delete item', context);
    }
  }

  Future<bool> _confirmDismiss(DismissDirection direction) async {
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
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final dailyLog = widget.dailyLog;
    final headerText = widget.isToday ? "Today's Food" : 'Food Log';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                headerText,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              if (dailyLog.entries.isNotEmpty)
                Text(
                  '${dailyLog.entries.length} items',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
            ],
          ),
        ),
        if (dailyLog.entries.isEmpty)
          EmptyFoodLog(isToday: widget.isToday)
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: dailyLog.entries.length,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemBuilder: (context, index) {
              final entry = dailyLog.entries[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Dismissible(
                  key: Key(entry.hashCode.toString()),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: _confirmDismiss,
                  onDismissed: (direction) {
                    _deleteEntry(entry);
                  },
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20.0),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delete,
                      color: Colors.white,
                    ),
                  ),
                  child: EntryCard(
                    entry: entry,
                    nutritionTargets: widget.nutritionTargets,
                    isToday: widget.isToday,
                    onRemove: _removeEntry,
                    onAdd: _quickAdd,
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

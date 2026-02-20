import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A horizontal week day selector for the meal planner.
class WeekNavigator extends StatelessWidget {
  final DateTime weekStart;
  final int currentDayIndex;
  final ValueChanged<int> onDaySelected;

  const WeekNavigator({
    super.key,
    required this.weekStart,
    required this.currentDayIndex,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(7, (index) {
            final date = weekStart.add(Duration(days: index));
            final isSelected = index == currentDayIndex;
            final isToday = DateFormat('yyyy-MM-dd').format(DateTime.now()) ==
                DateFormat('yyyy-MM-dd').format(date);

            return GestureDetector(
              onTap: () => onDaySelected(index),
              child: Container(
                width: 50,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Theme.of(context).primaryColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isToday
                        ? Theme.of(context).primaryColor
                        : Colors.transparent,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat('E').format(date).substring(0, 3),
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey.shade600,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      date.day.toString(),
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey.shade800,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

class EmptyFoodLog extends StatelessWidget {
  final bool isToday;

  const EmptyFoodLog({
    super.key,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final message =
        isToday ? 'Start logging your food!' : 'No entries for this day';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          children: [
            Icon(
              Icons.no_food_outlined,
              size: 48,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

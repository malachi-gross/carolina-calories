import 'package:flutter/material.dart';
import 'package:carolina_calories/models/food_entry.dart';

class NutrientBreakdown extends StatelessWidget {
  final String nutrientName;
  final List<FoodEntry> entries;
  final String unit;
  final Color color;
  final double Function(FoodEntry) getNutrientAmount;
  final num target;

  const NutrientBreakdown({
    super.key,
    required this.nutrientName,
    required this.entries,
    required this.unit,
    required this.color,
    required this.getNutrientAmount,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate total across all entries
    final total = entries.fold<double>(
      0,
      (sum, entry) => sum + getNutrientAmount(entry),
    );

    // Combine duplicate entries and calculate their totals and counts
    final Map<String, ({double amount, int count})> aggregatedEntries = {};
    for (final entry in entries) {
      final amount = getNutrientAmount(entry);
      if (amount <= 0) continue;

      aggregatedEntries.update(
        entry.foodItem,
        (value) => (
          amount: value.amount + amount,
          count: value.count + 1,
        ),
        ifAbsent: () => (amount: amount, count: 1),
      );
    }

    // Convert to list and sort by amount
    final sortedAggregatedEntries = aggregatedEntries.entries.toList()
      ..sort((a, b) => b.value.amount.compareTo(a.value.amount));

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with close button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$nutrientName Sources',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${total.toStringAsFixed(1)}$unit of ${target.toStringAsFixed(1)}$unit (${((total / target) * 100).round()}%)',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  style: IconButton.styleFrom(
                    padding: const EdgeInsets.all(8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // List of aggregated entries with Scrollbar
            Flexible(
              child: Scrollbar(
                thickness: 4,
                radius: const Radius.circular(4),
                thumbVisibility: true,
                child: ListView.separated(
                  padding: const EdgeInsets.only(right: 16),
                  shrinkWrap: true,
                  itemCount: sortedAggregatedEntries.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final entry = sortedAggregatedEntries[index];
                    final foodName = entry.key;
                    final amount = entry.value.amount;
                    final count = entry.value.count;
                    final percentage = ((amount / target) * 100).round();

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        foodName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    if (count > 1)
                                      Container(
                                        margin: const EdgeInsets.only(left: 8),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade200,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          '×$count',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey.shade700,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  '${amount.toStringAsFixed(1)}$unit',
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              // Cap the percentage at 100% for the progress bar
                              final barPercentage = percentage.clamp(0, 100);
                              return Stack(
                                children: [
                                  Container(
                                    height: 8,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: color.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    height: 8,
                                    width: constraints.maxWidth *
                                        (barPercentage / 100),
                                    decoration: BoxDecoration(
                                      color: color,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '$percentage%',
                              style: TextStyle(
                                fontSize: 13,
                                color: color,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

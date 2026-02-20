import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'menu_models.dart';

/// Bottom sheet for filtering menu items.
class FilterBottomSheet extends StatefulWidget {
  final FilterState currentFilters;
  final ValueChanged<FilterState> onFiltersChanged;

  const FilterBottomSheet({
    super.key,
    required this.currentFilters,
    required this.onFiltersChanged,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late FilterState _localFilters;

  // Calorie range presets
  static const calorieRanges = [
    (label: '<200', range: RangeValues(0, 200)),
    (label: '200-400', range: RangeValues(200, 400)),
    (label: '400-600', range: RangeValues(400, 600)),
    (label: '600+', range: RangeValues(600, 2000)),
  ];

  // Protein range presets
  static const proteinRanges = [
    (label: '<10g', range: RangeValues(0, 10)),
    (label: '10-20g', range: RangeValues(10, 20)),
    (label: '20-30g', range: RangeValues(20, 30)),
    (label: '30g+', range: RangeValues(30, 200)),
  ];

  @override
  void initState() {
    super.initState();
    _localFilters = widget.currentFilters;
  }

  void _clearAllFilters() {
    setState(() {
      _localFilters = const FilterState();
    });
  }

  void _applyFilters() {
    widget.onFiltersChanged(_localFilters);
    Navigator.of(context).pop();
  }

  void _toggleCalorieRange(RangeValues range) {
    setState(() {
      if (_localFilters.calorieRange == range) {
        _localFilters = _localFilters.copyWith(clearCalorieRange: true);
      } else {
        _localFilters = _localFilters.copyWith(calorieRange: range);
      }
    });
  }

  void _toggleProteinRange(RangeValues range) {
    setState(() {
      if (_localFilters.proteinRange == range) {
        _localFilters = _localFilters.copyWith(clearProteinRange: true);
      } else {
        _localFilters = _localFilters.copyWith(proteinRange: range);
      }
    });
  }

  void _toggleDietaryPreference(String preference) {
    setState(() {
      final newSet = Set<String>.from(_localFilters.includeDietaryPreferences);
      if (newSet.contains(preference)) {
        newSet.remove(preference);
      } else {
        newSet.add(preference);
      }
      _localFilters = _localFilters.copyWith(includeDietaryPreferences: newSet);
    });
  }

  void _toggleAllergen(String allergen) {
    setState(() {
      final newSet = Set<String>.from(_localFilters.excludeAllergens);
      if (newSet.contains(allergen)) {
        newSet.remove(allergen);
      } else {
        newSet.add(allergen);
      }
      _localFilters = _localFilters.copyWith(excludeAllergens: newSet);
    });
  }

  String _normalizeProperty(String prop) {
    return prop.toLowerCase().replaceAll(' ', '-');
  }

  String? _findIconForProperty(String prop) {
    final normalized = _normalizeProperty(prop);
    for (final entry in dietaryIconMap.entries) {
      if (_normalizeProperty(entry.key) == normalized) {
        return entry.value;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Drag handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Filter Menu',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    TextButton(
                      onPressed: _localFilters.hasActiveFilters
                          ? _clearAllFilters
                          : null,
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Filter sections
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Calories section
                    _buildSectionHeader(
                      context,
                      icon: Icons.local_fire_department,
                      iconColor: MenuColors.calorieColor,
                      title: 'Calories',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: calorieRanges.map((preset) {
                        final isSelected =
                            _localFilters.calorieRange == preset.range;
                        return FilterChip(
                          label: Text(preset.label),
                          selected: isSelected,
                          onSelected: (_) => _toggleCalorieRange(preset.range),
                          selectedColor: MenuColors.calorieColor.withAlpha(51),
                          checkmarkColor: MenuColors.calorieColor,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    // Protein section
                    _buildSectionHeader(
                      context,
                      icon: Icons.fitness_center,
                      iconColor: MenuColors.proteinColor,
                      title: 'Protein',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: proteinRanges.map((preset) {
                        final isSelected =
                            _localFilters.proteinRange == preset.range;
                        return FilterChip(
                          label: Text(preset.label),
                          selected: isSelected,
                          onSelected: (_) => _toggleProteinRange(preset.range),
                          selectedColor: MenuColors.proteinColor.withAlpha(51),
                          checkmarkColor: MenuColors.proteinColor,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    // Dietary preferences section
                    _buildSectionHeader(
                      context,
                      icon: Icons.eco,
                      iconColor: Colors.green,
                      title: 'Dietary Preferences',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: dietaryIconMap.keys.map((pref) {
                        final isSelected = _localFilters
                            .includeDietaryPreferences
                            .contains(pref);
                        final iconFile = _findIconForProperty(pref);
                        return FilterChip(
                          avatar: iconFile != null
                              ? SvgPicture.asset(
                                  'assets/dietary-preferences/$iconFile',
                                  width: 18,
                                  height: 18,
                                )
                              : null,
                          label: Text(pref),
                          selected: isSelected,
                          onSelected: (_) => _toggleDietaryPreference(pref),
                          selectedColor: Colors.green.withAlpha(51),
                          checkmarkColor: Colors.green,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    // Allergens section
                    _buildSectionHeader(
                      context,
                      icon: Icons.warning_amber,
                      iconColor: Colors.orange,
                      title: 'Exclude Allergens',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: commonAllergens.map((allergen) {
                        final isSelected =
                            _localFilters.excludeAllergens.contains(allergen);
                        return FilterChip(
                          label: Text(allergen),
                          selected: isSelected,
                          onSelected: (_) => _toggleAllergen(allergen),
                          selectedColor: Colors.red.withAlpha(51),
                          checkmarkColor: Colors.red,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
              // Apply button
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(13),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _applyFilters,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      _localFilters.hasActiveFilters
                          ? 'Apply Filters (${_localFilters.activeFilterCount})'
                          : 'Apply Filters',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

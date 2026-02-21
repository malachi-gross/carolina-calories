import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:carolina_calories/config/app_theme.dart';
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

  // Advanced mode: Calorie range presets
  static const calorieRanges = [
    (label: '<200', range: RangeValues(0, 200)),
    (label: '200-400', range: RangeValues(200, 400)),
    (label: '400-600', range: RangeValues(400, 600)),
    (label: '600+', range: RangeValues(600, 2000)),
  ];

  // Advanced mode: Protein range presets
  static const proteinRanges = [
    (label: '<10g', range: RangeValues(0, 10)),
    (label: '10-20g', range: RangeValues(10, 20)),
    (label: '20-30g', range: RangeValues(20, 30)),
    (label: '30g+', range: RangeValues(30, 200)),
  ];

  // Advanced mode: Fat range presets
  static const fatRanges = [
    (label: '<5g', range: RangeValues(0, 5)),
    (label: '5-15g', range: RangeValues(5, 15)),
    (label: '15-25g', range: RangeValues(15, 25)),
    (label: '25g+', range: RangeValues(25, 200)),
  ];

  // Advanced mode: Carb range presets
  static const carbRanges = [
    (label: '<20g', range: RangeValues(0, 20)),
    (label: '20-40g', range: RangeValues(20, 40)),
    (label: '40-60g', range: RangeValues(40, 60)),
    (label: '60g+', range: RangeValues(60, 300)),
  ];

  // Advanced mode: Fiber range presets
  static const fiberRanges = [
    (label: '<2g', range: RangeValues(0, 2)),
    (label: '2-5g', range: RangeValues(2, 5)),
    (label: '5-10g', range: RangeValues(5, 10)),
    (label: '10g+', range: RangeValues(10, 100)),
  ];

  // Advanced mode: Sugar range presets
  static const sugarRanges = [
    (label: '<5g', range: RangeValues(0, 5)),
    (label: '5-15g', range: RangeValues(5, 15)),
    (label: '15-25g', range: RangeValues(15, 25)),
    (label: '25g+', range: RangeValues(25, 200)),
  ];

  @override
  void initState() {
    super.initState();
    _localFilters = widget.currentFilters;
  }

  void _clearAllFilters() {
    setState(() {
      _localFilters = FilterState(isBasicMode: _localFilters.isBasicMode);
    });
  }

  void _applyFilters() {
    widget.onFiltersChanged(_localFilters);
    Navigator.of(context).pop();
  }

  void _setBasicMode(bool isBasic) {
    setState(() {
      _localFilters = _localFilters.copyWith(isBasicMode: isBasic);
    });
  }

  // Basic mode toggle methods
  void _toggleNutrientLevel(
    NutrientLevel current,
    NutrientLevel target,
    void Function(NutrientLevel) setter,
  ) {
    setState(() {
      setter(current == target ? NutrientLevel.none : target);
    });
  }

  void _setCalorieLevel(NutrientLevel level) {
    _localFilters = _localFilters.copyWith(calorieLevel: level);
  }

  void _setProteinLevel(NutrientLevel level) {
    _localFilters = _localFilters.copyWith(proteinLevel: level);
  }

  void _setFatLevel(NutrientLevel level) {
    _localFilters = _localFilters.copyWith(fatLevel: level);
  }

  void _setFiberLevel(NutrientLevel level) {
    _localFilters = _localFilters.copyWith(fiberLevel: level);
  }

  // Advanced mode toggle methods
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

  void _toggleFatRange(RangeValues range) {
    setState(() {
      if (_localFilters.fatRange == range) {
        _localFilters = _localFilters.copyWith(clearFatRange: true);
      } else {
        _localFilters = _localFilters.copyWith(fatRange: range);
      }
    });
  }

  void _toggleCarbRange(RangeValues range) {
    setState(() {
      if (_localFilters.carbRange == range) {
        _localFilters = _localFilters.copyWith(clearCarbRange: true);
      } else {
        _localFilters = _localFilters.copyWith(carbRange: range);
      }
    });
  }

  void _toggleFiberRange(RangeValues range) {
    setState(() {
      if (_localFilters.fiberRange == range) {
        _localFilters = _localFilters.copyWith(clearFiberRange: true);
      } else {
        _localFilters = _localFilters.copyWith(fiberRange: range);
      }
    });
  }

  void _toggleSugarRange(RangeValues range) {
    setState(() {
      if (_localFilters.sugarRange == range) {
        _localFilters = _localFilters.copyWith(clearSugarRange: true);
      } else {
        _localFilters = _localFilters.copyWith(sugarRange: range);
      }
    });
  }

  // Shared toggle methods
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
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Drag handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Filter Menu',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.navyBlue,
                      ),
                    ),
                    TextButton(
                      onPressed: _localFilters.hasActiveFilters
                          ? _clearAllFilters
                          : null,
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.carolinaBlue,
                      ),
                      child: const Text(
                        'Clear All',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              // Tab switcher
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildTabSwitcher(),
              ),
              const SizedBox(height: 12),
              // Filter sections
              Expanded(
                child: IndexedStack(
                  index: _localFilters.isBasicMode ? 0 : 1,
                  children: [
                    _buildBasicFiltersView(scrollController),
                    _buildAdvancedFiltersView(scrollController),
                  ],
                ),
              ),
              // Apply button
              _buildApplyButton(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabSwitcher() {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.lightGray,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton(
              label: 'Basic',
              isSelected: _localFilters.isBasicMode,
              onTap: () => _setBasicMode(true),
            ),
          ),
          Expanded(
            child: _buildTabButton(
              label: 'Advanced',
              isSelected: !_localFilters.isBasicMode,
              onTap: () => _setBasicMode(false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withAlpha(15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isSelected ? AppTheme.navyBlue : AppTheme.darkGray,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildApplyButton() {
    final filterCount = _localFilters.activeFilterCount;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _applyFilters,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.carolinaBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            filterCount > 0 ? 'Apply Filters ($filterCount)' : 'Apply Filters',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBasicFiltersView(ScrollController scrollController) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _buildNutrientToggleSection(
          icon: Icons.local_fire_department_rounded,
          iconColor: AppTheme.carolinaBlue,
          title: 'Calories',
          currentLevel: _localFilters.calorieLevel,
          onLevelChanged: _setCalorieLevel,
          lowLabel: 'Low',
          lowSubtext: '< 300',
          highLabel: 'High',
          highSubtext: '> 500',
        ),
        const SizedBox(height: 20),
        _buildNutrientToggleSection(
          icon: Icons.fitness_center_rounded,
          iconColor: AppTheme.protein,
          title: 'Protein',
          currentLevel: _localFilters.proteinLevel,
          onLevelChanged: _setProteinLevel,
          lowLabel: 'Low',
          lowSubtext: '< 10g',
          highLabel: 'High',
          highSubtext: '> 20g',
        ),
        const SizedBox(height: 20),
        _buildNutrientToggleSection(
          icon: Icons.water_drop_rounded,
          iconColor: AppTheme.fats,
          title: 'Fat',
          currentLevel: _localFilters.fatLevel,
          onLevelChanged: _setFatLevel,
          lowLabel: 'Low',
          lowSubtext: '< 8g',
          highLabel: 'High',
          highSubtext: '> 20g',
        ),
        const SizedBox(height: 20),
        _buildNutrientToggleSection(
          icon: Icons.grass_rounded,
          iconColor: const Color(0xFF8B7355),
          title: 'Fiber',
          currentLevel: _localFilters.fiberLevel,
          onLevelChanged: _setFiberLevel,
          lowLabel: 'Low',
          lowSubtext: '< 3g',
          highLabel: 'High',
          highSubtext: '> 6g',
        ),
        const SizedBox(height: 24),
        _buildDietaryPreferencesSection(),
        const SizedBox(height: 24),
        _buildAllergensSection(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildAdvancedFiltersView(ScrollController scrollController) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _buildRangeSection(
          icon: Icons.local_fire_department_rounded,
          iconColor: AppTheme.carolinaBlue,
          title: 'Calories',
          ranges: calorieRanges,
          selectedRange: _localFilters.calorieRange,
          onRangeSelected: _toggleCalorieRange,
        ),
        const SizedBox(height: 20),
        _buildRangeSection(
          icon: Icons.fitness_center_rounded,
          iconColor: AppTheme.protein,
          title: 'Protein',
          ranges: proteinRanges,
          selectedRange: _localFilters.proteinRange,
          onRangeSelected: _toggleProteinRange,
        ),
        const SizedBox(height: 20),
        _buildRangeSection(
          icon: Icons.water_drop_rounded,
          iconColor: AppTheme.fats,
          title: 'Fat',
          ranges: fatRanges,
          selectedRange: _localFilters.fatRange,
          onRangeSelected: _toggleFatRange,
        ),
        const SizedBox(height: 20),
        _buildRangeSection(
          icon: Icons.bakery_dining_rounded,
          iconColor: AppTheme.carbs,
          title: 'Carbs',
          ranges: carbRanges,
          selectedRange: _localFilters.carbRange,
          onRangeSelected: _toggleCarbRange,
        ),
        const SizedBox(height: 20),
        _buildRangeSection(
          icon: Icons.grass_rounded,
          iconColor: const Color(0xFF8B7355),
          title: 'Fiber',
          ranges: fiberRanges,
          selectedRange: _localFilters.fiberRange,
          onRangeSelected: _toggleFiberRange,
        ),
        const SizedBox(height: 20),
        _buildRangeSection(
          icon: Icons.icecream_rounded,
          iconColor: const Color(0xFFE91E8C),
          title: 'Sugar',
          ranges: sugarRanges,
          selectedRange: _localFilters.sugarRange,
          onRangeSelected: _toggleSugarRange,
        ),
        const SizedBox(height: 24),
        _buildDietaryPreferencesSection(),
        const SizedBox(height: 24),
        _buildAllergensSection(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildNutrientToggleSection({
    required IconData icon,
    required Color iconColor,
    required String title,
    required NutrientLevel currentLevel,
    required void Function(NutrientLevel) onLevelChanged,
    required String lowLabel,
    required String lowSubtext,
    required String highLabel,
    required String highSubtext,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(icon: icon, iconColor: iconColor, title: title),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildToggleCard(
                label: lowLabel,
                subtext: lowSubtext,
                isSelected: currentLevel == NutrientLevel.low,
                color: iconColor,
                onTap: () => _toggleNutrientLevel(
                  currentLevel,
                  NutrientLevel.low,
                  onLevelChanged,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildToggleCard(
                label: highLabel,
                subtext: highSubtext,
                isSelected: currentLevel == NutrientLevel.high,
                color: iconColor,
                onTap: () => _toggleNutrientLevel(
                  currentLevel,
                  NutrientLevel.high,
                  onLevelChanged,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildToggleCard({
    required String label,
    required String subtext,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? color.withAlpha(25) : AppTheme.lightGray,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isSelected ? color : AppTheme.navyBlue,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtext,
              style: TextStyle(
                fontSize: 12,
                color: isSelected
                    ? color.withAlpha(180)
                    : AppTheme.darkGray,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRangeSection({
    required IconData icon,
    required Color iconColor,
    required String title,
    required List<({String label, RangeValues range})> ranges,
    required RangeValues? selectedRange,
    required void Function(RangeValues) onRangeSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(icon: icon, iconColor: iconColor, title: title),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ranges.map((preset) {
            final isSelected = selectedRange == preset.range;
            return _buildRangeChip(
              label: preset.label,
              isSelected: isSelected,
              color: iconColor,
              onTap: () => onRangeSelected(preset.range),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRangeChip({
    required String label,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withAlpha(25) : AppTheme.lightGray,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? color : AppTheme.navyBlue,
          ),
        ),
      ),
    );
  }

  Widget _buildDietaryPreferencesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          icon: Icons.eco_rounded,
          iconColor: const Color(0xFF4CAF50),
          title: 'Dietary Preferences',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: dietaryIconMap.keys.map((pref) {
            final isSelected =
                _localFilters.includeDietaryPreferences.contains(pref);
            final iconFile = _findIconForProperty(pref);
            return _buildDietaryChip(
              label: pref,
              iconFile: iconFile,
              isSelected: isSelected,
              onTap: () => _toggleDietaryPreference(pref),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDietaryChip({
    required String label,
    required String? iconFile,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    const color = Color(0xFF4CAF50);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withAlpha(25) : AppTheme.lightGray,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconFile != null) ...[
              SvgPicture.asset(
                'assets/dietary-preferences/$iconFile',
                width: 18,
                height: 18,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? color : AppTheme.navyBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllergensSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          icon: Icons.warning_amber_rounded,
          iconColor: const Color(0xFFFF9800),
          title: 'Exclude Allergens',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: commonAllergens.map((allergen) {
            final isSelected =
                _localFilters.excludeAllergens.contains(allergen);
            return _buildAllergenChip(
              label: allergen,
              isSelected: isSelected,
              onTap: () => _toggleAllergen(allergen),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAllergenChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    const color = Color(0xFFE53935);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withAlpha(25) : AppTheme.lightGray,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? color : AppTheme.navyBlue,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required Color iconColor,
    required String title,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: iconColor.withAlpha(25),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.navyBlue,
          ),
        ),
      ],
    );
  }
}

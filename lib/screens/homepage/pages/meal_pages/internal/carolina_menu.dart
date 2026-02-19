import 'package:carolina_calories/config/app_theme.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:carolina_calories/services/station_favorites_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import '../../../../main_shell.dart';
import 'menu_search.dart';
import 'carolina_nutrition_info.dart';

// Color palette for nutrition stats
class MenuColors {
  static const calorieColor = Color(0xFFFF6B6B);
  static const proteinColor = Color(0xFF51CF66);
  static const carbColor = Color(0xFFFFD43B);
  static const fatColor = Color(0xFF74C0FC);
}

// Dietary icon mapping
const dietaryIconMap = {
  'Vegetarian': 'vegetarian.svg',
  'Vegan': 'vegan.svg',
  'Gluten-Free': 'gluten-free.svg',
  'Halal': 'halal.svg',
  'Smart Choice': 'smart-choice.svg',
  'Cool Food': 'cool-food.svg',
  'Local': 'local.svg',
  'Organic': 'organic.svg',
  'Sustainable Seafood': 'sustainable-seafood.svg',
};

// Common allergens for filtering
const commonAllergens = [
  'Milk',
  'Eggs',
  'Fish',
  'Shellfish',
  'Tree Nuts',
  'Peanuts',
  'Wheat',
  'Soy',
  'Sesame',
];

// Filter state for menu filtering
class FilterState {
  final RangeValues? calorieRange;
  final RangeValues? proteinRange;
  final Set<String> includeDietaryPreferences;
  final Set<String> excludeAllergens;

  const FilterState({
    this.calorieRange,
    this.proteinRange,
    this.includeDietaryPreferences = const {},
    this.excludeAllergens = const {},
  });

  bool get hasActiveFilters =>
      calorieRange != null ||
      proteinRange != null ||
      includeDietaryPreferences.isNotEmpty ||
      excludeAllergens.isNotEmpty;

  int get activeFilterCount {
    int count = 0;
    if (calorieRange != null) count++;
    if (proteinRange != null) count++;
    if (includeDietaryPreferences.isNotEmpty) count++;
    if (excludeAllergens.isNotEmpty) count++;
    return count;
  }

  bool itemPassesFilters(FoodItem item) {
    // Check calorie range
    if (calorieRange != null) {
      final calories = item.nutrition?.calories ?? 0;
      if (calories < calorieRange!.start || calories > calorieRange!.end) {
        return false;
      }
    }

    // Check protein range
    if (proteinRange != null) {
      final protein = item.nutrition?.protein ?? 0;
      if (protein < proteinRange!.start || protein > proteinRange!.end) {
        return false;
      }
    }

    // Check dietary preferences (item must have ALL selected preferences)
    if (includeDietaryPreferences.isNotEmpty) {
      final itemProps = item.properties.map((p) => p.toLowerCase()).toSet();
      for (final pref in includeDietaryPreferences) {
        if (!itemProps.contains(pref.toLowerCase())) {
          return false;
        }
      }
    }

    // Check allergens (item must NOT have ANY excluded allergens)
    if (excludeAllergens.isNotEmpty) {
      final itemAllergens = item.allergens.map((a) => a.toLowerCase()).toSet();
      for (final allergen in excludeAllergens) {
        if (itemAllergens.contains(allergen.toLowerCase())) {
          return false;
        }
      }
    }

    return true;
  }

  FilterState copyWith({
    RangeValues? calorieRange,
    RangeValues? proteinRange,
    Set<String>? includeDietaryPreferences,
    Set<String>? excludeAllergens,
    bool clearCalorieRange = false,
    bool clearProteinRange = false,
  }) {
    return FilterState(
      calorieRange:
          clearCalorieRange ? null : (calorieRange ?? this.calorieRange),
      proteinRange:
          clearProteinRange ? null : (proteinRange ?? this.proteinRange),
      includeDietaryPreferences:
          includeDietaryPreferences ?? this.includeDietaryPreferences,
      excludeAllergens: excludeAllergens ?? this.excludeAllergens,
    );
  }
}

class MealTime {
  final String name;
  final TimeOfDay startTime;
  final TimeOfDay endTime;

  MealTime({
    required this.name,
    required this.startTime,
    required this.endTime,
  });

  bool isCurrentlyActive() {
    final now = TimeOfDay.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = startTime.hour * 60 + startTime.minute;
    var endMinutes = endTime.hour * 60 + endTime.minute;

    if (endMinutes == 0) {
      endMinutes = 24 * 60;
    }

    if (endMinutes < startMinutes) {
      return currentMinutes >= startMinutes || currentMinutes <= endMinutes;
    }

    return currentMinutes >= startMinutes && currentMinutes <= endMinutes;
  }
}

class CarolinaMenu extends StatefulWidget {
  final String urlIdentifier;
  final String locationName;
  final Map<String, dynamic>? nutritionTargets;

  const CarolinaMenu({
    super.key,
    required this.urlIdentifier,
    required this.locationName,
    required this.nutritionTargets,
  });

  @override
  State<CarolinaMenu> createState() => _CarolinaMenuState();
}

class _CarolinaMenuState extends State<CarolinaMenu>
    with TickerProviderStateMixin {
  late DateTime selectedDate;
  DailyMenu? _dailyMenu;
  TabController? _tabController;
  bool _isMultiSelectMode = false;
  FilterState _filterState = const FilterState();
  late StationFavoritesService _stationFavoritesService;

  final Set<FoodItem> _selectedItems = {};
  bool _isClosed = false;
  bool _isLoading = true;

  bool get _isSelectedDateToday {
    final now = DateTime.now();
    return selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;
  }

  @override
  void initState() {
    super.initState();
    selectedDate = DateTime.now();
    _stationFavoritesService = StationFavoritesService();
    _stationFavoritesService.loadFavorites(widget.urlIdentifier);
    _stationFavoritesService.addListener(_onStationFavoritesChanged);
    fetchMenu();
  }

  void _onStationFavoritesChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _stationFavoritesService.removeListener(_onStationFavoritesChanged);
    _stationFavoritesService.dispose();
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );

    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
        _isLoading = true;
        _selectedItems.clear();
        _isMultiSelectMode = false;
      });
      await fetchMenu();
    }
  }

  TimeOfDay _parseTimeString(String? timeStr) {
    if (timeStr == null) return const TimeOfDay(hour: 0, minute: 0);
    final parts = timeStr.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  int _findCurrentMealIndex() {
    if (_dailyMenu == null) return 0;

    for (int i = 0; i < _dailyMenu!.mealtimes.length; i++) {
      final meal = _dailyMenu!.mealtimes[i];
      final startTime = _parseTimeString(meal.startTime);
      final endTime = _parseTimeString(meal.endTime);
      final mealTime =
          MealTime(name: meal.name, startTime: startTime, endTime: endTime);
      if (mealTime.isCurrentlyActive()) {
        return i;
      }
    }
    return 0;
  }

  Future<void> fetchMenu() async {
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
      final menuData =
          await FirebaseMenuService.getMenuData(widget.urlIdentifier, dateStr);

      if (mounted) {
        setState(() {
          _dailyMenu = menuData;
          _isClosed = menuData == null;
          _isLoading = false;
          _setupTabController();
        });
      }
    } catch (e) {
      debugPrint('Error fetching menu: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isClosed = true;
        });
      }
    }
  }

  void _setupTabController() {
    _tabController?.dispose();
    if (_dailyMenu != null && _dailyMenu!.mealtimes.isNotEmpty) {
      _tabController = TabController(
        length: _dailyMenu!.mealtimes.length,
        vsync: this,
        initialIndex: _findCurrentMealIndex(),
      );
    }
  }

  void _toggleMultiSelectMode() {
    setState(() {
      _isMultiSelectMode = !_isMultiSelectMode;
      if (!_isMultiSelectMode) {
        _selectedItems.clear();
      }
    });
  }

  void _toggleItemSelection(FoodItem item) {
    setState(() {
      if (_selectedItems.contains(item)) {
        _selectedItems.remove(item);
      } else {
        _selectedItems.add(item);
      }
    });
  }

  void _updateFilterState(FilterState newState) {
    setState(() {
      _filterState = newState;
    });
  }

  String _getCurrentMealTimeName() {
    if (_tabController == null || _dailyMenu == null) return 'Lunch';
    final currentIndex = _tabController!.index;
    if (currentIndex < _dailyMenu!.mealtimes.length) {
      return _dailyMenu!.mealtimes[currentIndex].name;
    }
    return 'Lunch';
  }

  Future<void> _addSelectedItems() async {
    final entries = _selectedItems.map(_createFoodEntryFromFoodItem).toList();

    if (!mounted) return;

    final lastMenuParams = {
      'urlIdentifier': widget.urlIdentifier,
      'locationName': widget.locationName,
      'nutritionTargets': widget.nutritionTargets,
    };

    if (_isSelectedDateToday) {
      // Today: add to food log AND meal planner
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainShell(
            navigationArgs: {
              'foodEntries': entries,
              'plannerMealTime': _getCurrentMealTimeName(),
              'showMenuReturn': true,
              'lastMenuParams': lastMenuParams,
            },
          ),
        ),
      );
    } else {
      // Non-today: add to meal planner
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainShell(
            navigationArgs: {
              'plannerEntries': entries,
              'plannerDate': DateFormat('yyyy-MM-dd').format(selectedDate),
              'plannerMealTime': _getCurrentMealTimeName(),
              'showMenuReturn': true,
              'lastMenuParams': lastMenuParams,
            },
          ),
        ),
      );
    }
  }

  FoodEntry _createFoodEntryFromFoodItem(FoodItem item) {
    return FoodEntry(
      foodItem: item.name,
      calories: item.nutrition?.calories?.toDouble() ?? 0,
      protein: item.nutrition?.protein ?? 0,
      carbs: item.nutrition?.totalCarbohydrates ?? 0,
      fat: item.nutrition?.totalFat ?? 0,
      saturatedFat: item.nutrition?.saturatedFat ?? 0,
      transFat: item.nutrition?.transFat ?? 0,
      cholesterol: item.nutrition?.cholesterol ?? 0,
      fiber: item.nutrition?.dietaryFiber ?? 0,
      sugar: item.nutrition?.sugars ?? 0,
      sodium: item.nutrition?.sodium ?? 0,
    );
  }

  void _onItemSelected(FoodItem item) async {
    if (_isMultiSelectMode) {
      _toggleItemSelection(item);
      return;
    }

    final result = await Navigator.push<List<FoodEntry>>(
      context,
      MaterialPageRoute(
        builder: (_) => CarolinaNutritionInfo(
          foodItem: item,
          nutritionTargets: widget.nutritionTargets,
        ),
      ),
    );

    if (!mounted) return;

    if (result != null) {
      final lastMenuParams = {
        'urlIdentifier': widget.urlIdentifier,
        'locationName': widget.locationName,
        'nutritionTargets': widget.nutritionTargets,
      };

      if (_isSelectedDateToday) {
        // Today: add to food log AND meal planner
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MainShell(
              navigationArgs: {
                'foodEntries': result,
                'plannerMealTime': _getCurrentMealTimeName(),
                'showMenuReturn': true,
                'lastMenuParams': lastMenuParams,
              },
            ),
          ),
        );
      } else {
        // Non-today: add to meal planner only
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MainShell(
              navigationArgs: {
                'plannerEntries': result,
                'plannerDate': DateFormat('yyyy-MM-dd').format(selectedDate),
                'plannerMealTime': _getCurrentMealTimeName(),
                'showMenuReturn': true,
                'lastMenuParams': lastMenuParams,
              },
            ),
          ),
        );
      }
    }
  }

  void _openFindMissingItem() {
    showDialog(
      context: context,
      builder: (dialogContext) => MenuSearch(
        urlIdentifier: widget.urlIdentifier,
        nutritionTargets: widget.nutritionTargets,
        onItemsAdded: (entries) {
          final lastMenuParams = {
            'urlIdentifier': widget.urlIdentifier,
            'locationName': widget.locationName,
            'nutritionTargets': widget.nutritionTargets,
          };
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => MainShell(
                navigationArgs: {
                  'foodEntries': entries,
                  'showMenuReturn': true,
                  'lastMenuParams': lastMenuParams,
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildClosedMessage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.access_time,
            size: 64,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(height: 16),
          Text(
            'This location is closed today',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Please check back during operating hours',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            '${widget.locationName} Menu',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.calendar_today),
              onPressed: () => _selectDate(context),
              tooltip: 'Select date',
            ),
          ],
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(72),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon:
                            const Icon(Icons.chevron_left, color: Colors.white),
                        onPressed: () {
                          setState(() {
                            selectedDate =
                                selectedDate.subtract(const Duration(days: 1));
                            _isLoading = true;
                            _selectedItems.clear();
                            _isMultiSelectMode = false;
                          });
                          fetchMenu();
                        },
                        tooltip: 'Previous day',
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _isSelectedDateToday
                                ? 'Today'
                                : DateFormat('EEEE, MMMM d')
                                    .format(selectedDate),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right,
                            color: Colors.white),
                        onPressed: () {
                          setState(() {
                            selectedDate =
                                selectedDate.add(const Duration(days: 1));
                            _isLoading = true;
                            _selectedItems.clear();
                            _isMultiSelectMode = false;
                          });
                          fetchMenu();
                        },
                        tooltip: 'Next day',
                      ),
                    ],
                  ),
                ),
                if (!_isClosed &&
                    _dailyMenu != null &&
                    _dailyMenu!.mealtimes.isNotEmpty &&
                    _tabController != null)
                  TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabs: _dailyMenu!.mealtimes
                        .map((meal) => Tab(text: meal.name))
                        .toList(),
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                  ),
              ],
            ),
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _isClosed
                ? _buildClosedMessage()
                : _tabController != null && _dailyMenu != null
                    ? TabBarView(
                        controller: _tabController,
                        children: _dailyMenu!.mealtimes
                            .map((meal) => MealView(
                                  meal: meal,
                                  onItemSelected: _onItemSelected,
                                  isMultiSelectMode: _isMultiSelectMode,
                                  selectedItems: _selectedItems,
                                  onQuickAddToggle: _toggleMultiSelectMode,
                                  onFindMissingItem: _openFindMissingItem,
                                  filterState: _filterState,
                                  onFilterChanged: _updateFilterState,
                                  stationFavoritesService: _stationFavoritesService,
                                ))
                            .toList(),
                      )
                    : const Center(child: Text('No menu data available')),
        floatingActionButton:
            _isMultiSelectMode && _selectedItems.isNotEmpty && !_isClosed
                ? FloatingActionButton.extended(
                    onPressed: _addSelectedItems,
                    backgroundColor: Theme.of(context).primaryColor,
                    elevation: 4,
                    label: Row(
                      children: [
                        const Icon(Icons.add),
                        const SizedBox(width: 8),
                        Text(
                          'Add ${_selectedItems.length} items',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  )
                : null,
      ),
    );
  }
}

class MenuActionBar extends StatelessWidget {
  final bool isMultiSelectMode;
  final int selectedCount;
  final VoidCallback onQuickAddToggle;
  final VoidCallback onFindMissingItem;
  final FilterState filterState;
  final VoidCallback onFilterTap;

  const MenuActionBar({
    super.key,
    required this.isMultiSelectMode,
    required this.selectedCount,
    required this.onQuickAddToggle,
    required this.onFindMissingItem,
    required this.filterState,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final hasActiveFilters = filterState.hasActiveFilters;
    final filterCount = filterState.activeFilterCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: Row(
        children: [
          ActionChip(
            avatar: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.filter_list,
                  size: 18,
                  color: hasActiveFilters ? Colors.white : primaryColor,
                ),
                if (hasActiveFilters)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$filterCount',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            label: Text(
              'Filter',
              style: TextStyle(
                color: hasActiveFilters ? Colors.white : primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            backgroundColor:
                hasActiveFilters ? primaryColor : Colors.transparent,
            side: BorderSide(color: primaryColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onPressed: onFilterTap,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ActionChip(
              avatar: Icon(
                isMultiSelectMode ? Icons.check : Icons.playlist_add_check,
                size: 18,
                color: isMultiSelectMode ? Colors.white : primaryColor,
              ),
              label: Text(
                isMultiSelectMode && selectedCount > 0
                    ? 'Quick Add ($selectedCount selected)'
                    : 'Quick Add',
                style: TextStyle(
                  color: isMultiSelectMode ? Colors.white : primaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              backgroundColor:
                  isMultiSelectMode ? primaryColor : Colors.transparent,
              side: BorderSide(color: primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onPressed: onQuickAddToggle,
            ),
          ),
          const SizedBox(width: 8),
          if (isMultiSelectMode)
            ActionChip(
              avatar: const Icon(
                Icons.close,
                size: 18,
              ),
              label: const Text(
                'Done',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              side: BorderSide(color: Colors.grey[400]!),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onPressed: onQuickAddToggle,
            )
          else
            ActionChip(
              avatar: Icon(
                Icons.history,
                size: 18,
                color: primaryColor,
              ),
              label: Text(
                'Find Item',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              backgroundColor: Colors.transparent,
              side: BorderSide(color: primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onPressed: onFindMissingItem,
            ),
        ],
      ),
    );
  }
}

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

class MealView extends StatefulWidget {
  final Meal meal;
  final Function(FoodItem) onItemSelected;
  final bool isMultiSelectMode;
  final Set<FoodItem> selectedItems;
  final VoidCallback onQuickAddToggle;
  final VoidCallback onFindMissingItem;
  final FilterState filterState;
  final ValueChanged<FilterState> onFilterChanged;
  final StationFavoritesService stationFavoritesService;

  const MealView({
    super.key,
    required this.meal,
    required this.onItemSelected,
    required this.isMultiSelectMode,
    required this.selectedItems,
    required this.onQuickAddToggle,
    required this.onFindMissingItem,
    required this.filterState,
    required this.onFilterChanged,
    required this.stationFavoritesService,
  });

  @override
  State<MealView> createState() => _MealViewState();
}

class _MealViewState extends State<MealView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final Map<String, bool> _expandedStations = {};

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FilterBottomSheet(
        currentFilters: widget.filterState,
        onFiltersChanged: widget.onFilterChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sort stations with favorites first
    final sortedStations = widget.stationFavoritesService.sortStations(widget.meal.stations);

    return widget.meal.stations.isEmpty
        ? const Center(child: Text('No items available for this meal'))
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search items...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                  ),
                ),
              ),
              MenuActionBar(
                isMultiSelectMode: widget.isMultiSelectMode,
                selectedCount: widget.selectedItems.length,
                onQuickAddToggle: widget.onQuickAddToggle,
                onFindMissingItem: widget.onFindMissingItem,
                filterState: widget.filterState,
                onFilterTap: _showFilterBottomSheet,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: sortedStations.length,
                  itemBuilder: (context, index) {
                    final station = sortedStations[index];
                    final isExpanded = _expandedStations[station.name] ?? false;
                    final hasActiveFilters =
                        widget.filterState.hasActiveFilters;
                    final filteredItems = station.items
                        .where((item) =>
                            item.name.toLowerCase().contains(_searchQuery) &&
                            widget.filterState.itemPassesFilters(item))
                        .toList();

                    if (filteredItems.isEmpty &&
                        (_searchQuery.isNotEmpty || hasActiveFilters)) {
                      return const SizedBox.shrink();
                    }

                    final isFavorite = widget.stationFavoritesService.isFavorite(station.name);

                    return Column(
                      children: [
                        StationHeader(
                          stationName: station.name,
                          itemCount: filteredItems.length,
                          isExpanded: isExpanded ||
                              _searchQuery.isNotEmpty ||
                              hasActiveFilters,
                          isFavorite: isFavorite,
                          onTap: () {
                            setState(() {
                              _expandedStations[station.name] = !isExpanded;
                            });
                          },
                          onFavoriteTap: () {
                            widget.stationFavoritesService.toggleFavorite(station.name);
                          },
                        ),
                        if (isExpanded ||
                            _searchQuery.isNotEmpty ||
                            hasActiveFilters)
                          ...filteredItems.map((item) {
                            return FoodItemCard(
                              item: item,
                              isSelected: widget.selectedItems.contains(item),
                              isMultiSelectMode: widget.isMultiSelectMode,
                              onTap: () => widget.onItemSelected(item),
                            );
                          }),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
  }
}

class StationHeader extends StatelessWidget {
  final String stationName;
  final int itemCount;
  final bool isExpanded;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;

  const StationHeader({
    super.key,
    required this.stationName,
    required this.itemCount,
    required this.isExpanded,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: isFavorite ? Colors.amber : primaryColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          stationName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor.withAlpha(26),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$itemCount items',
                          style: TextStyle(
                            color: primaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onFavoriteTap,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            isFavorite ? Icons.star : Icons.star_border,
                            color: isFavorite ? Colors.amber : Colors.grey[400],
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        isExpanded ? Icons.expand_less : Icons.expand_more,
                        color: Colors.grey[600],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FoodItemCard extends StatelessWidget {
  final FoodItem item;
  final bool isSelected;
  final bool isMultiSelectMode;
  final VoidCallback onTap;

  const FoodItemCard({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isMultiSelectMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nutrition = item.nutrition;
    final hasNutrition = nutrition != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? BorderSide(color: Theme.of(context).primaryColor, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2D3748),
                      ),
                    ),
                  ),
                  if (isMultiSelectMode)
                    Checkbox(
                      value: isSelected,
                      onChanged: (_) => onTap(),
                      activeColor: Theme.of(context).primaryColor,
                    )
                  else
                    Icon(
                      Icons.chevron_right,
                      color: Colors.grey[400],
                      size: 24,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (hasNutrition)
                Row(
                  children: [
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.local_fire_department,
                        value: '${nutrition.calories ?? 0}',
                        label: 'kcal',
                        color: AppTheme.carolinaBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.fitness_center,
                        value: '${nutrition.protein?.toStringAsFixed(0) ?? 0}g',
                        label: 'protein',
                        color: AppTheme.protein,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.bakery_dining,
                        value:
                            '${nutrition.totalCarbohydrates?.toStringAsFixed(0) ?? 0}g',
                        label: 'carbs',
                        color: AppTheme.carbs,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.water_drop,
                        value:
                            '${nutrition.totalFat?.toStringAsFixed(0) ?? 0}g',
                        label: 'fat',
                        color: AppTheme.fats,
                      ),
                    ),
                  ],
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'No nutrition data available',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 13,
                    ),
                  ),
                ),
              if (item.properties.isNotEmpty) ...[
                const SizedBox(height: 10),
                DietaryIconsRow(properties: item.properties),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class NutritionStatBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const NutritionStatBox({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(38),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color.withAlpha(230),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color.withAlpha(179),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class DietaryIconsRow extends StatelessWidget {
  final List<String> properties;

  const DietaryIconsRow({
    super.key,
    required this.properties,
  });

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

  String _findDisplayNameForProperty(String prop) {
    final normalized = _normalizeProperty(prop);
    for (final key in dietaryIconMap.keys) {
      if (_normalizeProperty(key) == normalized) {
        return key;
      }
    }
    return prop;
  }

  @override
  Widget build(BuildContext context) {
    final validProperties =
        properties.where((prop) => _findIconForProperty(prop) != null).toList();

    if (validProperties.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: validProperties.map((property) {
        final iconFile = _findIconForProperty(property)!;
        final displayName = _findDisplayNameForProperty(property);
        return Tooltip(
          message: displayName,
          child: Container(
            width: 28,
            height: 28,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              'assets/dietary-preferences/$iconFile',
              width: 20,
              height: 20,
            ),
          ),
        );
      }).toList(),
    );
  }
}

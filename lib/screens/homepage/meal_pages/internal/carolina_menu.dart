import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:carolina_calories/services/station_favorites_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../main_shell.dart';
import 'menu_search.dart';
import 'carolina_nutrition_info.dart';
import 'widgets/menu_models.dart';
import 'widgets/meal_view.dart';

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
    final entries =
        _selectedItems.map((item) => FoodEntry.fromFoodItem(item)).toList();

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
                                  stationFavoritesService:
                                      _stationFavoritesService,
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

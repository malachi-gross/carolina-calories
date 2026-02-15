import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'menu_search.dart';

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

  final Set<FoodItem> _selectedItems = {};
  bool _isAddingItems = false;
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
    fetchMenu();
  }

  @override
  void dispose() {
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
    final now = TimeOfDay.now();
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

  Future<void> _addSelectedItems() async {
    setState(() {
      _isAddingItems = true;
    });

    final entries = _selectedItems.map(_createFoodEntryFromFoodItem).toList();

    if (!mounted) return;

    final lastMenuParams = {
      'urlIdentifier': widget.urlIdentifier,
      'locationName': widget.locationName,
      'nutritionTargets': widget.nutritionTargets,
    };

    context.pushReplacement('/homepage', extra: {
      'foodEntries': entries,
      'showMenuReturn': true,
      'lastMenuParams': lastMenuParams,
    });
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

    final result = await context.push('/carolina-nutrition-info', extra: {
      'foodItem': item,
      'nutritionTargets': widget.nutritionTargets,
    });

    if (result != null && result is List<FoodEntry>) {
      final lastMenuParams = {
        'urlIdentifier': widget.urlIdentifier,
        'locationName': widget.locationName,
        'nutritionTargets': widget.nutritionTargets,
      };

      context.pushReplacement('/homepage', extra: {
        'foodEntries': result,
        'showMenuReturn': true,
        'lastMenuParams': lastMenuParams,
      });
    }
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
            if (!_isClosed && _isSelectedDateToday)
              IconButton(
                icon: Icon(_isMultiSelectMode ? Icons.check : Icons.checklist),
                onPressed: _toggleMultiSelectMode,
                tooltip: 'Toggle multi-select mode',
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
                          if (!_isSelectedDateToday)
                            const Padding(
                              padding: EdgeInsets.only(left: 8.0),
                              child: Icon(Icons.info_outline,
                                  color: Colors.white70, size: 16),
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
                                  isMultiSelectMode: _isMultiSelectMode &&
                                      _isSelectedDateToday,
                                  selectedItems: _selectedItems,
                                ))
                            .toList(),
                      )
                    : const Center(child: Text('No menu data available')),
        floatingActionButton: Stack(
          children: [
            if (!_isClosed && _isSelectedDateToday)
              Positioned(
                bottom: 16,
                right: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_isMultiSelectMode && _selectedItems.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: FloatingActionButton.extended(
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
                        ),
                      ),
                    if (!_isMultiSelectMode)
                      FloatingActionButton(
                        heroTag: 'search_historical',
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => MenuSearch(
                              urlIdentifier: widget.urlIdentifier,
                              nutritionTargets: widget.nutritionTargets,
                              onItemsAdded: (entries) {
                                final lastMenuParams = {
                                  'urlIdentifier': widget.urlIdentifier,
                                  'locationName': widget.locationName,
                                  'nutritionTargets': widget.nutritionTargets,
                                };
                                context.pushReplacement('/homepage', extra: {
                                  'foodEntries': entries,
                                  'showMenuReturn': true,
                                  'lastMenuParams': lastMenuParams,
                                });
                              },
                            ),
                          );
                        },
                        backgroundColor: Theme.of(context).primaryColor,
                        elevation: 4,
                        child: const Icon(Icons.help_outline, size: 28),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class MealView extends StatefulWidget {
  final Meal meal;
  final Function(FoodItem) onItemSelected;
  final bool isMultiSelectMode;
  final Set<FoodItem> selectedItems;

  const MealView({
    super.key,
    required this.meal,
    required this.onItemSelected,
    required this.isMultiSelectMode,
    required this.selectedItems,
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

  @override
  Widget build(BuildContext context) {
    return widget.meal.stations.isEmpty
        ? const Center(child: Text('No items available for this meal'))
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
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
                      borderRadius: BorderRadius.circular(10),
                    ),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: widget.meal.stations.length,
                  itemBuilder: (context, index) {
                    final station = widget.meal.stations[index];
                    final isExpanded = _expandedStations[station.name] ?? false;
                    final filteredItems = station.items
                        .where((item) =>
                            item.name.toLowerCase().contains(_searchQuery))
                        .toList();

                    if (filteredItems.isEmpty && _searchQuery.isNotEmpty) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      children: [
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _expandedStations[station.name] = !isExpanded;
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 16.0, horizontal: 8.0),
                            child: Row(
                              children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8.0),
                                  child: Text(
                                    station.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16),
                                  ),
                                ),
                                Icon(isExpanded
                                    ? Icons.expand_less
                                    : Icons.expand_more),
                                const Expanded(child: Divider()),
                              ],
                            ),
                          ),
                        ),
                        if (isExpanded || _searchQuery.isNotEmpty)
                          ...filteredItems.map((item) {
                            final nutrition = item.nutrition;
                            String subtitle = 'No nutrition data';
                            if (nutrition != null) {
                              subtitle =
                                  'Cals: ${nutrition.calories ?? 'N/A'}'
                                  ' | P: ${nutrition.protein ?? 'N/A'}g'
                                  ' | C: ${nutrition.totalCarbohydrates ?? 'N/A'}g'
                                  ' | F: ${nutrition.totalFat ?? 'N/A'}g';
                            }
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 8.0, vertical: 4.0),
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.0),
                              ),
                              child: ListTile(
                                title: Text(item.name),
                                subtitle: Text(subtitle),
                                trailing: widget.isMultiSelectMode
                                    ? Checkbox(
                                        value: widget.selectedItems
                                            .contains(item),
                                        onChanged: (_) =>
                                            widget.onItemSelected(item),
                                      )
                                    : const Icon(Icons.arrow_forward_ios,
                                        size: 16),
                                onTap: () => widget.onItemSelected(item),
                              ),
                            );
                          }).toList(),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
  }
}



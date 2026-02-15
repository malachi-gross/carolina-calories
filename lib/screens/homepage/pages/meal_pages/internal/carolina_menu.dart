import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'menu_search.dart';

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

    if (!mounted) return;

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

  void _openFindMissingItem() {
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

  const MenuActionBar({
    super.key,
    required this.isMultiSelectMode,
    required this.selectedCount,
    required this.onQuickAddToggle,
    required this.onFindMissingItem,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: Row(
        children: [
          Expanded(
            child: ActionChip(
              avatar: Icon(
                isMultiSelectMode ? Icons.check : Icons.playlist_add_check,
                size: 18,
                color: isMultiSelectMode ? Colors.white : primaryColor,
              ),
              label: Text(
                isMultiSelectMode
                    ? selectedCount > 0
                        ? 'Quick Add ($selectedCount selected)'
                        : 'Quick Add (tap items)'
                    : 'Quick Add Multiple',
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

class MealView extends StatefulWidget {
  final Meal meal;
  final Function(FoodItem) onItemSelected;
  final bool isMultiSelectMode;
  final Set<FoodItem> selectedItems;
  final VoidCallback onQuickAddToggle;
  final VoidCallback onFindMissingItem;

  const MealView({
    super.key,
    required this.meal,
    required this.onItemSelected,
    required this.isMultiSelectMode,
    required this.selectedItems,
    required this.onQuickAddToggle,
    required this.onFindMissingItem,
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
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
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
                        StationHeader(
                          stationName: station.name,
                          itemCount: filteredItems.length,
                          isExpanded: isExpanded || _searchQuery.isNotEmpty,
                          onTap: () {
                            setState(() {
                              _expandedStations[station.name] = !isExpanded;
                            });
                          },
                        ),
                        if (isExpanded || _searchQuery.isNotEmpty)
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
  final VoidCallback onTap;

  const StationHeader({
    super.key,
    required this.stationName,
    required this.itemCount,
    required this.isExpanded,
    required this.onTap,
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
                  color: primaryColor,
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
                      Icon(
                        Icons.restaurant_menu,
                        size: 20,
                        color: primaryColor,
                      ),
                      const SizedBox(width: 10),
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
                        color: MenuColors.calorieColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.fitness_center,
                        value: '${nutrition.protein?.toStringAsFixed(0) ?? 0}g',
                        label: 'protein',
                        color: MenuColors.proteinColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.bakery_dining,
                        value:
                            '${nutrition.totalCarbohydrates?.toStringAsFixed(0) ?? 0}g',
                        label: 'carbs',
                        color: MenuColors.carbColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NutritionStatBox(
                        icon: Icons.water_drop,
                        value: '${nutrition.totalFat?.toStringAsFixed(0) ?? 0}g',
                        label: 'fat',
                        color: MenuColors.fatColor,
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

  @override
  Widget build(BuildContext context) {
    final validProperties = properties
        .where((prop) => dietaryIconMap.containsKey(prop))
        .toList();

    if (validProperties.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: validProperties.map((property) {
        final iconFile = dietaryIconMap[property]!;
        return Tooltip(
          message: property,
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

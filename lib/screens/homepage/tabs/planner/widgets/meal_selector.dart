import 'package:flutter/material.dart';

import '../../../../../config/app_theme.dart';
import '../../../../../data/location_data.dart';
import '../../../../../models/food_entry.dart';
import '../../../../../services/firebase_menu_service.dart';

class MealSelector extends StatefulWidget {
  final String mealTime;
  final String dateStr;
  final Function(FoodEntry) onMealSelected;

  const MealSelector({
    super.key,
    required this.mealTime,
    required this.dateStr,
    required this.onMealSelected,
  });

  @override
  State<MealSelector> createState() => _MealSelectorState();
}

class _MealSelectorState extends State<MealSelector> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Currently selected location
  LocationData? _selectedLocation;
  DailyMenu? _currentMenu;
  bool _isLoadingMenu = false;
  String? _menuError;

  @override
  void initState() {
    super.initState();
    // Default to Chase
    _selectedLocation = CampusLocations.getByUrlIdentifier('chase');
    _loadMenuForSelectedLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMenuForSelectedLocation() async {
    if (_selectedLocation == null) return;

    setState(() {
      _isLoadingMenu = true;
      _menuError = null;
      _currentMenu = null;
    });

    try {
      final menu = await FirebaseMenuService.getMenu(
        _selectedLocation!.urlIdentifier,
        isStatic: _selectedLocation!.isStatic,
        date: widget.dateStr,
      );

      if (mounted) {
        setState(() {
          _currentMenu = menu;
          _isLoadingMenu = false;
          if (menu == null) {
            _menuError = 'No menu available';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMenu = false;
          _menuError = 'Error loading menu';
        });
      }
    }
  }

  void _selectLocation(LocationData location) {
    if (_selectedLocation?.urlIdentifier == location.urlIdentifier) return;

    setState(() {
      _selectedLocation = location;
      _searchController.clear();
      _searchQuery = '';
    });
    _loadMenuForSelectedLocation();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Column(
        children: [
          // Location Selector (horizontal scroll)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: CampusLocations.allLocations.length,
                itemBuilder: (context, index) {
                  final location = CampusLocations.allLocations[index];
                  final isSelected = _selectedLocation?.urlIdentifier ==
                      location.urlIdentifier;
                  return _buildLocationButton(location, isSelected);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Search Bar
          _buildSearchBar(),
          const SizedBox(height: 16),
          // Menu Items List
          Expanded(child: _buildMenuContent()),
        ],
      ),
    );
  }

  Widget _buildLocationButton(LocationData location, bool isSelected) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: ElevatedButton(
        onPressed: () => _selectLocation(location),
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected
              ? Theme.of(context).primaryColor
              : Colors.grey.shade100,
          foregroundColor: isSelected ? Colors.white : Colors.grey.shade800,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        child: Text(
          location.title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search menu items...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _searchQuery = '';
                    });
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value.toLowerCase();
          });
        },
      ),
    );
  }

  Widget _buildMenuContent() {
    if (_isLoadingMenu) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_menuError != null || _currentMenu == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.restaurant_menu, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              _menuError ?? 'No menu available',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            if (_selectedLocation != null) ...[
              const SizedBox(height: 8),
              Text(
                _selectedLocation!.isStatic
                    ? 'Static menu not found'
                    : 'No menu for ${widget.dateStr}',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return _buildDiningHallMenu();
  }

  /// Get stations for the current mealtime from DailyMenu
  List<Station> _getStationsForMealTime() {
    if (_currentMenu == null) return [];

    // For static menus, show all stations regardless of mealtime
    if (_currentMenu!.isStatic) {
      // Combine all stations from all mealtimes
      final allStations = <Station>[];
      for (final meal in _currentMenu!.mealtimes) {
        allStations.addAll(meal.stations);
      }
      return allStations;
    }

    // For daily menus, filter by mealtime
    final mealData = _currentMenu!.mealtimes
        .where((m) => m.name == widget.mealTime)
        .firstOrNull;
    return mealData?.stations ?? [];
  }

  Widget _buildDiningHallMenu() {
    final stations = _getStationsForMealTime();

    if (stations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.restaurant_menu, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No menu available for ${widget.mealTime}',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: stations.length,
      itemBuilder: (context, index) {
        final station = stations[index];
        final filteredItems = station.items
            .where((item) => item.name.toLowerCase().contains(_searchQuery))
            .toList();

        if (filteredItems.isEmpty) return const SizedBox.shrink();

        return _buildStationCard(station.name, filteredItems);
      },
    );
  }

  Widget _buildStationCard(String station, List<FoodItem> items) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        key: ValueKey('${_selectedLocation?.urlIdentifier}-$station'),
        shape: const Border(),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.restaurant,
                size: 20,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                station,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        children: items
            .map((item) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  title: Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 15,
                    ),
                  ),
                  subtitle: item.nutrition != null
                      ? Text(
                          '${item.nutrition!.calories ?? 0} kcal • ${item.nutrition!.protein?.round() ?? 0}g protein • ${item.nutrition!.totalCarbohydrates?.round() ?? 0}g carbs • ${item.nutrition!.totalFat?.round() ?? 0}g fat',
                          style: const TextStyle(
                            color: AppTheme.carolinaBlue,
                          ),
                        )
                      : null,
                  trailing: const Icon(
                    Icons.add_circle_outline,
                    color: Colors.grey,
                  ),
                  onTap: () {
                    final foodEntry = FoodEntry.fromFoodItem(item);
                    widget.onMealSelected(foodEntry);
                  },
                ))
            .toList(),
      ),
    );
  }
}

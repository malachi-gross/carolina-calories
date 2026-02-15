import 'package:flutter/material.dart';

import '../../../../config/app_theme.dart';
import '../../../../models/food_entry.dart';
import '../../../../models/menu_models/bojangles_model.dart';
import '../../../../models/menu_models/chick_fil_a_model.dart';
import '../../../../models/menu_models/subway_model.dart';
import '../../../../services/firebase_menu_service.dart';

class MealSelector extends StatefulWidget {
  final String mealTime;
  final String dateStr;
  final Map<String, DailyMenu?> diningHallMenus;
  final Function(FoodEntry) onMealSelected;

  const MealSelector({
    super.key,
    required this.mealTime,
    required this.dateStr,
    required this.diningHallMenus,
    required this.onMealSelected,
  });

  @override
  State<MealSelector> createState() => _MealSelectorState();
}

class _MealSelectorState extends State<MealSelector> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedVenue = 'Chase';

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    // Move the GestureDetector to wrap the entire widget
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Column(
        children: [
          // Venue Selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ..._buildDiningHallButtons(),
                  ..._buildExternalVenueButtons(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Search Bar
          _buildSearchBar(),
          const SizedBox(height: 16),
          // Menu Items List
          Expanded(
            child: _selectedVenue == 'Chase' || _selectedVenue == 'Top of Lenoir'
                ? _buildDiningHallMenu()
                : _buildExternalMenu(),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDiningHallButtons() {
    return widget.diningHallMenus.keys.map((venue) {
      final isSelected = _selectedVenue == venue;
      return _buildVenueButton(venue, isSelected);
    }).toList();
  }

  List<Widget> _buildExternalVenueButtons() {
    return ['Chick-fil-A', 'Subway', 'Bojangles'].map((venue) {
      final isSelected = _selectedVenue == venue;
      return _buildVenueButton(venue, isSelected);
    }).toList();
  }

  Widget _buildVenueButton(String venue, bool isSelected) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: ElevatedButton(
        onPressed: () => setState(() => _selectedVenue = venue),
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
          venue,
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

  Widget _buildExternalMenu() {
    Map<String, Map<String, List<FoodEntry>>> currentMenu;
    switch (_selectedVenue) {
      case 'Chick-fil-A':
        currentMenu = chickFilAMenu;
        break;
      case 'Subway':
        currentMenu = subwayMenu;
        break;
      case 'Bojangles':
        currentMenu = bojanglesMenu;
        break;
      default:
        return const Center(child: Text('Menu not available'));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: currentMenu.length,
      itemBuilder: (context, index) {
        final category = currentMenu.keys.elementAt(index);
        final subcategories = currentMenu[category] ?? {};

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ExpansionTile(
            key: ValueKey('$_selectedVenue-$category'),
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
                Text(
                  category,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            children: subcategories.entries.map((subcategory) {
              final items = subcategory.value;
              final filteredItems = items
                  .where((item) =>
                      item.foodItem.toLowerCase().contains(_searchQuery))
                  .toList();

              if (filteredItems.isEmpty) return const SizedBox.shrink();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: filteredItems
                    .map((item) => ListTile(
                          title: Text(item.foodItem),
                          subtitle: Text(
                            '${item.calories.round()} kcal • ${item.protein.round()}g protein',
                            style: const TextStyle(
                              color: AppTheme.carolinaBlue,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.add_circle_outline,
                            color: Colors.grey,
                          ),
                          onTap: () => widget.onMealSelected(item),
                        ))
                    .toList(),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  /// Get stations for the current mealtime from DailyMenu
  List<Station> _getStationsForMealTime() {
    final dailyMenu = widget.diningHallMenus[_selectedVenue];
    if (dailyMenu == null) return [];

    final mealData = dailyMenu.mealtimes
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

  /// Create FoodEntry from FoodItem with cached nutrition data
  FoodEntry _createFoodEntryFromItem(FoodItem item) {
    final nutrition = item.nutrition;
    return FoodEntry(
      foodItem: item.name,
      calories: nutrition?.calories?.toDouble() ?? 0,
      protein: nutrition?.protein ?? 0,
      carbs: nutrition?.totalCarbohydrates ?? 0,
      fat: nutrition?.totalFat ?? 0,
      saturatedFat: nutrition?.saturatedFat ?? 0,
      transFat: nutrition?.transFat ?? 0,
      cholesterol: nutrition?.cholesterol ?? 0,
      fiber: nutrition?.dietaryFiber ?? 0,
      sugar: nutrition?.sugars ?? 0,
      sodium: nutrition?.sodium ?? 0,
    );
  }

  Widget _buildStationCard(String station, List<FoodItem> items) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        key: ValueKey('$_selectedVenue-$station'),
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
                          '${item.nutrition!.calories ?? 0} kcal • ${item.nutrition!.protein?.round() ?? 0}g protein',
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
                    final foodEntry = _createFoodEntryFromItem(item);
                    widget.onMealSelected(foodEntry);
                  },
                ))
            .toList(),
      ),
    );
  }

}

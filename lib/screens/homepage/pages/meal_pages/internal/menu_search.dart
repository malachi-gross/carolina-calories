import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';

class MenuSearch extends StatefulWidget {
  final String urlIdentifier;
  final Map<String, dynamic>? nutritionTargets;
  final Function(List<FoodEntry>) onItemsAdded;

  const MenuSearch({
    super.key,
    required this.urlIdentifier,
    required this.nutritionTargets,
    required this.onItemsAdded,
  });

  @override
  State<MenuSearch> createState() => _MenuSearchState();
}

class _MenuSearchState extends State<MenuSearch> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  List<FoundItemData> _foundItems = [];
  final Set<FoundItemData> _selectedItems = {};

  Future<void> _searchHistoricalMenus(String query) async {
    if (!mounted) return;
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _foundItems = [];
    });

    try {
      final now = DateTime.now();

      for (var i = 1; i <= 7; i++) {
        if (!mounted) return;
        final date = now.subtract(Duration(days: i));
        final dateStr = DateFormat('yyyy-MM-dd').format(date);

        final dailyMenu = await FirebaseMenuService.getMenuData(
          widget.urlIdentifier,
          dateStr,
        );

        if (dailyMenu != null) {
          for (var meal in dailyMenu.mealtimes) {
            for (var station in meal.stations) {
              for (var item in station.items) {
                if (!mounted) return;
                if (item.name.toLowerCase().contains(query.toLowerCase()) &&
                    !_foundItems.any((existing) => existing.foodItem.name == item.name)) {
                  setState(() {
                    _foundItems.add(FoundItemData(
                      foodItem: item,
                      date: dateStr,
                    ));
                  });
                }
              }
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error searching historical menus')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  void _toggleItemSelection(FoundItemData item) {
    if (!mounted) return;
    setState(() {
      if (_selectedItems.contains(item)) {
        _selectedItems.remove(item);
      } else {
        _selectedItems.add(item);
      }
    });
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

  void _addSelectedItems() {
    if (_selectedItems.isEmpty) return;

    final entries = _selectedItems.map((item) {
      return _createFoodEntryFromItem(item.foodItem);
    }).toList();

    Navigator.of(context).pop();
    widget.onItemsAdded(entries);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.history,
                      color: Theme.of(context).primaryColor,
                      size: 28,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Don\'t see an item?',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Find items from previous days',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: Colors.grey[600],
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.grey[200],
                        padding: const EdgeInsets.all(8),
                      ),
                    ),
                  ],
                ),
              ),

              // Search Bar with Button
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search item...',
                          prefixIcon: Icon(
                            Icons.search,
                            color: Theme.of(context).primaryColor,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _foundItems = []);
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Theme.of(context).primaryColor,
                              width: 2,
                            ),
                          ),
                        ),
                        onSubmitted: _searchHistoricalMenus,
                        textInputAction: TextInputAction.search,
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () =>
                          _searchHistoricalMenus(_searchController.text),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 24,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        backgroundColor: Theme.of(context).primaryColor,
                      ),
                      child: Text(
                        'Search',
                        style: TextStyle(
                          color: Theme.of(context)
                                      .primaryColor
                                      .computeLuminance() >
                                  0.5
                              ? Colors.black
                              : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Results Area
              if (_isSearching)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_foundItems.isNotEmpty)
                Flexible(
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 400),
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(8),
                      shrinkWrap: true,
                      itemCount: _foundItems.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = _foundItems[index];
                        final nutrition = item.foodItem.nutrition;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          title: Text(
                            item.foodItem.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w500),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (nutrition != null)
                                Text(
                                  '${nutrition.calories ?? 0} kcal • ${nutrition.protein?.round() ?? 0}g protein',
                                  style: TextStyle(
                                    color: Theme.of(context).primaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    size: 14,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Found on ${item.date}',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: Checkbox(
                            value: _selectedItems.contains(item),
                            onChanged: (_) => _toggleItemSelection(item),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          onTap: () => _toggleItemSelection(item),
                        );
                      },
                    ),
                  ),
                )
              else if (_searchController.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 48,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No items found in the past week\'s menus',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),

              // Action Buttons
              if (_selectedItems.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Colors.grey[200]!),
                    ),
                  ),
                  child: ElevatedButton(
                    onPressed: _addSelectedItems,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Add ${_selectedItems.length} ${_selectedItems.length == 1 ? 'item' : 'items'}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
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

/// Data class to hold found menu item with its FoodItem and date
class FoundItemData {
  final FoodItem foodItem;
  final String date;

  FoundItemData({
    required this.foodItem,
    required this.date,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FoundItemData &&
          runtimeType == other.runtimeType &&
          foodItem.name == other.foodItem.name &&
          date == other.date;

  @override
  int get hashCode => Object.hash(foodItem.name, date);

  @override
  String toString() =>
      'FoundItemData(name: ${foodItem.name}, date: $date)';
}

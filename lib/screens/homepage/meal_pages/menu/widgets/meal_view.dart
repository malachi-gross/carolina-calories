import 'package:flutter/material.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:carolina_calories/services/station_favorites_service.dart';
import 'menu_models.dart';
import 'menu_action_bar.dart';
import 'filter_bottom_sheet.dart';
import 'station_header.dart';
import 'food_item_card.dart';

/// View displaying all food items for a meal period.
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
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FilterBottomSheet(
        currentFilters: widget.filterState,
        onFiltersChanged: widget.onFilterChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedStations =
        widget.stationFavoritesService.sortStations(widget.meal.stations);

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

                    final shouldForceExpand =
                        _searchQuery.isNotEmpty || hasActiveFilters;

                    final filteredItems = station.items
                        .where((item) =>
                            item.name.toLowerCase().contains(_searchQuery) &&
                            widget.filterState.itemPassesFilters(item))
                        .toList();

                    if (filteredItems.isEmpty &&
                        (_searchQuery.isNotEmpty || hasActiveFilters)) {
                      return const SizedBox.shrink();
                    }

                    final isFavorite =
                        widget.stationFavoritesService.isFavorite(station.name);

                    final isOpen = isExpanded || shouldForceExpand;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StationHeader(
                          stationName: station.name,
                          itemCount: filteredItems.length,
                          isExpanded: isOpen,
                          isFavorite: isFavorite,
                          onTap: () {
                            setState(() {
                              _expandedStations[station.name] = !isExpanded;
                            });
                          },
                          onFavoriteTap: () {
                            widget.stationFavoritesService
                                .toggleFavorite(station.name);
                          },
                        ),
                        if (isOpen)
                          ...filteredItems.asMap().entries.map((entry) {
                            final itemIndex = entry.key;
                            final item = entry.value;

                            return TweenAnimationBuilder<double>(
                              key: ValueKey('${station.name}_${item.name}'),
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(
                                  milliseconds: 250 + (itemIndex * 40)),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(0, (1 - value) * 20),
                                    child: child,
                                  ),
                                );
                              },
                              child: FoodItemCard(
                                item: item,
                                isSelected: widget.selectedItems.contains(item),
                                isMultiSelectMode: widget.isMultiSelectMode,
                                onTap: () => widget.onItemSelected(item),
                              ),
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

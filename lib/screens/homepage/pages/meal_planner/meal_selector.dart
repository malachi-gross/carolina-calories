import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../config/app_theme.dart';
import '../../../../models/food_entry.dart';
import '../../../../models/menu_models/bojangles_model.dart';
import '../../../../models/menu_models/chick_fil_a_model.dart';
import '../../../../models/menu_models/subway_model.dart';

class MealSelector extends StatefulWidget {
  final String mealTime;
  final String dateStr;
  final Map<String, Map<String, Map<String, List<String>>>> diningHallMenus;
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
  String _selectedItem = '';
  String _searchQuery = '';
  bool _isLoadingNutrition = false;
  late WebViewController _webViewController;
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
            child: Stack(
              children: [
                _selectedVenue == 'Chase' || _selectedVenue == 'Top of Lenoir'
                    ? _buildDiningHallMenu()
                    : _buildExternalMenu(),
                if (_isLoadingNutrition) _buildLoadingOverlay(),
                if (_selectedVenue == 'Chase' ||
                    _selectedVenue == 'Top of Lenoir')
                  _buildHiddenWebView(),
              ],
            ),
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
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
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

  // Existing methods remain the same
  Widget _buildDiningHallMenu() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount:
          (widget.diningHallMenus[_selectedVenue]?[widget.mealTime]?.length ??
              0),
      itemBuilder: (context, index) {
        final stations =
            widget.diningHallMenus[_selectedVenue]?[widget.mealTime] ?? {};
        final station = stations.keys.elementAt(index);
        final items = stations[station] ?? [];
        final filteredItems = items
            .where((item) => item.toLowerCase().contains(_searchQuery))
            .toList();

        if (filteredItems.isEmpty) return const SizedBox.shrink();

        return _buildStationCard(station, filteredItems);
      },
    );
  }

  Widget _buildStationCard(String station, List<String> items) {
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
                color: Theme.of(context).primaryColor.withOpacity(0.1),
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
                    item,
                    style: const TextStyle(
                      fontSize: 15,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.add_circle_outline,
                    color: Colors.grey,
                  ),
                  onTap: () => _fetchNutritionInfo(
                    item,
                    _selectedVenue.toLowerCase().replaceAll(' ', '-'),
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black45,
      child: Center(
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  'Loading nutrition information...',
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHiddenWebView() {
    return Opacity(
      opacity: 0,
      child: SizedBox(
        height: 1,
        width: 1,
        child: WebView(
          initialUrl:
              'https://dining.unc.edu/locations/chase/?date=${widget.dateStr}',
          javascriptMode: JavascriptMode.unrestricted,
          onWebViewCreated: (controller) {
            _webViewController = controller;
          },
          javascriptChannels: {
            _createJavaScriptChannel(context),
          },
        ),
      ),
    );
  }

  Future<void> _fetchNutritionInfo(
      String selectedItem, String diningHall) async {
    setState(() {
      _isLoadingNutrition = true;
      _selectedItem = selectedItem;
    });

    await _webViewController.loadUrl(
      'https://dining.unc.edu/locations/$diningHall/?date=${widget.dateStr}',
    );

    // Wait for page to load before executing JavaScript
    await Future.delayed(const Duration(seconds: 1));

    await _webViewController.runJavascript('''
      const menuItems = document.querySelectorAll("li.menu-item-li a");
      let foundItem = null;

      for (let item of menuItems) {
        if (item.textContent.trim().includes("$selectedItem")) {
          foundItem = item;
          break;
        }
      }

      if (foundItem) {
        foundItem.click();
        
        setTimeout(() => {
          const nutritionSlider = document.querySelector("#nutrition-slider");
          if (nutritionSlider) {
            const nutritionFacts = [];
            const nutritionRows = nutritionSlider.querySelectorAll(".nutrition-facts-table tr");
            
            nutritionRows.forEach(row => {
              const label = row.querySelector("th")?.textContent.trim();
              
              if (label != null) {
                  nutritionFacts.push(label);
              }
            });

            if (Object.keys(nutritionFacts).length === 0) {
              NutritionInfoChannel.postMessage(JSON.stringify({error: "No nutrition info found."}));
            } else {
              NutritionInfoChannel.postMessage(JSON.stringify(nutritionFacts));
            }
          } else {
            NutritionInfoChannel.postMessage(JSON.stringify({error: "Nutrition info not found."}));
          }
        }, 1000);
      } else {
        NutritionInfoChannel.postMessage(JSON.stringify({error: "Menu item not found."}));
      }
    ''');
  }

  JavascriptChannel _createJavaScriptChannel(BuildContext context) {
    return JavascriptChannel(
      name: 'NutritionInfoChannel',
      onMessageReceived: (JavascriptMessage message) {
        var data = json.decode(message.message);

        if (data is List) {
          Map<String, String> nutritionInfo = {};
          String dataString = data.join(', ');
          List<String> entries = dataString.split(', ');

          for (var entry in entries) {
            final match = RegExp(r'(.+?)\s+(\d+.*)').firstMatch(entry);
            if (match != null) {
              String nutrient = match.group(1)!.trim();
              String value = match.group(2)!.trim();
              nutritionInfo[nutrient] = value;
            }
          }

          _createFoodEntryFromNutrition(nutritionInfo);
        }
        setState(() {
          _isLoadingNutrition = false;
        });
      },
    );
  }

  void _createFoodEntryFromNutrition(Map<String, String> nutritionInfo) {
    String findValue(String nutrient) {
      final value = nutritionInfo[nutrient] ?? '0';
      return value;
    }

    double parseNutrientValue(String nutrient) {
      final value = findValue(nutrient).split(' ').first;
      final parsed = double.tryParse(value) ?? 0;
      return parsed;
    }

    final foodEntry = FoodEntry(
      foodItem: _selectedItem,
      calories: parseNutrientValue('Calories'),
      protein: parseNutrientValue('Protein'),
      carbs: parseNutrientValue('Total Carbohydrate'),
      fat: parseNutrientValue('Total Fat'),
      saturatedFat: parseNutrientValue('Saturated Fat'),
      transFat: parseNutrientValue('Trans Fat'),
      cholesterol: parseNutrientValue('Cholesterol'),
      fiber: parseNutrientValue('Dietary Fiber'),
      sugar: parseNutrientValue('Sugars'),
      calcium: parseNutrientValue('Calcium'),
      iron: parseNutrientValue('Iron'),
      potassium: parseNutrientValue('Potassium'),
      vitaminD: parseNutrientValue('Vitamin D'),
      sodium: parseNutrientValue('Sodium'),
    );

    widget.onMealSelected(foodEntry);
  }
}

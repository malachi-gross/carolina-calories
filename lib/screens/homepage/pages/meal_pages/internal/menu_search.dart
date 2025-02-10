import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html;
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
  bool _isAddingItems = false;
  List<MenuItemData> _foundItems = [];
  Set<MenuItemData> _selectedItems = {};
  late WebViewController _controller;
  Map<String, String> nutritionInfo = {};
  List<FoodEntry> foodEntries = [];
  String currentMenuUrl = '';

  Future<void> _searchHistoricalMenus(String query) async {
    print('Starting historical menu search for query: $query');
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _foundItems = [];
    });

    try {
      final now = DateTime.now();
      print(
          'Searching through last 7 days from: ${DateFormat('yyyy-MM-dd').format(now)}');

      for (var i = 1; i <= 7; i++) {
        final date = now.subtract(Duration(days: i));
        final dateStr = DateFormat('yyyy-MM-dd').format(date);
        final menuUrl =
            'https://dining.unc.edu/locations/${widget.urlIdentifier}/?date=$dateStr';
        print('Searching menu for date: $dateStr');
        print('URL: $menuUrl');

        final response = await http.get(Uri.parse(menuUrl));
        print('Response status code: ${response.statusCode}');

        if (response.statusCode == 200) {
          var document = html.parse(response.body);
          var menuItems = document.querySelectorAll('li.menu-item-li a');
          print('Found ${menuItems.length} total menu items for $dateStr');

          for (var item in menuItems) {
            final itemText = item.text.trim();
            if (itemText.toLowerCase().contains(query.toLowerCase()) &&
                !_foundItems
                    .any((existingItem) => existingItem.name == itemText)) {
              print('Match found: $itemText on $dateStr');
              setState(() {
                _foundItems.add(MenuItemData(
                  name: itemText,
                  date: dateStr,
                  menuUrl: menuUrl,
                ));
              });
            }
          }
        }
      }
      print('Search completed. Total matches found: ${_foundItems.length}');
    } catch (e) {
      print('Error during search: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error searching historical menus')),
      );
    } finally {
      setState(() {
        _isSearching = false;
      });
    }
  }

  void _toggleItemSelection(MenuItemData item) {
    print('Toggling selection for item: ${item.name}');
    setState(() {
      if (_selectedItems.contains(item)) {
        _selectedItems.remove(item);
        print('Item removed from selection');
      } else {
        _selectedItems.add(item);
        print('Item added to selection');
      }
    });
    print('Current selected items count: ${_selectedItems.length}');
  }

  Future<void> _addSelectedItems() async {
    print('Starting to add selected items. Count: ${_selectedItems.length}');
    if (_selectedItems.isEmpty) return;

    setState(() {
      _isAddingItems = true;
      foodEntries = [];
    });

    final itemsToProcess = Set<MenuItemData>.from(_selectedItems);
    print('Items to process: ${itemsToProcess.map((e) => e.name).join(", ")}');
    final completer = Completer<void>();
    var checkCount = 0;

    Timer.periodic(const Duration(milliseconds: 500), (timer) {
      checkCount++;
      print(
          'Check count: $checkCount, Remaining items: ${_selectedItems.length}');
      if (_selectedItems.isEmpty || checkCount > 60) {
        print('Processing complete or timeout reached');
        timer.cancel();
        completer.complete();
      }
    });

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Processing ${itemsToProcess.length} items...',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (_selectedItems.isNotEmpty) {
      final firstItem = _selectedItems.first;
      currentMenuUrl = firstItem.menuUrl;
      print('Setting WebView URL to: $currentMenuUrl');
    }

    await completer.future;

    setState(() {
      _isAddingItems = false;
    });

    if (!mounted) return;
    Navigator.of(context).pop();
    Navigator.of(context).pop();

    print('Processing completed. Total food entries: ${foodEntries.length}');
    widget.onItemsAdded(foodEntries);
  }

  JavascriptChannel _createJavaScriptChannel(BuildContext context) {
    return JavascriptChannel(
      name: 'NutritionInfoChannel',
      onMessageReceived: (JavascriptMessage message) {
        print('Received JavaScript message: ${message.message}');
        try {
          final data = json.decode(message.message);
          print('Decoded JSON data: $data');

          if (data is Map && data.containsKey('error')) {
            print('Error in JavaScript response: ${data['error']}');
            _handleFailedItem();
            return;
          }

          if (data is List) {
            print('Processing nutrition data list');
            _processNutritionData(data);
          } else {
            print('Unexpected data format received: ${data.runtimeType}');
            _handleFailedItem();
          }
        } catch (e) {
          print('Error processing JavaScript message: $e');
          _handleFailedItem();
        }
      },
    );
  }

  void _processNutritionData(List data) {
    print('Processing nutrition data: $data');
    setState(() {
      String dataString = data.join(', ');
      List<String> entries = dataString.split(', ');
      nutritionInfo.clear();

      for (var entry in entries) {
        final match = RegExp(r'(.+?)\s+(\d+.*)').firstMatch(entry);
        if (match != null) {
          String nutrient = match.group(1)!.trim();
          String value = match.group(2)!.trim();
          nutritionInfo[nutrient] = value;
          print('Parsed nutrition info: $nutrient = $value');
        }
      }
      _createAndAddFoodEntry();
    });
  }

  void _handleFailedItem() {
    print('Handling failed item');
    if (_selectedItems.isNotEmpty) {
      final failedItem = _selectedItems.first;
      print('Failed item: ${failedItem.name}');
      setState(() {
        _selectedItems.remove(failedItem);
      });

      if (_selectedItems.isNotEmpty) {
        final nextItem = _selectedItems.first;
        print('Moving to next item: ${nextItem.name}');
        currentMenuUrl = nextItem.menuUrl;
        print('Updating WebView URL to: $currentMenuUrl');
        _controller.loadUrl(currentMenuUrl);
        nutritionInfo.clear();
      }
    }
  }

  void _createAndAddFoodEntry() {
    if (_selectedItems.isEmpty) return;

    final currentItem = _selectedItems.first;
    print('Creating food entry for: ${currentItem.name}');

    final foodEntry = FoodEntry(
      foodItem: currentItem.name,
      calories: double.parse(
          (double.tryParse(_findValue('Calories')) ?? 0).toStringAsFixed(1)),
      protein: double.parse(
          (double.tryParse(_findValue('Protein').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      carbs: double.parse(
          (double.tryParse(_findValue('Total Carbohydrate').split(' ').first) ??
                  0)
              .toStringAsFixed(1)),
      fat: double.parse(
          (double.tryParse(_findValue('Total Fat').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      saturatedFat: double.parse(
          (double.tryParse(_findValue('Saturated Fat').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      transFat: double.parse(
          (double.tryParse(_findValue('Trans Fat').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      cholesterol: double.parse(
          (double.tryParse(_findValue('Cholesterol').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      fiber: double.parse(
          (double.tryParse(_findValue('Dietary Fiber').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      sugar: double.parse(
          (double.tryParse(_findValue('Sugars').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      calcium: double.parse(
          (double.tryParse(_findValue('Calcium').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      iron: double.parse(
          (double.tryParse(_findValue('Iron').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      potassium: double.parse(
          (double.tryParse(_findValue('Potassium').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      vitaminD: double.parse(
          (double.tryParse(_findValue('Vitamin D').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      sodium: double.parse(
          (double.tryParse(_findValue('Sodium').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
    );

    print('Created food entry: ${foodEntry.toString()}');
    foodEntries.add(foodEntry);
    _selectedItems.remove(currentItem);
    print('Remaining items to process: ${_selectedItems.length}');

    if (_selectedItems.isNotEmpty) {
      final nextItem = _selectedItems.first;
      print('Moving to next item: ${nextItem.name}');
      currentMenuUrl = nextItem.menuUrl;
      print('Updating WebView URL to: $currentMenuUrl');
      _controller.loadUrl(currentMenuUrl);
      nutritionInfo.clear();
    }
  }

  String _findValue(String nutrient) {
    final value = nutritionInfo[nutrient] ?? '';
    print('Looking up $nutrient: $value');
    return value;
  }

  void _fetchNutritionInfo(MenuItemData selectedItem) async {
    print('Fetching nutrition info for: ${selectedItem.name}');
    print('Current menu URL: $currentMenuUrl');
    try {
      final escapedItem =
          selectedItem.name.replaceAll('"', '\\"').replaceAll("'", "\\'");
      print('Escaped item name: $escapedItem');

      await _controller.runJavascript('''
      (async function() {
        try {
          console.log('Starting nutrition info fetch for: $escapedItem');
          const menuItems = Array.from(document.querySelectorAll("li.menu-item-li a"));
          console.log('Found menu items:', menuItems.length);
          
          const foundItem = menuItems.find(item => 
            item.textContent.trim().includes("$escapedItem")
          );
          
          if (!foundItem) {
            console.log('Menu item not found');
            NutritionInfoChannel.postMessage(JSON.stringify({error: "Menu item not found"}));
            return;
          }
          
          console.log('Found matching menu item');
          foundItem.click();
          await new Promise(resolve => setTimeout(resolve, 1000));
          
          const nutritionSlider = document.querySelector("#nutrition-slider");
          if (!nutritionSlider) {
            console.log('Nutrition slider not found');
            NutritionInfoChannel.postMessage(JSON.stringify({error: "Nutrition info not found"}));
            return;
          }
          
          const nutritionFacts = [];
          const nutritionRows = nutritionSlider.querySelectorAll(".nutrition-facts-table tr");
          console.log('Found nutrition rows:', nutritionRows.length);
          
          nutritionRows.forEach(row => {
            const label = row.querySelector("th")?.textContent?.trim();
            if (label) {
              nutritionFacts.push(label);
            }
          });
          
          if (nutritionFacts.length === 0) {
            console.log('No nutrition facts found');
            NutritionInfoChannel.postMessage(JSON.stringify({error: "No nutrition info found"}));
            return;
          }
          
          console.log('Sending nutrition facts:', nutritionFacts);
          NutritionInfoChannel.postMessage(JSON.stringify(nutritionFacts));
        } catch (error) {
          console.error('Error:', error);
          NutritionInfoChannel.postMessage(JSON.stringify({error: error.toString()}));
        }
      })();
    ''');
    } catch (e) {
      print('Error executing JavaScript: $e');
      _handleFailedItem();
    }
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
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Hidden WebView for data fetching
              if (_isAddingItems)
                Opacity(
                  opacity: 0,
                  child: SizedBox(
                    height: 1,
                    width: 1,
                    child: WebView(
                      initialUrl: currentMenuUrl,
                      javascriptMode: JavascriptMode.unrestricted,
                      onWebViewCreated: (controller) {
                        _controller = controller;
                      },
                      onPageFinished: (url) {
                        if (_selectedItems.isNotEmpty) {
                          _fetchNutritionInfo(_selectedItems.first);
                        }
                      },
                      javascriptChannels: <JavascriptChannel>{
                        _createJavaScriptChannel(context),
                      },
                    ),
                  ),
                ),

              // Main Content
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withOpacity(0.1),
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
                                'Search Past Menus',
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
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w500),
                              ),
                              subtitle: Row(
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
            ],
          ),
        ),
      ),
    );
  }
}

// Data class to hold menu item information
class MenuItemData {
  final String name;
  final String date;
  final String menuUrl;

  MenuItemData({
    required this.name,
    required this.date,
    required this.menuUrl,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MenuItemData &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          date == other.date &&
          menuUrl == other.menuUrl;

  @override
  int get hashCode => Object.hash(name, date, menuUrl);

  @override
  String toString() =>
      'MenuItemData(name: $name, date: $date, menuUrl: $menuUrl)';
}

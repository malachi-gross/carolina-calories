import 'dart:async';
import 'dart:convert';

import 'package:carolina_calories/models/food_entry.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html;
import 'package:webview_flutter/webview_flutter.dart';

class MealTime {
  final String name;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final String originalText;

  MealTime({
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.originalText,
  });

  bool isCurrentlyActive() {
    final now = TimeOfDay.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;

    final isActive =
        currentMinutes >= startMinutes && currentMinutes <= endMinutes;
    return isActive;
  }
}

class CarolinaMenu extends StatefulWidget {
  final String menuUrl;
  final String locationName;
  final Map<String, dynamic>? nutritionTargets;

  const CarolinaMenu({
    super.key,
    required this.menuUrl,
    required this.locationName,
    required this.nutritionTargets,
  });

  @override
  State<CarolinaMenu> createState() => _CarolinaMenuState();
}

class _CarolinaMenuState extends State<CarolinaMenu>
    with SingleTickerProviderStateMixin {
  List<MealTime> mealTimes = [];
  Map<String, Map<String, List<String>>> mealItems = {};
  late TabController _tabController;
  bool _isMultiSelectMode = false;

  late WebViewController _controller;
  final Set<String> _selectedItems = {};
  Map<String, String> nutritionInfo = {};
  List<FoodEntry> foodEntries = [];
  bool _isAddingItems = false;

  @override
  void initState() {
    super.initState();
    fetchMenu();
  }

  TimeOfDay? _parseTimeString(String timeStr) {
    timeStr = timeStr.toLowerCase().trim();
    final isPM = timeStr.contains('pm');
    timeStr = timeStr.replaceAll('am', '').replaceAll('pm', '').trim();

    try {
      if (timeStr.contains(':')) {
        final parts = timeStr.split(':');
        var hour = int.parse(parts[0]);
        final minute = int.parse(parts[1]);

        if (isPM && hour != 12) {
          hour += 12;
        } else if (!isPM && hour == 12) {
          hour = 0;
        }

        return TimeOfDay(hour: hour, minute: minute);
      } else {
        var hour = int.parse(timeStr);
        if (isPM && hour != 12) {
          hour += 12;
        } else if (!isPM && hour == 12) {
          hour = 0;
        }
        return TimeOfDay(hour: hour, minute: 0);
      }
    } catch (e) {
      return null;
    }
  }

  MealTime? _parseMealTimeString(String text) {
    final timeRegex = RegExp(r'(.*?)\s*\((.*?)-(.*?)\)');
    final match = timeRegex.firstMatch(text);

    if (match != null) {
      final mealName = match.group(1)?.trim();
      final startTimeStr = match.group(2)?.trim();
      final endTimeStr = match.group(3)?.trim();

      if (mealName != null && startTimeStr != null && endTimeStr != null) {
        final startTime = _parseTimeString(startTimeStr);
        final endTime = _parseTimeString(endTimeStr);

        if (startTime != null && endTime != null) {
          return MealTime(
            name: mealName,
            startTime: startTime,
            endTime: endTime,
            originalText: text,
          );
        }
      }
    }
    return null;
  }

  int _findCurrentMealIndex() {
    for (int i = 0; i < mealTimes.length; i++) {
      if (mealTimes[i].isCurrentlyActive()) {
        return i;
      }
    }

    final now = TimeOfDay.now();
    final currentMinutes = now.hour * 60 + now.minute;

    int nextMealIndex = 0;
    int minDifference = 24 * 60;

    for (int i = 0; i < mealTimes.length; i++) {
      final startMinutes =
          mealTimes[i].startTime.hour * 60 + mealTimes[i].startTime.minute;
      var difference = startMinutes - currentMinutes;

      if (difference < 0) {
        difference += 24 * 60;
      }

      if (difference < minDifference) {
        minDifference = difference;
        nextMealIndex = i;
      }
    }

    return nextMealIndex;
  }

  Future<void> fetchMenu() async {
    final response = await http.get(Uri.parse(widget.menuUrl));

    if (response.statusCode == 200) {
      var document = html.parse(response.body);

      var mealDivs = document.querySelectorAll('div.c-tabs-nav button div');

      List<MealTime> parsedMealTimes = [];

      for (var div in mealDivs) {
        final mealText = div.text.trim();
        final mealTime = _parseMealTimeString(mealText);
        if (mealTime != null) {
          parsedMealTimes.add(mealTime);
        }
      }

      setState(() {
        mealTimes = parsedMealTimes;
      });

      _tabController = TabController(
        length: mealTimes.length,
        vsync: this,
        initialIndex: _findCurrentMealIndex(),
      );

      var mealSections = document.querySelectorAll('div.c-tab');

      for (var i = 0; i < mealTimes.length; i++) {
        var mealName = mealTimes[i].originalText;
        var mealSection = mealSections[i];
        mealItems[mealName] = {};

        var stations = mealSection.querySelectorAll('div.menu-station');

        for (var station in stations) {
          var stationName = station
                  .querySelector('button.toggle-menu-station-data')
                  ?.text
                  .trim() ??
              '';

          var mealItemsList = station.querySelectorAll('li.menu-item-li a');
          List<String> items =
              mealItemsList.map((item) => item.text.trim()).toList();

          setState(() {
            if (items.isNotEmpty) {
              mealItems[mealName]![stationName] = items;
            }
          });
        }
      }
    } else {}
  }

  void _toggleMultiSelectMode() {
    setState(() {
      _isMultiSelectMode = !_isMultiSelectMode;
      if (!_isMultiSelectMode) {
        _selectedItems.clear();
      }
    });
  }

  void _toggleItemSelection(String itemName) {
    setState(() {
      if (_selectedItems.contains(itemName)) {
        _selectedItems.remove(itemName);
      } else {
        _selectedItems.add(itemName);
      }
      print('Total selected items: ${_selectedItems.length}');
    });
  }

  Future<void> _addSelectedItems() async {
    print('Starting to add ${_selectedItems.length} selected items');
    setState(() {
      _isAddingItems = true;
    });
    if (_selectedItems.isEmpty) return;

    // Create a Set to track original selected items
    final itemsToProcess = Set<String>.from(_selectedItems);
    print('Items to process: $itemsToProcess');

    // Wait for WebView to be ready
    setState(() {
      foodEntries = []; // Reset food entries for new batch
    });

    final completer = Completer<void>();

    // Create a periodic timer to check if all items are processed
    Timer.periodic(const Duration(milliseconds: 500), (timer) {
      // Check if we've processed all items
      if (_selectedItems.isEmpty &&
          foodEntries.length == itemsToProcess.length) {
        print('All items processed successfully');
        timer.cancel();
        completer.complete();
      }
    });

    // Show loading indicator
    if (mounted) {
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
    }

    // Wait for all items to be processed
    await completer.future;

    if (!mounted) return;

    // Dismiss loading indicator
    Navigator.of(context).pop();

    final lastMenuParams = {
      'menuUrl': widget.menuUrl,
      'locationName': widget.locationName,
      'nutritionTargets': widget.nutritionTargets,
    };

    if (!mounted) return;
    context.pushReplacement('/homepage', extra: {
      'foodEntries': foodEntries,
      'showMenuReturn': true,
      'lastMenuParams': lastMenuParams,
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  JavascriptChannel _createJavaScriptChannel(BuildContext context) {
    return JavascriptChannel(
      name: 'NutritionInfoChannel',
      onMessageReceived: (JavascriptMessage message) {
        print('Received nutrition info message');
        try {
          final data = json.decode(message.message);

          if (data is Map && data.containsKey('error')) {
            print('Received error: ${data['error']}');
            _handleFailedItem();
            return;
          }

          if (data is List) {
            _processNutritionData(data);
          } else {
            print('Unexpected data format received');
            _handleFailedItem();
          }
        } catch (e) {
          print('Error processing message: $e');
          _handleFailedItem();
        }
      },
    );
  }

// Helper method to process nutrition data
  void _processNutritionData(List data) {
    print('Processing nutrition data list');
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
        }
      }
      _createAndAddFoodEntry();
    });
  }

// Helper method to create and add food entry
  void _createAndAddFoodEntry() {
    if (_selectedItems.isEmpty) return;

    print('Selected items: $_selectedItems');

    final currentItem = _selectedItems.first;
    final foodEntry = FoodEntry(
      foodItem: currentItem,
      calories: double.tryParse(_findValue('Calories')) ?? 0,
      protein: double.tryParse(_findValue('Protein').split(' ').first) ?? 0,
      carbs:
          double.tryParse(_findValue('Total Carbohydrate').split(' ').first) ??
              0,
      fat: double.tryParse(_findValue('Total Fat').split(' ').first) ?? 0,
      cholesterol:
          double.tryParse(_findValue('Cholesterol').split(' ').first) ?? 0,
      fiber: double.tryParse(_findValue('Dietary Fiber').split(' ').first) ?? 0,
      sugar: double.tryParse(_findValue('Sugars').split(' ').first) ?? 0,
      calcium: double.tryParse(_findValue('Calcium').split(' ').first) ?? 0,
      iron: double.tryParse(_findValue('Iron').split(' ').first) ?? 0,
      potassium: double.tryParse(_findValue('Potassium').split(' ').first) ?? 0,
      vitaminD: double.tryParse(_findValue('Vitamin D').split(' ').first) ?? 0,
      sodium: double.tryParse(_findValue('Sodium').split(' ').first) ?? 0,
    );

    foodEntries.add(foodEntry);
    _selectedItems.remove(currentItem);

    print('Adding food entry: $foodEntry');
    print('Nutrition info: $nutritionInfo');
    print('Selected items: $_selectedItems');

    // Process next item if available
    if (_selectedItems.isNotEmpty) {
      nutritionInfo.clear();
      _fetchNutritionInfo(_selectedItems.first);
    }
  }

// Helper method to handle failed items
  void _handleFailedItem() {
    if (_selectedItems.isNotEmpty) {
      setState(() {
        _selectedItems.remove(_selectedItems.first);
      });

      if (_selectedItems.isNotEmpty) {
        nutritionInfo.clear();
        _fetchNutritionInfo(_selectedItems.first);
      }
    }
  }

  String _findValue(String nutrient) {
    final value = nutritionInfo[nutrient] ?? '';
    print('Looking up $nutrient: $value');
    return value;
  }

  void _fetchNutritionInfo(String selectedItem) async {
    print('Fetching nutrition info for: $selectedItem');
    try {
      // Escape special characters in the item name
      final escapedItem =
          selectedItem.replaceAll('"', '\\"').replaceAll("'", "\\'");

      // Split the JavaScript into smaller, more manageable chunks
      await _controller.runJavascript('''
      (async function() {
        try {
          // Find the menu item
          const menuItems = Array.from(document.querySelectorAll("li.menu-item-li a"));
          const foundItem = menuItems.find(item => 
            item.textContent.trim().includes("${escapedItem}")
          );
          
          if (!foundItem) {
            console.error('Menu item not found');
            NutritionInfoChannel.postMessage(JSON.stringify({error: "Menu item not found"}));
            return;
          }
          
          // Click the item
          foundItem.click();
          
          // Wait for nutrition info to load
          await new Promise(resolve => setTimeout(resolve, 1000));
          
          // Get nutrition info
          const nutritionSlider = document.querySelector("#nutrition-slider");
          if (!nutritionSlider) {
            console.error('Nutrition slider not found');
            NutritionInfoChannel.postMessage(JSON.stringify({error: "Nutrition info not found"}));
            return;
          }
          
          const nutritionFacts = [];
          const nutritionRows = nutritionSlider.querySelectorAll(".nutrition-facts-table tr");
          
          nutritionRows.forEach(row => {
            const label = row.querySelector("th")?.textContent?.trim();
            if (label) {
              nutritionFacts.push(label);
            }
          });
          
          if (nutritionFacts.length === 0) {
            console.error('No nutrition facts found');
            NutritionInfoChannel.postMessage(JSON.stringify({error: "No nutrition info found"}));
            return;
          }
          
          console.log('Sending nutrition facts:', nutritionFacts);
          NutritionInfoChannel.postMessage(JSON.stringify(nutritionFacts));
        } catch (error) {
          console.error('Error in nutrition info fetch:', error);
          NutritionInfoChannel.postMessage(JSON.stringify({error: error.toString()}));
        }
      })();
    ''');
    } catch (e) {
      print('Error executing JavaScript: $e');
      // Handle the failed item
      if (_selectedItems.isNotEmpty) {
        setState(() {
          _selectedItems.remove(selectedItem);
        });

        // Try the next item if available
        if (_selectedItems.isNotEmpty) {
          nutritionInfo.clear();
          _fetchNutritionInfo(_selectedItems.first);
        }
      }
    }
  }

  void _onItemSelected(String itemName) async {
    if (_isMultiSelectMode) {
      _toggleItemSelection(itemName);
      return;
    }

    final result = await context.push<List<FoodEntry>>(
      '/carolina-nutrition-info',
      extra: {
        'selectedItem': itemName,
        'menuUrl': widget.menuUrl,
        'nutritionTargets': widget.nutritionTargets,
      },
    );

    if (result != null && mounted) {
      final lastMenuParams = {
        'menuUrl': widget.menuUrl,
        'locationName': widget.locationName,
        'nutritionTargets': widget.nutritionTargets,
      };

      if (!context.mounted) return;
      context.pushReplacement('/homepage', extra: {
        'foodEntries': result,
        'showMenuReturn': true,
        'lastMenuParams': lastMenuParams,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.locationName} Menu',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(_isMultiSelectMode ? Icons.check : Icons.checklist),
            onPressed: _toggleMultiSelectMode,
            tooltip: 'Toggle multi-select mode',
          ),
        ],
        elevation: 0,
        bottom: mealTimes.isEmpty
            ? null
            : TabBar(
                controller: _tabController,
                isScrollable: true,
                tabs: mealTimes
                    .map((meal) => Tab(text: meal.originalText))
                    .toList(),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
              ),
      ),
      body: mealTimes.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                if (_isAddingItems) ...[
                  Opacity(
                    opacity: 0,
                    child: SizedBox(
                      height: 1,
                      width: 1,
                      child: WebView(
                        initialUrl: widget.menuUrl,
                        javascriptMode: JavascriptMode.unrestricted,
                        onWebViewCreated: (controller) {
                          _controller = controller;
                        },
                        onPageFinished: (url) {
                          _fetchNutritionInfo(_selectedItems.first);
                        },
                        javascriptChannels: <JavascriptChannel>{
                          _createJavaScriptChannel(context),
                        },
                      ),
                    ),
                  ),
                ],
                TabBarView(
                  controller: _tabController,
                  children: mealTimes
                      .map((meal) => MealView(
                            meal: meal.originalText,
                            mealItems: mealItems[meal.originalText] ?? {},
                            onItemSelected: _isMultiSelectMode
                                ? _toggleItemSelection
                                : _onItemSelected,
                            isMultiSelectMode: _isMultiSelectMode,
                            selectedItems: _selectedItems,
                          ))
                      .toList(),
                ),
              ],
            ),
      floatingActionButton: _isMultiSelectMode && _selectedItems.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _addSelectedItems,
              label: Text('Add ${_selectedItems.length} items'),
              icon: const Icon(Icons.add),
            )
          : null,
    );
  }
}

class MealView extends StatelessWidget {
  final String meal;
  final Map<String, List<String>> mealItems;
  final Function(String) onItemSelected;
  final bool isMultiSelectMode;
  final Set<String> selectedItems;

  const MealView({
    super.key,
    required this.meal,
    required this.mealItems,
    required this.onItemSelected,
    required this.isMultiSelectMode,
    required this.selectedItems,
  });

  @override
  Widget build(BuildContext context) {
    return mealItems.isEmpty
        ? const Center(child: Text('No items available for this meal'))
        : ListView.builder(
            itemCount: mealItems.keys.length,
            itemBuilder: (context, index) {
              String stationName = mealItems.keys.elementAt(index);

              return Card(
                margin: const EdgeInsets.all(8.0),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: ExpansionTile(
                  shape: const Border(),
                  title: Text(stationName,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  children: mealItems[stationName]!.map((itemName) {
                    return ListTile(
                      title: Text(itemName),
                      trailing: isMultiSelectMode
                          ? Checkbox(
                              value: selectedItems.contains(itemName),
                              onChanged: (_) => onItemSelected(itemName),
                            )
                          : const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => onItemSelected(itemName),
                    );
                  }).toList(),
                ),
              );
            },
          );
  }
}

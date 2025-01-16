import 'dart:async';
import 'dart:convert';

import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html;
import 'package:intl/intl.dart';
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
  String menuUrl = '';
  late DateTime selectedDate;
  List<MealTime> mealTimes = [];
  Map<String, Map<String, List<String>>> mealItems = {};
  TabController? _tabController;
  bool _isMultiSelectMode = false;

  late WebViewController _controller;
  final Set<String> _selectedItems = {};
  Map<String, String> nutritionInfo = {};
  List<FoodEntry> foodEntries = [];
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
    _updateMenuUrl();
    fetchMenu();
  }

  @override
  void dispose() {
    _tabController?.dispose(); // Safely dispose if exists
    super.dispose();
  }

  void _updateMenuUrl() {
    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    menuUrl =
        'https://dining.unc.edu/locations/${widget.urlIdentifier}/?date=$dateStr';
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
      _updateMenuUrl();
      await fetchMenu();
    }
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
    final response = await http.get(Uri.parse(menuUrl));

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

      _tabController?.dispose();

      setState(() {
        mealTimes = parsedMealTimes;
      });

      if (mealTimes.isNotEmpty) {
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

        setState(() {
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _isClosed = true;
          _tabController = TabController(
            length: 0,
            vsync: this,
          );
        });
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
      'menuUrl': menuUrl,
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
    if (!_isSelectedDateToday) {
      showErrorMessage('future-nutrition-info', context);
      return;
    }

    if (_isMultiSelectMode) {
      _toggleItemSelection(itemName);
      return;
    }

    final result = await context.push<List<FoodEntry>>(
      '/carolina-nutrition-info',
      extra: {
        'selectedItem': itemName,
        'urlIdentifier': widget.urlIdentifier,
        'nutritionTargets': widget.nutritionTargets,
      },
    );

    if (result != null && mounted) {
      final lastMenuParams = {
        'urlIdentifier': widget.urlIdentifier,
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
            // Calendar Icon Button
            IconButton(
              icon: const Icon(Icons.calendar_today),
              onPressed: () => _selectDate(context),
              tooltip: 'Select date',
            ),
            if (_isClosed == false && _isSelectedDateToday)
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
                // Date display with navigation
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Previous Day Button
                      IconButton(
                        icon: const Icon(
                          Icons.chevron_left,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            selectedDate =
                                selectedDate.subtract(const Duration(days: 1));
                            _isLoading = true;
                            _selectedItems.clear();
                            _isMultiSelectMode = false;
                          });
                          _updateMenuUrl();
                          fetchMenu();
                        },
                        tooltip: 'Previous day',
                      ),
                      // Date Text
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
                              child: Icon(
                                Icons.info_outline,
                                color: Colors.white70,
                                size: 16,
                              ),
                            ),
                        ],
                      ),
                      // Next Day Button
                      IconButton(
                        icon: const Icon(
                          Icons.chevron_right,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            selectedDate =
                                selectedDate.add(const Duration(days: 1));
                            _isLoading = true;
                            _selectedItems.clear();
                            _isMultiSelectMode = false;
                          });
                          _updateMenuUrl();
                          fetchMenu();
                        },
                        tooltip: 'Next day',
                      ),
                    ],
                  ),
                ),
                if (!_isClosed &&
                    mealTimes.isNotEmpty &&
                    _tabController != null)
                  TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabs: mealTimes
                        .map((meal) => Tab(text: meal.originalText))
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
                : Stack(
                    children: [
                      if (_isAddingItems) ...[
                        Opacity(
                          opacity: 0,
                          child: SizedBox(
                            height: 1,
                            width: 1,
                            child: WebView(
                              initialUrl: menuUrl,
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
                      if (_tabController != null)
                        TabBarView(
                          controller: _tabController,
                          children: mealTimes
                              .map((meal) => MealView(
                                    meal: meal.originalText,
                                    mealItems:
                                        mealItems[meal.originalText] ?? {},
                                    onItemSelected: _onItemSelected,
                                    isMultiSelectMode: _isMultiSelectMode &&
                                        _isSelectedDateToday,
                                    selectedItems: _selectedItems,
                                  ))
                              .toList(),
                        ),
                    ],
                  ),
        floatingActionButton: (_isClosed ||
                !_isMultiSelectMode ||
                _selectedItems.isEmpty ||
                !_isSelectedDateToday)
            ? null
            : FloatingActionButton.extended(
                onPressed: _addSelectedItems,
                label: Text('Add ${_selectedItems.length} items'),
                icon: const Icon(Icons.add),
              ),
      ),
    );
  }
}

class MealView extends StatefulWidget {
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
  State<MealView> createState() => _MealViewState();
}

class _MealViewState extends State<MealView> {
  final TextEditingController _searchController = TextEditingController();
  List<String> _suggestions = [];
  final FocusNode _focusNode = FocusNode();
  bool _showSuggestions = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _focusNode.addListener(() {
      setState(() {
        _showSuggestions = _focusNode.hasFocus && _suggestions.isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _suggestions = [];
      } else {
        _suggestions = _getAllItems()
            .where((item) => item.toLowerCase().contains(query))
            .toList();
      }
      _showSuggestions = _focusNode.hasFocus && _suggestions.isNotEmpty;
    });
  }

  List<String> _getAllItems() {
    final allItems = <String>[];
    for (var stationItems in widget.mealItems.values) {
      allItems.addAll(stationItems);
    }
    return allItems;
  }

  bool _itemMatchesSearch(String item) {
    return _searchQuery.isEmpty ||
        item.toLowerCase().contains(_searchQuery.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    return widget.mealItems.isEmpty
        ? const Center(child: Text('No items available for this meal'))
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Stack(
                  children: [
                    TextField(
                      controller: _searchController,
                      focusNode: _focusNode,
                      decoration: InputDecoration(
                        hintText: 'Search items...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _suggestions = [];
                                    _showSuggestions = false;
                                  });
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Theme.of(context).cardColor,
                      ),
                    ),
                    if (_showSuggestions)
                      Positioned(
                        top: 60,
                        left: 0,
                        right: 0,
                        child: Card(
                          elevation: 8,
                          child: ListView.builder(
                            shrinkWrap: true,
                            physics: const ClampingScrollPhysics(),
                            itemCount: _suggestions.length,
                            itemBuilder: (context, index) {
                              final suggestion = _suggestions[index];
                              return ListTile(
                                title: Text(suggestion),
                                onTap: () {
                                  _searchController.text = suggestion;
                                  widget.onItemSelected(suggestion);
                                  setState(() {
                                    _showSuggestions = false;
                                  });
                                  _focusNode.unfocus();
                                },
                                trailing: widget.isMultiSelectMode
                                    ? Checkbox(
                                        value: widget.selectedItems
                                            .contains(suggestion),
                                        onChanged: (_) {
                                          widget.onItemSelected(suggestion);
                                        },
                                      )
                                    : const Icon(Icons.arrow_forward_ios,
                                        size: 16),
                              );
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: widget.mealItems.keys.length,
                  itemBuilder: (context, index) {
                    String stationName = widget.mealItems.keys.elementAt(index);
                    List<String> filteredItems = widget.mealItems[stationName]!
                        .where(_itemMatchesSearch)
                        .toList();

                    if (filteredItems.isEmpty && _searchQuery.isNotEmpty) {
                      return const SizedBox.shrink();
                    }

                    return Card(
                      margin: const EdgeInsets.all(8.0),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: ExpansionTile(
                        shape: const Border(),
                        title: Text(stationName,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        initiallyExpanded: _searchQuery.isNotEmpty,
                        children: filteredItems.map((itemName) {
                          return ListTile(
                            title: Text(itemName),
                            trailing: widget.isMultiSelectMode
                                ? Checkbox(
                                    value:
                                        widget.selectedItems.contains(itemName),
                                    onChanged: (_) =>
                                        widget.onItemSelected(itemName),
                                  )
                                : const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () => widget.onItemSelected(itemName),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
  }
}

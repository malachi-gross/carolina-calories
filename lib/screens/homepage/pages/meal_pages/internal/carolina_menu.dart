import 'dart:async';
import 'dart:convert';

import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:carolina_calories/services/firebase_nutrition_service.dart';
import 'package:carolina_calories/utils/local_nutrition_cache.dart';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'menu_search.dart';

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
  List<MealTime> mealTimes = [];
  Map<String, Map<String, List<String>>> mealItems = {};
  Map<String, Map<String, List<Map<String, dynamic>>>> cachedFoodData = {};
  TabController? _tabController;
  bool _isMultiSelectMode = false;

  final Set<String> _selectedItems = {};
  final Set<String> _itemsCache = {};
  List<FoodEntry> foodEntries = [];
  bool _isAddingItems = false;
  bool _isClosed = false;
  bool _isLoading = true;

  late final FirebaseFunctions _functions;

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

    // Initialize Firebase Functions
    _functions = FirebaseFunctions.instance;
    // Uncomment the line below if your functions are deployed to a specific region
    // _functions.useFunctionsEmulator('localhost', 5001); // for local testing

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
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);

      debugPrint(
          'Fetching menu for location: ${widget.urlIdentifier}, date: $dateStr');

      // Try to get menu data directly from Firestore
      final menuData =
          await FirebaseMenuService.getMenuData(widget.urlIdentifier, dateStr);

      if (menuData != null) {
        _processMenuDataFromService(menuData);
      } else {
        debugPrint('No cached data, trying to refresh');
        // If no cached data, try to refresh the menu using cloud function
        await _refreshMenu(dateStr);
      }
    } catch (e) {
      debugPrint('Error fetching menu: $e');
      debugPrint('Error type: ${e.runtimeType}');

      // Fallback to refresh if direct fetch fails
      try {
        final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
        debugPrint('Attempting refresh as fallback');
        await _refreshMenu(dateStr);
      } catch (refreshError) {
        debugPrint('Refresh also failed: $refreshError');
        setState(() {
          _isLoading = false;
          _isClosed = true;
        });
      }
    }
  }

  Future<void> _refreshMenu(String dateParam) async {
    try {
      final refreshFunction = _functions.httpsCallable('refreshMenu');
      final result = await refreshFunction.call({
        'location': widget.urlIdentifier,
        'date': dateParam,
      });

      if (result.data['success'] == true) {
        _processMenuData(result.data['data']);
      } else {
        setState(() {
          _isLoading = false;
          _isClosed = true;
        });
      }
    } catch (e) {
      debugPrint('Error refreshing menu: $e');
      setState(() {
        _isLoading = false;
        _isClosed = true;
      });
    }
  }

  void _processMenuData(Map<String, dynamic> menuData) {
    try {
      // New structure uses menuStructure instead of foodEntries
      final menuStructure = menuData['menuStructure'] as Map<String, dynamic>;

      debugPrint('_processMenuData - Processing ${menuStructure.keys.length} meals');

      List<MealTime> parsedMealTimes = [];
      Map<String, Map<String, List<String>>> parsedMealItems = {};

      // Process each meal
      menuStructure.forEach((mealName, mealData) {
        debugPrint('Processing meal: $mealName');
        TimeOfDay startTime = const TimeOfDay(hour: 0, minute: 0);
        TimeOfDay endTime = const TimeOfDay(hour: 23, minute: 59);
        String originalText = mealName;

        Map<String, List<String>> stations = {};

        if (mealData is Map<String, dynamic>) {
          // Extract meal time information
          final startTimeStr = mealData['startTime'] as String?;
          final endTimeStr = mealData['endTime'] as String?;
          originalText = mealData['originalText'] as String? ?? mealName;

          debugPrint('  Time: $startTimeStr - $endTimeStr');

          // Parse start and end times if available
          if (startTimeStr != null) {
            final parsedStart = _parseTimeString(startTimeStr);
            if (parsedStart != null) {
              startTime = parsedStart;
            }
          }
          if (endTimeStr != null) {
            final parsedEnd = _parseTimeString(endTimeStr);
            if (parsedEnd != null) {
              endTime = parsedEnd;
            }
          }

          // Extract stations - prioritize nested 'stations' structure
          if (mealData.containsKey('stations') && mealData['stations'] is Map<String, dynamic>) {
            // New structure: stations are nested under 'stations' key
            final stationsData = mealData['stations'] as Map<String, dynamic>;
            debugPrint('  Found stations key with ${stationsData.keys.length} stations');
            stationsData.forEach((stationName, stationData) {
              if (stationData is List) {
                List<String> items = [];
                for (var item in stationData) {
                  if (item is String) {
                    items.add(item);
                  }
                }
                if (items.isNotEmpty) {
                  stations[stationName] = items;
                  debugPrint('    Station "$stationName": ${items.length} items');
                }
              }
            });
          } else {
            // Old structure: stations are direct children (fallback for backward compatibility)
            debugPrint('  Using flat structure (no stations key)');
            mealData.forEach((key, value) {
              if (key != 'startTime' && key != 'endTime' && key != 'originalText') {
                if (value is List) {
                  List<String> items = [];
                  for (var item in value) {
                    if (item is String) {
                      items.add(item);
                    }
                  }
                  if (items.isNotEmpty) {
                    stations[key] = items;
                    debugPrint('    Station "$key": ${items.length} items');
                  }
                }
              }
            });
          }
        }

        debugPrint('  Total stations: ${stations.length}');

        final mealTime = MealTime(
          name: mealName,
          startTime: startTime,
          endTime: endTime,
          originalText: originalText,
        );
        parsedMealTimes.add(mealTime);
        parsedMealItems[mealName] = stations;
      });

      _tabController?.dispose();

      setState(() {
        mealTimes = parsedMealTimes;
        mealItems = parsedMealItems;
        // Clear the old cached food data since we're not storing nutrition in menus anymore
        cachedFoodData.clear();
      });

      if (mealTimes.isNotEmpty) {
        _tabController = TabController(
          length: mealTimes.length,
          vsync: this,
          initialIndex: _findCurrentMealIndex(),
        );

        setState(() {
          _isLoading = false;
          _isClosed = false;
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
    } catch (e) {
      debugPrint('Error processing menu data: $e');
      setState(() {
        _isLoading = false;
        _isClosed = true;
      });
    }
  }

  void _processMenuDataFromService(MenuData menuData) {
    try {
      List<MealTime> parsedMealTimes = [];
      Map<String, Map<String, List<String>>> parsedMealItems = {};

      // Process each meal from the service data using the meals map
      menuData.meals.forEach((mealName, mealInfo) {
        TimeOfDay startTime = const TimeOfDay(hour: 0, minute: 0);
        TimeOfDay endTime = const TimeOfDay(hour: 23, minute: 59);

        // Parse start and end times if available
        if (mealInfo.startTime != null) {
          final parsedStart = _parseTimeString(mealInfo.startTime!);
          if (parsedStart != null) {
            startTime = parsedStart;
          }
        }
        if (mealInfo.endTime != null) {
          final parsedEnd = _parseTimeString(mealInfo.endTime!);
          if (parsedEnd != null) {
            endTime = parsedEnd;
          }
        }

        final mealTime = MealTime(
          name: mealName,
          startTime: startTime,
          endTime: endTime,
          originalText: mealInfo.originalText ?? mealName,
        );
        parsedMealTimes.add(mealTime);
        parsedMealItems[mealName] = mealInfo.stations;
      });

      _tabController?.dispose();

      setState(() {
        mealTimes = parsedMealTimes;
        mealItems = parsedMealItems;
        // Clear the old cached food data since we're not storing nutrition in menus anymore
        cachedFoodData.clear();
      });

      if (mealTimes.isNotEmpty) {
        _tabController = TabController(
          length: mealTimes.length,
          vsync: this,
          initialIndex: _findCurrentMealIndex(),
        );

        setState(() {
          _isLoading = false;
          _isClosed = false;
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
    } catch (e) {
      debugPrint('Error processing menu data from service: $e');
      setState(() {
        _isLoading = false;
        _isClosed = true;
      });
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

  void _toggleItemSelection(String itemName) {
    setState(() {
      if (_selectedItems.contains(itemName)) {
        _itemsCache.remove(itemName);
        _selectedItems.remove(itemName);
      } else {
        _itemsCache.add(itemName);
        _selectedItems.add(itemName);
      }
    });
  }

  Future<void> _addSelectedItems() async {
    setState(() {
      _isAddingItems = true;
    });
    if (_itemsCache.isEmpty) return;

    // Show loading indicator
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
                    'Loading nutrition data for ${_itemsCache.length} items...',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    // Process items by fetching nutrition data on-demand
    List<FoodEntry> processedEntries = [];
    for (String itemName in _itemsCache) {
      try {
        final nutritionData = await _fetchNutritionForItem(itemName);
        if (nutritionData != null) {
          final entry = _createFoodEntryFromNutrition(itemName, nutritionData);
          processedEntries.add(entry);
        } else {
          // Add item with empty nutrition data if not found
          processedEntries.add(FoodEntry(
            foodItem: itemName,
            calories: 0,
            protein: 0,
            carbs: 0,
            fat: 0,
            saturatedFat: 0,
            transFat: 0,
            cholesterol: 0,
            fiber: 0,
            sugar: 0,
            calcium: 0,
            iron: 0,
            potassium: 0,
            vitaminD: 0,
            sodium: 0,
          ));
        }
      } catch (e) {
        debugPrint('Error fetching nutrition for $itemName: $e');
        // Add item with empty nutrition data on error
        processedEntries.add(FoodEntry(
          foodItem: itemName,
          calories: 0,
          protein: 0,
          carbs: 0,
          fat: 0,
          saturatedFat: 0,
          transFat: 0,
          cholesterol: 0,
          fiber: 0,
          sugar: 0,
          calcium: 0,
          iron: 0,
          potassium: 0,
          vitaminD: 0,
          sodium: 0,
        ));
      }
    }

    setState(() {
      _isAddingItems = false;
      foodEntries = processedEntries;
    });

    if (!mounted) return;

    // Dismiss loading indicator
    Navigator.of(context).pop();

    final lastMenuParams = {
      'urlIdentifier': widget.urlIdentifier,
      'locationName': widget.locationName,
      'nutritionTargets': widget.nutritionTargets,
    };

    if (!mounted) return;

    // Navigate back to homepage
    context.pushReplacement('/homepage', extra: {
      'foodEntries': foodEntries,
      'showMenuReturn': true,
      'lastMenuParams': lastMenuParams,
    });
  }

  // Fetch nutrition data for a specific item with local caching
  Future<Map<String, String>?> _fetchNutritionForItem(String itemName) async {
    try {
      // First, try to get from local cache
      final localData = await LocalNutritionCache.getNutrition(itemName);
      if (localData != null) {
        debugPrint('Local cache hit for $itemName');
        return localData;
      }

      debugPrint('Local cache miss for $itemName, fetching from Firebase');

      // Fetch directly from Firestore nutrition cache
      final nutritionData =
          await FirebaseNutritionService.getNutritionData(itemName);

      if (nutritionData != null) {
        debugPrint('Found nutrition data in Firebase for $itemName');

        // Cache locally for faster future access
        await LocalNutritionCache.setNutrition(
            itemName, nutritionData.nutritionFacts);

        return nutritionData.nutritionFacts;
      }

      debugPrint(
          'No nutrition data found for $itemName, trying cloud function fallback');

      // Fallback to cloud function if not in Firestore cache
      final getNutritionFunction = _functions.httpsCallable('getNutrition');
      final result = await getNutritionFunction.call({
        'foodItem': itemName,
      });

      debugPrint('getNutrition function result for $itemName: ${result.data}');

      if (result.data != null &&
          result.data is Map &&
          result.data['success'] == true) {
        final cloudNutritionData = result.data['data'] as Map<String, dynamic>;

        // Convert to the expected format
        Map<String, String> processedData = {};
        cloudNutritionData.forEach((key, value) {
          processedData[key] = value.toString();
        });

        // Cache locally for faster future access
        await LocalNutritionCache.setNutrition(itemName, processedData);

        return processedData;
      }

      return null;
    } catch (e) {
      debugPrint('Error fetching nutrition for $itemName: $e');
      return null;
    }
  }

  // Create FoodEntry from nutrition data
  FoodEntry _createFoodEntryFromNutrition(
      String itemName, Map<String, String> nutritionData) {
    return FoodEntry(
      foodItem: itemName,
      calories: double.tryParse(nutritionData['Calories'] ?? '0') ?? 0,
      protein:
          double.tryParse(nutritionData['Protein']?.split(' ').first ?? '0') ??
              0,
      carbs:
          double.tryParse(nutritionData['Carbs']?.split(' ').first ?? '0') ?? 0,
      fat: double.tryParse(nutritionData['Fat']?.split(' ').first ?? '0') ?? 0,
      saturatedFat: double.tryParse(
              nutritionData['Saturated Fat']?.split(' ').first ?? '0') ??
          0,
      transFat: double.tryParse(
              nutritionData['Trans Fat']?.split(' ').first ?? '0') ??
          0,
      cholesterol: double.tryParse(
              nutritionData['Cholesterol']?.split(' ').first ?? '0') ??
          0,
      fiber:
          double.tryParse(nutritionData['Fiber']?.split(' ').first ?? '0') ?? 0,
      sugar:
          double.tryParse(nutritionData['Sugar']?.split(' ').first ?? '0') ?? 0,
      calcium:
          double.tryParse(nutritionData['Calcium']?.split(' ').first ?? '0') ??
              0,
      iron:
          double.tryParse(nutritionData['Iron']?.split(' ').first ?? '0') ?? 0,
      potassium: double.tryParse(
              nutritionData['Potassium']?.split(' ').first ?? '0') ??
          0,
      vitaminD: double.tryParse(
              nutritionData['Vitamin D']?.split(' ').first ?? '0') ??
          0,
      sodium:
          double.tryParse(nutritionData['Sodium']?.split(' ').first ?? '0') ??
              0,
    );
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

    // Show loading indicator for single item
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
                    'Loading nutrition data for $itemName...',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    // Fetch nutrition data for this item
    try {
      final nutritionData = await _fetchNutritionForItem(itemName);

      if (!context.mounted) return;
      Navigator.of(context).pop(); // Dismiss loading dialog

      FoodEntry foodEntry;
      if (nutritionData != null) {
        foodEntry = _createFoodEntryFromNutrition(itemName, nutritionData);
      } else {
        // Create entry with empty nutrition data if not found
        foodEntry = FoodEntry(
          foodItem: itemName,
          calories: 0,
          protein: 0,
          carbs: 0,
          fat: 0,
          saturatedFat: 0,
          transFat: 0,
          cholesterol: 0,
          fiber: 0,
          sugar: 0,
          calcium: 0,
          iron: 0,
          potassium: 0,
          vitaminD: 0,
          sodium: 0,
        );
      }

      final lastMenuParams = {
        'urlIdentifier': widget.urlIdentifier,
        'locationName': widget.locationName,
        'nutritionTargets': widget.nutritionTargets,
      };

      if (!context.mounted) return;
      context.pushReplacement('/homepage', extra: {
        'foodEntries': [foodEntry],
        'showMenuReturn': true,
        'lastMenuParams': lastMenuParams,
      });
    } catch (e) {
      if (!context.mounted) return;
      Navigator.of(context).pop(); // Dismiss loading dialog

      // Show error dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: Text(
              'Failed to load nutrition data for $itemName. Please try again.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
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
                : _tabController != null
                    ? TabBarView(
                        controller: _tabController,
                        children: mealTimes
                            .map((meal) => MealView(
                                  meal: meal.originalText,
                                  mealItems: mealItems[meal.name] ?? {},
                                  onItemSelected: _onItemSelected,
                                  isMultiSelectMode: _isMultiSelectMode &&
                                      _isSelectedDateToday,
                                  selectedItems: _itemsCache,
                                ))
                            .toList(),
                      )
                    : const Center(child: Text('No menu data available')),
        floatingActionButton: Stack(
          children: [
            if (!_isClosed && _isSelectedDateToday)
              Positioned(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Multi-select FAB
                    if (_isMultiSelectMode && _itemsCache.isNotEmpty)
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
                                'Add ${_itemsCache.length} items',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Search FAB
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
                        child: const Icon(
                          Icons.help_outline,
                          size: 28,
                        ),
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

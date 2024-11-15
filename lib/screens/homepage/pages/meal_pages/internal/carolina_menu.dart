import 'package:carolina_calories/models/food_entry.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html;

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

    return currentMinutes >= startMinutes && currentMinutes <= endMinutes;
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
  final Set<String> _selectedItems = {};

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
        _selectedItems.remove(itemName);
      } else {
        _selectedItems.add(itemName);
      }
    });
  }

  Future<void> _addSelectedItems() async {
    if (_selectedItems.isEmpty) return;

    // Store the current menu parameters
    final lastMenuParams = {
      'menuUrl': widget.menuUrl,
      'locationName': widget.locationName,
      'nutritionTargets': widget.nutritionTargets,
    };

    // Create a list of individual food entries
    final List<FoodEntry> foodEntries = _selectedItems
        .map((item) => FoodEntry(
              foodItem: item,
              calories: 0,
              protein: 0,
              carbs: 0,
              fat: 0,
            ))
        .toList();

    if (!mounted) return;

    // Add each food entry individually using pushReplacement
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
          : TabBarView(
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
      floatingActionButton: _isMultiSelectMode && _selectedItems.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _addSelectedItems,
              label: Text('Add ${_selectedItems.length} items'),
              icon: const Icon(Icons.add),
            )
          : null,
    );
  }

  void _onItemSelected(String itemName) async {
    if (_isMultiSelectMode) {
      _toggleItemSelection(itemName);
      return;
    }

    final result = await context.push<FoodEntry>(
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
        'foodEntry': result,
        'showMenuReturn': true,
        'lastMenuParams': lastMenuParams,
      });
    }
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

import 'package:carolina_calories/screens/homepage/pages/meal_pages/internal/carolina_nutrition_info.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:flutter/material.dart';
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

    print('Checking meal time status:');
    print(
        '  Current time: ${now.hour}:${now.minute} ($currentMinutes minutes)');
    print(
        '  Start time: ${startTime.hour}:${startTime.minute} ($startMinutes minutes)');
    print(
        '  End time: ${endTime.hour}:${endTime.minute} ($endMinutes minutes)');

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

  @override
  void initState() {
    super.initState();
    print('MenuPage initialized with URL: ${widget.menuUrl}');
    fetchMenu();
  }

  TimeOfDay? _parseTimeString(String timeStr) {
    print('Parsing time string: $timeStr');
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

        print('Parsed time: $hour:$minute');
        return TimeOfDay(hour: hour, minute: minute);
      } else {
        var hour = int.parse(timeStr);
        if (isPM && hour != 12) {
          hour += 12;
        } else if (!isPM && hour == 12) {
          hour = 0;
        }
        print('Parsed time: $hour:00');
        return TimeOfDay(hour: hour, minute: 0);
      }
    } catch (e) {
      print('Error parsing time string: $e');
      return null;
    }
  }

  MealTime? _parseMealTimeString(String text) {
    print('\nParsing meal time string: $text');
    final timeRegex = RegExp(r'(.*?)\s*\((.*?)-(.*?)\)');
    final match = timeRegex.firstMatch(text);

    if (match != null) {
      final mealName = match.group(1)?.trim();
      final startTimeStr = match.group(2)?.trim();
      final endTimeStr = match.group(3)?.trim();

      print('  Meal name: $mealName');
      print('  Start time string: $startTimeStr');
      print('  End time string: $endTimeStr');

      if (mealName != null && startTimeStr != null && endTimeStr != null) {
        final startTime = _parseTimeString(startTimeStr);
        final endTime = _parseTimeString(endTimeStr);

        if (startTime != null && endTime != null) {
          print(
              'Successfully parsed meal time: $mealName (${startTime.hour}:${startTime.minute}-${endTime.hour}:${endTime.minute})');
          return MealTime(
            name: mealName,
            startTime: startTime,
            endTime: endTime,
            originalText: text,
          );
        }
      }
    }
    print('Failed to parse meal time string');
    return null;
  }

  int _findCurrentMealIndex() {
    print('\nFinding current meal index...');
    for (int i = 0; i < mealTimes.length; i++) {
      print('Checking meal: ${mealTimes[i].name}');
      if (mealTimes[i].isCurrentlyActive()) {
        print('Found active meal at index $i: ${mealTimes[i].name}');
        return i;
      }
    }

    final now = TimeOfDay.now();
    final currentMinutes = now.hour * 60 + now.minute;
    print('No active meal found. Current time: ${now.hour}:${now.minute}');

    int nextMealIndex = 0;
    int minDifference = 24 * 60;

    for (int i = 0; i < mealTimes.length; i++) {
      final startMinutes =
          mealTimes[i].startTime.hour * 60 + mealTimes[i].startTime.minute;
      var difference = startMinutes - currentMinutes;

      if (difference < 0) {
        difference += 24 * 60;
      }

      print('Meal ${mealTimes[i].name} starts in $difference minutes');

      if (difference < minDifference) {
        minDifference = difference;
        nextMealIndex = i;
      }
    }

    print(
        'Next upcoming meal at index $nextMealIndex: ${mealTimes[nextMealIndex].name}');
    return nextMealIndex;
  }

  Future<void> fetchMenu() async {
    print('\nFetching menu from: ${widget.menuUrl}');
    final response = await http.get(Uri.parse(widget.menuUrl));

    if (response.statusCode == 200) {
      print('Successfully fetched menu data');
      var document = html.parse(response.body);

      var mealDivs = document.querySelectorAll('div.c-tabs-nav button div');
      print('Found ${mealDivs.length} meal divisions');

      List<MealTime> parsedMealTimes = [];

      for (var div in mealDivs) {
        final mealText = div.text.trim();
        final mealTime = _parseMealTimeString(mealText);
        if (mealTime != null) {
          parsedMealTimes.add(mealTime);
        }
      }

      print('Successfully parsed ${parsedMealTimes.length} meal times');

      setState(() {
        mealTimes = parsedMealTimes;
      });

      _tabController = TabController(
        length: mealTimes.length,
        vsync: this,
        initialIndex: _findCurrentMealIndex(),
      );

      var mealSections = document.querySelectorAll('div.c-tab');
      print('Found ${mealSections.length} meal sections');

      for (var i = 0; i < mealTimes.length; i++) {
        var mealName = mealTimes[i].originalText;
        var mealSection = mealSections[i];
        mealItems[mealName] = {};

        var stations = mealSection.querySelectorAll('div.menu-station');
        print('\nProcessing meal: $mealName');
        print('Found ${stations.length} stations');

        for (var station in stations) {
          var stationName = station
                  .querySelector('button.toggle-menu-station-data')
                  ?.text
                  .trim() ??
              '';

          var mealItemsList = station.querySelectorAll('li.menu-item-li a');
          List<String> items =
              mealItemsList.map((item) => item.text.trim()).toList();

          print('Station: $stationName - ${items.length} items');

          setState(() {
            if (items.isNotEmpty) {
              mealItems[mealName]![stationName] = items;
            }
          });
        }
      }
    } else {
      print('Failed to fetch menu. Status code: ${response.statusCode}');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    print('\nBuilding MenuPage with ${mealTimes.length} meal times');
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.locationName} Menu',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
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
                      onItemSelected: _onItemSelected))
                  .toList(),
            ),
    );
  }

  void _onItemSelected(String itemName) async {
    print('\nSelected item: $itemName');
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CarolinaNutritionInfo(
          selectedItem: itemName,
          menuUrl: widget.menuUrl,
          nutritionTargets: widget.nutritionTargets,
        ),
      ),
    );

    if (result != null && result is FoodEntry) {
      print('Received food entry result: ${result.toString()}');
      if (!mounted) return;
      Navigator.of(context).pop(result);
    }
  }
}

class MealView extends StatelessWidget {
  final String meal;
  final Map<String, List<String>> mealItems;
  final Function(String) onItemSelected;

  const MealView(
      {super.key,
      required this.meal,
      required this.mealItems,
      required this.onItemSelected});

  @override
  Widget build(BuildContext context) {
    print('\nBuilding MealView for $meal with ${mealItems.length} stations');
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
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => onItemSelected(itemName),
                    );
                  }).toList(),
                ),
              );
            },
          );
  }
}

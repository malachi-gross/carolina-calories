import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html;
import 'package:intl/intl.dart';

class MealPlanner extends StatefulWidget {
  const MealPlanner({super.key});

  @override
  State<MealPlanner> createState() => _MealPlannerState();
}

class _MealPlannerState extends State<MealPlanner> {
  bool isLoading = true;
  Map<String, Map<String, Map<String, Map<String, List<String>>>>> weeklyMeals =
      {};

  // Define the allowed stations
  final Set<String> allowedStations = {
    'Simply Prepared Grill',
    'Deli',
    'Beverages',
    'The Griddle',
    'The Kitchen Table'
  };

  // Define allowed meal periods
  final Set<String> allowedMealPeriods = {
    'Breakfast (7am-10:45am)',
    'Breakfast  (7am-10:45am)',
    'Breakfast (7am-10:55am)',
    'Continental (9am-11am)',
    'Brunch (11am-3pm)',
    'Lunch (11am-3pm)',
    'Dinner (5pm-8pm)',
    'Dinner (5pm-8:30pm)'
  };

  @override
  void initState() {
    super.initState();
    print('Initializing MealPlanner...');
    _fetchWeeklyMeals();
  }

  Future<void> _fetchWeeklyMeals() async {
    try {
      print('Starting to fetch weekly meals...');
      final dates = List.generate(7, (index) {
        final date = DateTime.now().add(Duration(days: index));
        return DateFormat('yyyy-MM-dd').format(date);
      });
      print('Generated dates: $dates');

      for (var date in dates) {
        print('\nProcessing date: $date');
        final formattedDate =
            DateFormat('E, MMM d').format(DateTime.parse(date));
        weeklyMeals[formattedDate] = {};

        for (var location in ['chase', 'top-of-lenoir']) {
          print('\nFetching meals for location: $location');
          final locationMeals = await _fetchMealsForDate(location, date);
          print(
              'Meals found for $location: ${locationMeals.keys.length} meal periods');
          weeklyMeals[formattedDate]![location] = locationMeals;
        }
      }

      if (mounted) {
        print('Setting state - loading complete');
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Error fetching weekly meals: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<Map<String, Map<String, List<String>>>> _fetchMealsForDate(
      String location, String date) async {
    final meals = <String, Map<String, List<String>>>{};

    try {
      final url = 'https://dining.unc.edu/locations/$location/?date=$date';
      print('Fetching URL: $url');

      final response = await http.get(Uri.parse(url));
      print('Response status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        final document = html.parse(response.body);

        print('Looking for meal period tabs...');
        final mealTabs = document.querySelectorAll('div.c-tabs-nav button div');
        print('Found ${mealTabs.length} meal tabs');

        final mealSections = document.querySelectorAll('div.c-tab');
        print('Found ${mealSections.length} meal sections');

        for (var i = 0; i < mealTabs.length; i++) {
          final mealName = mealTabs[i].text.trim();

          // Only process allowed meal periods
          if (allowedMealPeriods.contains(mealName)) {
            print('\nProcessing meal: $mealName');

            final stations =
                mealSections[i].querySelectorAll('div.menu-station');
            print('Found ${stations.length} stations in $mealName');

            meals[mealName] = {};

            for (var station in stations) {
              final stationName = station
                      .querySelector('button.toggle-menu-station-data')
                      ?.text
                      .trim() ??
                  '';

              // Only process allowed stations
              if (allowedStations.contains(stationName)) {
                print('Processing allowed station: $stationName');

                final items = station
                    .querySelectorAll('li.menu-item-li a')
                    .map((item) => item.text.trim())
                    .where((item) => item.isNotEmpty)
                    .toList();

                print('Found ${items.length} items in $stationName');
                if (items.isNotEmpty) {
                  meals[mealName]![stationName] = items;
                }
              }
            }
          }
        }
      }
    } catch (e) {
      print('❌ Error fetching meals for $location on $date: $e');
    }

    return meals;
  }

  @override
  Widget build(BuildContext context) {
    print('Building MealPlanner widget. isLoading: $isLoading');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekly Meals'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: weeklyMeals.length,
              itemBuilder: (context, dayIndex) {
                final date = weeklyMeals.keys.elementAt(dayIndex);
                final locations = weeklyMeals[date]!;
                print('Building day card for: $date');

                return Card(
                  margin: const EdgeInsets.all(8),
                  child: ExpansionTile(
                    shape: const Border(),
                    title: Text(date),
                    children: locations.entries.map((location) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              location.key == 'chase'
                                  ? 'Chase'
                                  : 'Top of Lenoir',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          ...location.value.entries.map((mealPeriod) {
                            // Only show meal periods that have stations with items
                            if (mealPeriod.value.isEmpty) return Container();

                            return Card(
                              margin: const EdgeInsets.all(8.0),
                              child: ExpansionTile(
                                shape: const Border(),
                                title: Text(mealPeriod.key),
                                children:
                                    mealPeriod.value.entries.map((station) {
                                  return Card(
                                    margin: const EdgeInsets.all(8.0),
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10.0),
                                    ),
                                    child: ExpansionTile(
                                      shape: const Border(),
                                      title: Text(
                                        station.key,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      children: station.value.map((item) {
                                        return ListTile(
                                          title: Text(item),
                                        );
                                      }).toList(),
                                    ),
                                  );
                                }).toList(),
                              ),
                            );
                          }),
                        ],
                      );
                    }).toList(),
                  ),
                );
              },
            ),
    );
  }
}

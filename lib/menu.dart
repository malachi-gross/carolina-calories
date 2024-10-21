import 'package:carolina_calories/nutrition_info.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html;

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage>
    with SingleTickerProviderStateMixin {
  List<String> meals = [];
  Map<String, Map<String, List<String>>> mealItems = {};
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    fetchMenu();
  }

  Future<void> fetchMenu() async {
    const url = 'https://dining.unc.edu/locations/chase/?date=today';
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      var document = html.parse(response.body);

      // Parse meal categories
      var mealDivs = document.querySelectorAll('div.c-tabs-nav button div');
      for (var mealDiv in mealDivs) {
        setState(() {
          meals.add(mealDiv.text.trim());
        });
      }

      // Initialize TabController after meals are fetched
      _tabController = TabController(length: meals.length, vsync: this);

      // Parse stations and meal items
      for (var meal in meals) {
        var stations = document.querySelectorAll('div.menu-station');
        mealItems[meal] = {};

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
            mealItems[meal]![stationName] = items;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carolina Calories',
            style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        bottom: meals.isEmpty
            ? null
            : TabBar(
                controller: _tabController,
                isScrollable: true,
                tabs: meals.map((meal) => Tab(text: meal)).toList(),
              ),
      ),
      body: meals.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: meals
                  .map((meal) => MealView(
                      meal: meal,
                      mealItems: mealItems[meal]!,
                      onItemSelected: _onItemSelected))
                  .toList(),
            ),
    );
  }

  void _onItemSelected(String itemName) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NutritionInfoPage(selectedItem: itemName),
      ),
    );

    if (result != null && result is FoodEntry) {
      Navigator.pop(context, result);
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
    return ListView.builder(
      itemCount: mealItems.keys.length,
      itemBuilder: (context, index) {
        String stationName = mealItems.keys.elementAt(index);
        return Card(
          margin: const EdgeInsets.all(8.0),
          elevation: 2,
          child: ExpansionTile(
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

// dining_areas_page.dart
import 'package:carolina_calories/models/menu_models/bojangles_model.dart';
import 'package:carolina_calories/models/menu_models/chick_fil_a_model.dart';
import 'package:carolina_calories/models/menu_models/subway_model.dart';
import 'package:flutter/material.dart';
import '../../../../config/app_theme.dart';
import '../../../../models/food_entry.dart';
import '../../../../models/menu_models/alpaca_menu.dart';
import '../favorites_page.dart';
import 'manual_entry.dart';
import 'select_location.dart';

class SelectArea extends StatelessWidget {
  final Map<String, dynamic>? nutritionTargets;

  const SelectArea({
    super.key,
    required this.nutritionTargets,
  });

  void _navigateToLocationSelection(
    BuildContext context,
    String area,
    List<LocationData> locations,
  ) async {
    if (area == 'My Favorites') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FavoritesPage(nutritionTargets: nutritionTargets),
        ),
      );
    } else if (area == 'Manual Entry') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ManualEntry(nutritionTargets: nutritionTargets),
        ),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SelectLocation(
            nutritionTargets: nutritionTargets,
            selectedArea: area,
            locations: locations,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: const Text(
          'Select Dining Area',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF4B9CD3),
              const Color(0xFF4B9CD3).withOpacity(0.8),
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Where on campus are you?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildAreaCard(
                    context,
                    'My Favorites',
                    Icons.star,
                    [],
                    isHighlighted: true,
                  ),
                  const SizedBox(height: 16),
                  _buildAreaCard(
                    context,
                    'Lenoir Hall',
                    Icons.restaurant,
                    [
                      LocationData(
                        'Top of Lenoir',
                        'Lenoir Hall',
                        'top-of-lenoir',
                        Icons.restaurant_sharp,
                      ),
                      LocationData(
                        'Chick-fil-A',
                        'Lenoir Hall',
                        'chick-fil-a',
                        Icons.fastfood,
                        isExternal: true,
                        menuModel: chickFilAMenu,
                      ),
                      LocationData(
                        'Alpaca Chicken',
                        'Lenoir Hall',
                        'alpaca-chicken',
                        Icons.fastfood,
                        isExternal: true,
                        menuModel: alpacaMenu,
                      ),
                      LocationData(
                        'Mediterannean Deli',
                        'Lenoir Hall',
                        'mediterranean-deli',
                        Icons.food_bank,
                      ),
                      LocationData(
                        'La Farm Bakery',
                        'Lenoir Hall',
                        'la-farm-bakery-2',
                        Icons.local_dining,
                      ),
                      LocationData(
                        'The Scoop',
                        'Lenoir Hall',
                        'the-scoop',
                        Icons.icecream_rounded,
                      ),
                      LocationData(
                        'Bandidos',
                        'Lenoir Hall',
                        'bandidos-3',
                        Icons.restaurant,
                      ),
                      LocationData(
                        'CholaNad',
                        'Lenoir Hall',
                        'cholanad',
                        Icons.fastfood,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildAreaCard(
                    context,
                    'Chase Hall',
                    Icons.restaurant_menu,
                    [
                      LocationData(
                        'Chase',
                        'Chase Hall',
                        'chase',
                        Icons.restaurant_menu,
                      ),
                      LocationData(
                        'Subway',
                        'Rams Market',
                        'subway',
                        Icons.subway,
                        isExternal: true,
                        menuModel: subwayMenu,
                      )
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildAreaCard(
                    context,
                    'Carolina Union',
                    Icons.store,
                    [
                      LocationData(
                        'Bojangles',
                        'Carolina Union',
                        'bojangles',
                        Icons.takeout_dining,
                        isExternal: true,
                        menuModel: bojanglesMenu,
                      ),
                      LocationData(
                        'Alpine Bagel',
                        'Carolina Union',
                        'alpine-bagel',
                        Icons.bakery_dining_sharp,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildAreaCard(
                    context,
                    'Kenan-Flagler',
                    Icons.business,
                    [
                      LocationData(
                        'Mediterranean Deli',
                        'McColl Cafe',
                        'mediterranean-deli-2',
                        Icons.food_bank,
                      ),
                      LocationData(
                        'McColl Grill',
                        'McColl Cafe',
                        'mccoll-grill',
                        Icons.fastfood,
                      ),
                      LocationData(
                        'The Corner Cafe',
                        'McColl Cafe',
                        'the-corner-cafe',
                        Icons.local_grocery_store,
                      ),
                      LocationData(
                        'Grab & Go',
                        'McColl Cafe',
                        'grab-go',
                        Icons.local_cafe,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildAreaCard(
                    context,
                    'The Beach Cafe',
                    Icons.beach_access,
                    [
                      LocationData(
                        'Italian Pizzeria III',
                        'Brinkhous-Bullitt Building: The Beach Cafe',
                        'italian-pizzeria-iii-2',
                        Icons.restaurant,
                      ),
                      LocationData(
                        'Beach Grille',
                        'Brinkhous-Bullitt Building: The Beach Cafe',
                        '1-5-0-2',
                        Icons.local_cafe,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildAreaCard(
                    context,
                    'Other Locations',
                    Icons.more_horiz,
                    [
                      LocationData(
                        'Blue Ram',
                        'Campus Y',
                        'blue-ram',
                        Icons.local_cafe,
                      ),
                      LocationData(
                        'Law Bar',
                        'UNC School of Law',
                        'law-bar',
                        Icons.gavel,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildAreaCard(
                    context,
                    'Manual Entry',
                    Icons.edit_note,
                    [],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAreaCard(
    BuildContext context,
    String title,
    IconData icon,
    List<LocationData> locations, {
    bool isHighlighted = false,
  }) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: isHighlighted ? AppTheme.carolinaBlue : null,
      child: InkWell(
        onTap: () => _navigateToLocationSelection(context, title, locations),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isHighlighted
                      ? Colors.white.withOpacity(0.2)
                      : const Color(0xFF4B9CD3).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: isHighlighted ? Colors.white : AppTheme.carolinaBlue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isHighlighted ? Colors.white : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (locations.isNotEmpty)
                      Text(
                        '${locations.length} locations',
                        style: TextStyle(
                          fontSize: 14,
                          color: isHighlighted ? Colors.white70 : Colors.grey[600],
                        ),
                      ),
                    if (isHighlighted && locations.isEmpty)
                      Text(
                        'Quick access to saved items',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: isHighlighted ? Colors.white70 : Colors.grey[400],
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// location_data.dart
class LocationData {
  final String title;
  final String location;
  final String urlIdentifier;
  final IconData icon;
  final bool isExternal;
  final Map<String, Map<String, List<FoodEntry>>> menuModel;

  LocationData(
    this.title,
    this.location,
    this.urlIdentifier,
    this.icon, {
    this.isExternal = false,
    this.menuModel = const {},
  });
}

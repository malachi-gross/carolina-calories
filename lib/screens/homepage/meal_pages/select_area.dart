import 'package:carolina_calories/models/menu_models/bojangles_model.dart';
import 'package:carolina_calories/models/menu_models/chick_fil_a_model.dart';
import 'package:carolina_calories/models/menu_models/subway_model.dart';
import 'package:flutter/material.dart';
import '../../../models/food_entry.dart';
import '../../../models/menu_models/alpaca_menu.dart';
import 'favorites_page.dart';
import 'manual_entry.dart';
import 'select_location.dart';
import 'widgets/location_card.dart';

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
              const Color(0xFF4B9CD3).withValues(alpha: 0.8),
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
                  LocationCard(
                    title: 'My Favorites',
                    subtitle: 'Quick access to saved items',
                    icon: Icons.star,
                    isHighlighted: true,
                    onTap: () => _navigateToLocationSelection(
                        context, 'My Favorites', []),
                  ),
                  const SizedBox(height: 16),
                  LocationCard(
                    title: 'Lenoir Hall',
                    subtitle: '8 locations',
                    icon: Icons.restaurant,
                    onTap: () => _navigateToLocationSelection(
                      context,
                      'Lenoir Hall',
                      _lenoirHallLocations,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LocationCard(
                    title: 'Chase Hall',
                    subtitle: '2 locations',
                    icon: Icons.restaurant_menu,
                    onTap: () => _navigateToLocationSelection(
                      context,
                      'Chase Hall',
                      _chaseHallLocations,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LocationCard(
                    title: 'Carolina Union',
                    subtitle: '2 locations',
                    icon: Icons.store,
                    onTap: () => _navigateToLocationSelection(
                      context,
                      'Carolina Union',
                      _carolinaUnionLocations,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LocationCard(
                    title: 'Kenan-Flagler',
                    subtitle: '4 locations',
                    icon: Icons.business,
                    onTap: () => _navigateToLocationSelection(
                      context,
                      'Kenan-Flagler',
                      _kenanFlaglerLocations,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LocationCard(
                    title: 'The Beach Cafe',
                    subtitle: '2 locations',
                    icon: Icons.beach_access,
                    onTap: () => _navigateToLocationSelection(
                      context,
                      'The Beach Cafe',
                      _beachCafeLocations,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LocationCard(
                    title: 'Other Locations',
                    subtitle: '2 locations',
                    icon: Icons.more_horiz,
                    onTap: () => _navigateToLocationSelection(
                      context,
                      'Other Locations',
                      _otherLocations,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LocationCard(
                    title: 'Manual Entry',
                    subtitle: '',
                    icon: Icons.edit_note,
                    onTap: () => _navigateToLocationSelection(
                        context, 'Manual Entry', []),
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

  List<LocationData> get _lenoirHallLocations => [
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
      ];

  List<LocationData> get _chaseHallLocations => [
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
        ),
      ];

  List<LocationData> get _carolinaUnionLocations => [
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
      ];

  List<LocationData> get _kenanFlaglerLocations => [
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
      ];

  List<LocationData> get _beachCafeLocations => [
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
      ];

  List<LocationData> get _otherLocations => [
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
      ];
}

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

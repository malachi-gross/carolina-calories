import 'package:flutter/material.dart';
import 'package:carolina_calories/data/location_data.dart';
import 'favorites_page.dart';
import 'manual_entry.dart';
import 'select_location.dart';
import 'widgets/location_card.dart';

// Re-export for backwards compatibility
export 'package:carolina_calories/data/location_data.dart'
    show LocationData, MenuType;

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
                      CampusLocations.lenoirHall,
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
                      CampusLocations.chaseHall,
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
                      CampusLocations.carolinaUnion,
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
                      CampusLocations.kenanFlagler,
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
                      CampusLocations.beachCafe,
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
                      CampusLocations.otherLocations,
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
}

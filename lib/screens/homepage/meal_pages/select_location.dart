import 'package:flutter/material.dart';
import '../../../models/food_entry.dart';
import 'select_area.dart';
import 'widgets/location_card.dart';
import 'internal/carolina_menu.dart';
import 'external/external_menu.dart';

class SelectLocation extends StatefulWidget {
  final Map<String, dynamic>? nutritionTargets;
  final String selectedArea;
  final List<LocationData> locations;

  const SelectLocation({
    super.key,
    required this.nutritionTargets,
    required this.selectedArea,
    required this.locations,
  });

  @override
  State<SelectLocation> createState() => _SelectLocationState();
}

class _SelectLocationState extends State<SelectLocation> {
  void _navigateToMenu(
    BuildContext context,
    String urlIdentifier,
    String title,
  ) async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CarolinaMenu(
          urlIdentifier: urlIdentifier,
          locationName: title,
          nutritionTargets: widget.nutritionTargets,
        ),
      ),
    );
  }

  Future<void> _handleLocationTap(LocationData location) async {
    if (location.isExternal) {
      final result = await Navigator.push<FoodEntry>(
        context,
        MaterialPageRoute(
          builder: (_) => ExternalMenu(
            menuModel: location.menuModel,
            label: location.title,
            nutritionTargets: widget.nutritionTargets,
          ),
        ),
      );

      if (result != null && mounted) {
        Navigator.pop(context, result);
      }
    } else {
      _navigateToMenu(context, location.urlIdentifier, location.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          widget.selectedArea,
          style: const TextStyle(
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
                    'Select a dining location:',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ...widget.locations.map((location) => Column(
                        children: [
                          LocationCard(
                            title: location.title,
                            subtitle: location.location,
                            icon: location.icon,
                            onTap: () => _handleLocationTap(location),
                          ),
                          const SizedBox(height: 16),
                        ],
                      )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:carolina_calories/screens/homepage/pages/meal_pages/internal/carolina_menu.dart';
import '../../../../config/app_theme.dart';
import '../../../../models/food_entry.dart';
import 'select_area.dart';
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
    final menuUrl =
        'https://dining.unc.edu/locations/$urlIdentifier/?date=today';
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CarolinaMenu(
          menuUrl: menuUrl,
          locationName: title,
          nutritionTargets: widget.nutritionTargets,
        ),
      ),
    );

    if (result != null && result is FoodEntry) {
      if (!context.mounted) return;
      Navigator.of(context).pop(result);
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
                          _buildLocationCard(
                            context,
                            location.title,
                            location.location,
                            location.urlIdentifier,
                            location.icon,
                            location.isExternal,
                            location.menuModel,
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

  Widget _buildLocationCard(
    BuildContext context,
    String title,
    String location,
    String urlIdentifier,
    IconData icon,
    bool isExternal,
    Map<String, Map<String, List<FoodEntry>>> menuModel,
  ) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () async {
          if (isExternal) {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ExternalMenu(
                  menuModel: menuModel,
                  nutritionTargets: widget.nutritionTargets,
                  label: title,
                ),
              ),
            );

            if (result != null && result is FoodEntry) {
              if (!context.mounted) return;
              Navigator.of(context).pop(result);
            }
          } else {
            _navigateToMenu(context, urlIdentifier, title);
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF4B9CD3).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: AppTheme.carolinaBlue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      location,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey[400],
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

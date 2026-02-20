import 'package:flutter/material.dart';
import 'select_area.dart';
import 'widgets/location_card.dart';
import '../menu/menu.dart';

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
  void _handleLocationTap(LocationData location) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Menu(
          urlIdentifier: location.urlIdentifier,
          locationName: location.title,
          nutritionTargets: widget.nutritionTargets,
          isStatic: location.isStatic,
        ),
      ),
    );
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

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../screens/homepage/meal_pages/menu/widgets/menu_models.dart';

/// A compact card widget displaying dietary preferences and allergen information.
class DietaryInfoCard extends StatelessWidget {
  final List<String> properties;
  final List<String> allergens;

  const DietaryInfoCard({
    super.key,
    required this.properties,
    required this.allergens,
  });

  String _normalizeProperty(String prop) {
    return prop.toLowerCase().replaceAll(' ', '-');
  }

  String? _findIconForProperty(String prop) {
    final normalized = _normalizeProperty(prop);
    for (final entry in dietaryIconMap.entries) {
      if (_normalizeProperty(entry.key) == normalized) {
        return entry.value;
      }
    }
    return null;
  }

  String _findDisplayNameForProperty(String prop) {
    final normalized = _normalizeProperty(prop);
    for (final key in dietaryIconMap.keys) {
      if (_normalizeProperty(key) == normalized) {
        return key;
      }
    }
    return prop;
  }

  @override
  Widget build(BuildContext context) {
    final validProperties =
        properties.where((prop) => _findIconForProperty(prop) != null).toList();

    // Don't show the card if there's no data at all
    if (validProperties.isEmpty && allergens.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (validProperties.isNotEmpty) ...[
              Row(
                children: [
                  Text(
                    'Dietary: ',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(width: 4),
                  ...validProperties.map((property) {
                    final iconFile = _findIconForProperty(property)!;
                    final displayName = _findDisplayNameForProperty(property);
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Tooltip(
                        message: displayName,
                        child: Container(
                          width: 26,
                          height: 26,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            shape: BoxShape.circle,
                          ),
                          child: SvgPicture.asset(
                            'assets/dietary-preferences/$iconFile',
                            width: 20,
                            height: 20,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
            if (validProperties.isNotEmpty && allergens.isNotEmpty)
              const SizedBox(height: 8),
            if (allergens.isNotEmpty)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Allergens: ',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  Expanded(
                    child: Text(
                      allergens
                          .map((a) => a.isNotEmpty
                              ? '${a[0].toUpperCase()}${a.substring(1)}'
                              : a)
                          .join(', '),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.orange[700],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

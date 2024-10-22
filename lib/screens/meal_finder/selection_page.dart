import 'package:flutter/material.dart';
import 'package:carolina_calories/screens/meal_finder/menu.dart';
import '../../config/app_theme.dart';
import '../../models/food_entry.dart';

class SelectionPage extends StatefulWidget {
  final Map<String, dynamic>? nutritionTargets;

  const SelectionPage({
    super.key,
    required this.nutritionTargets,
  });

  @override
  State<SelectionPage> createState() => _SelectionPageState();
}

class _SelectionPageState extends State<SelectionPage> {
  void _navigateToMenu(BuildContext context, String location) async {
    String menuUrl = (location == 'chase')
        ? 'https://dining.unc.edu/locations/chase/?date=today'
        : 'https://dining.unc.edu/locations/top-of-lenoir/?date=today';

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MenuPage(
          menuUrl: menuUrl,
          locationName: location,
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
        title: const Text(
          'Select Dining Hall',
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Where would you like to eat?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                _buildDiningHallCard(
                  context,
                  'Chase Dining Hall',
                  'South Campus',
                  'chase',
                  Icons.restaurant_menu,
                ),
                const SizedBox(height: 16),
                _buildDiningHallCard(
                  context,
                  'Top of Lenoir',
                  'North Campus',
                  'lenoir',
                  Icons.restaurant_sharp,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDiningHallCard(BuildContext context, String title,
      String location, String navigationKey, IconData icon) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () => _navigateToMenu(context, navigationKey),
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

import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../config/app_theme.dart';

class CarolinaNutritionInfo extends StatefulWidget {
  final FoodItem foodItem;
  final Map<String, dynamic>? nutritionTargets;

  const CarolinaNutritionInfo({
    super.key,
    required this.foodItem,
    required this.nutritionTargets,
  });

  @override
  State<CarolinaNutritionInfo> createState() => _CarolinaNutritionInfoState();
}

class _CarolinaNutritionInfoState extends State<CarolinaNutritionInfo> {
  Map<String, String> nutritionInfo = {};
  bool isLoading = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isFavorite = false;

  double multiplier = 1.0;

  @override
  void initState() {
    super.initState();
    _checkIfFavorite();
    _processNutrition();
  }

  void _processNutrition() {
    final nutrition = widget.foodItem.nutrition;
    if (nutrition == null) {
      setState(() {
        isLoading = false;
      });
      return;
    }

    setState(() {
      nutritionInfo = {
        'Calories': nutrition.calories?.toString() ?? '0',
        'Protein': '${nutrition.protein?.toString() ?? '0'} g',
        'Total Carbohydrate': '${nutrition.totalCarbohydrates?.toString() ?? '0'} g',
        'Total Fat': '${nutrition.totalFat?.toString() ?? '0'} g',
        'Saturated Fat': '${nutrition.saturatedFat?.toString() ?? '0'} g',
        'Trans Fat': '${nutrition.transFat?.toString() ?? '0'} g',
        'Cholesterol': '${nutrition.cholesterol?.toString() ?? '0'} mg',
        'Sodium': '${nutrition.sodium?.toString() ?? '0'} mg',
        'Dietary Fiber': '${nutrition.dietaryFiber?.toString() ?? '0'} g',
        'Sugars': '${nutrition.sugars?.toString() ?? '0'} g',
        'Amount Per Serving': nutrition.servingSize ?? '1 serving',
      };
      isLoading = false;
    });
  }

  Future<void> _checkIfFavorite() async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('menu_favorites')
          .doc(widget.foodItem.name)
          .get();

      if (!mounted) return;
      setState(() {
        _isFavorite = doc.exists;
      });
    } catch (e) {
      debugPrint('Error checking favorite status: $e');
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      final foodEntry = _createFoodEntry();

      if (_isFavorite) {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('menu_favorites')
            .doc(widget.foodItem.name)
            .delete();
      } else {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('menu_favorites')
            .doc(widget.foodItem.name)
            .set(foodEntry.toJson());
      }

      if (!mounted) return;
      setState(() {
        _isFavorite = !_isFavorite;
      });
    } catch (e) {
      debugPrint('Error toggling favorite: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Main Content
          isLoading
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(color: AppTheme.carolinaBlue),
                      const SizedBox(height: 16),
                      Text(
                        "Loading nutrition information...",
                        style: const TextStyle(
                          color: AppTheme.navyBlue,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
              : nutritionInfo.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Nutrition information not available',
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Please try again or select a different item',
                            style: Theme.of(context).textTheme.bodyLarge,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : CustomScrollView(
                      slivers: [
                        // Custom App Bar + Header Section
                        SliverAppBar(
                          expandedHeight: 300,
                          pinned: true,
                          backgroundColor: AppTheme.carolinaBlue,
                          flexibleSpace: FlexibleSpaceBar(
                            background: Container(
                              decoration: const BoxDecoration(
                                color: AppTheme.carolinaBlue,
                                borderRadius: BorderRadius.only(
                                  bottomLeft: Radius.circular(30),
                                  bottomRight: Radius.circular(30),
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  const SizedBox(height: 100),
                                  Text(
                                    widget.foodItem.name,
                                    style: const TextStyle(
                                      color: AppTheme.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: _buildCalorieCard(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          leading: IconButton(
                            icon: const Icon(Icons.arrow_back_ios,
                                color: AppTheme.white),
                            onPressed: () => context.pop(),
                          ),
                          actions: [
                            IconButton(
                              icon: Icon(
                                _isFavorite ? Icons.star : Icons.star_border,
                                color: Colors.white,
                                size: 32,
                              ),
                              onPressed: _toggleFavorite,
                            ),
                          ],
                          title: const Text(
                            "Nutrition Details",
                            style: TextStyle(
                              color: AppTheme.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          centerTitle: true,
                        ),
                        // Nutrition Sections
                        SliverPadding(
                          padding: const EdgeInsets.all(16),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              _buildMultiplierCounter(),
                              _buildMacronutrients(),
                              const SizedBox(height: 16),
                              _buildDetailedNutrients(),
                              const SizedBox(height: 16),
                              _buildVitaminsMinerals(),
                              const SizedBox(height: 96),
                            ]),
                          ),
                        ),
                      ],
                    ),
        ],
      ),
      floatingActionButton: isLoading || nutritionInfo.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: _addToDaily,
              label: Text(
                  'Add ${(multiplier % 1 == 0) ? multiplier.toInt().toString() : multiplier.toStringAsFixed(1)} serving${multiplier != 1.0 ? 's' : ''} to Daily Log'),
              icon: const Icon(Icons.add),
              backgroundColor: AppTheme.carolinaBlue,
            ),
    );
  }

  void _addToDaily() {
    final foodEntry = _createFoodEntry();
    context.pop([foodEntry]);
  }

  FoodEntry _createFoodEntry() {
    return FoodEntry(
      foodItem: widget.foodItem.name,
      multiplier: multiplier,
      calories: widget.foodItem.nutrition?.calories?.toDouble() ?? 0,
      protein: widget.foodItem.nutrition?.protein ?? 0,
      carbs: widget.foodItem.nutrition?.totalCarbohydrates ?? 0,
      fat: widget.foodItem.nutrition?.totalFat ?? 0,
      saturatedFat: widget.foodItem.nutrition?.saturatedFat ?? 0,
      transFat: widget.foodItem.nutrition?.transFat ?? 0,
      cholesterol: widget.foodItem.nutrition?.cholesterol ?? 0,
      fiber: widget.foodItem.nutrition?.dietaryFiber ?? 0,
      sugar: widget.foodItem.nutrition?.sugars ?? 0,
      sodium: widget.foodItem.nutrition?.sodium ?? 0,
    );
  }

  String _calculatePercentage(String nutrient, String value) {
    double? target;

    // Map nutrient names to their corresponding keys in nutritionTargets
    switch (nutrient) {
      case 'Total Fat':
        target = widget.nutritionTargets?['fat']?.toDouble() ?? 65;
        break;
      case 'Protein':
        target = widget.nutritionTargets?['protein']?.toDouble() ?? 50;
        break;
      case 'Total Carbohydrate':
        target = widget.nutritionTargets?['carbs']?.toDouble() ?? 300;
        break;
      case 'Saturated Fat':
        target = widget.nutritionTargets?['saturatedFat']?.toDouble() ?? 20;
        break;
      case 'Trans Fat':
        target = widget.nutritionTargets?['transFat']?.toDouble() ?? 2;
        break;
      case 'Cholesterol':
        target = widget.nutritionTargets?['cholesterol']?.toDouble() ?? 300;
        break;
      case 'Sodium':
        target = widget.nutritionTargets?['sodium']?.toDouble() ?? 2300;
        break;
      case 'Dietary Fiber':
        target = widget.nutritionTargets?['fiber']?.toDouble() ?? 25;
        break;
      case 'Sugars':
        target = widget.nutritionTargets?['sugar']?.toDouble() ?? 50;
        break;
      case 'Calcium':
        target = widget.nutritionTargets?['calcium']?.toDouble() ?? 1000;
        break;
      case 'Iron':
        target = widget.nutritionTargets?['iron']?.toDouble() ?? 8;
        break;
      case 'Potassium':
        target = widget.nutritionTargets?['potassium']?.toDouble() ?? 3500;
        break;
      case 'Vitamin D':
        target = widget.nutritionTargets?['vitaminD']?.toDouble() ?? 20;
        break;
    }

    if (target == null) return '';

    // Extract numeric value and remove units
    final numericValue =
        double.tryParse(value.replaceAll(RegExp(r'[^\d.]'), ''));

    if (numericValue == null) return '';

    final percentage = (numericValue / target * 100).round();
    return '$percentage%';
  }

  Widget _buildCalorieCard() {
    final calories =
        double.tryParse(_findValue('Calories').replaceAll(',', '')) ?? 0;
    final targetCalories =
        widget.nutritionTargets?['calories']?.toDouble() ?? 2000;
    final percentage = ((calories / targetCalories) * 100).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            _findValue('Calories'),
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: AppTheme.navyBlue,
            ),
          ),
          Text(
            'calories',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.carolinaBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.carolinaBlue),
            ),
            child: Text(
              '$percentage% of daily goal',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.carolinaBlue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultiplierCounter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.remove),
          onPressed: () {
            if (multiplier > 0.5) {
              if (mounted) {
                setState(() {
                  multiplier -= 0.5;
                });
              }
            }
          },
        ),
        Container(
          width: 48,
          alignment: Alignment.center,
          child: Text(
            (multiplier % 1 == 0)
                ? multiplier.toInt().toString()
                : multiplier.toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.navyBlue,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () {
            if (mounted) {
              setState(() {
                multiplier += 0.5;
              });
            }
          },
        ),
      ],
    );
  }

  Widget _buildMacronutrients() {
    final servingSize = _findValue('Amount Per Serving');

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Macronutrients',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navyBlue,
                  ),
                ),
                if (servingSize.isNotEmpty)
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'Serving Size: ',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[800],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: servingSize,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMacroCircle('Protein', 'Protein'),
                _buildMacroCircle('Carbs', 'Total Carbohydrate'),
                _buildMacroCircle('Fat', 'Total Fat'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroCircle(String label, String nutrientKey) {
    final value = _findValue(nutrientKey);
    final percentage = _calculatePercentage(nutrientKey, value);

    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.carolinaBlue, width: 3),
              ),
              child: Center(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navyBlue,
                  ),
                ),
              ),
            ),
            if (percentage.isNotEmpty)
              Positioned(
                bottom: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.carolinaBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    percentage,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailedNutrients() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detailed Nutrients',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.navyBlue,
              ),
            ),
            const Divider(height: 24),
            _buildNutrientRow('Saturated Fat'),
            _buildNutrientRow('Trans Fat'),
            _buildNutrientRow('Cholesterol'),
            _buildNutrientRow('Sodium'),
            _buildNutrientRow('Dietary Fiber'),
            _buildNutrientRow('Sugars'),
          ],
        ),
      ),
    );
  }

  Widget _buildVitaminsMinerals() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vitamins & Minerals',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.navyBlue,
              ),
            ),
            const Divider(height: 24),
            _buildNutrientRow('Calcium'),
            _buildNutrientRow('Iron'),
            _buildNutrientRow('Potassium'),
            _buildNutrientRow('Vitamin D'),
          ],
        ),
      ),
    );
  }

  Widget _buildNutrientRow(String nutrient) {
    final value = _findValue(nutrient);
    if (value.isEmpty) return const SizedBox.shrink();

    final percentage = _calculatePercentage(nutrient, value);

    String roundedValue = value.trim().split(' ').length > 1
        ? '${(double.tryParse(value.split(' ')[0]) ?? 0).toStringAsFixed(1)} ${value.split(' ')[1]}'
        : (double.tryParse(value) ?? 0).toStringAsFixed(1);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              nutrient,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              value.split(' ').length > 1 ? roundedValue : value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.navyBlue,
              ),
            ),
          ),
          if (percentage.isNotEmpty)
            Container(
              width: 45,
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.carolinaBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.carolinaBlue),
              ),
              child: Text(
                percentage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.carolinaBlue,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _findValue(String nutrient) {
    return nutritionInfo[nutrient] ?? '';
  }
}
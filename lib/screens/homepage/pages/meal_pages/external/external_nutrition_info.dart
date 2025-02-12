// Nutrition Info Page
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../config/app_theme.dart';
import '../../../../../models/food_entry.dart';

class ExternalNutritionInfo extends StatefulWidget {
  final FoodEntry foodEntry;
  final Map<String, dynamic>? nutritionTargets;

  const ExternalNutritionInfo({
    super.key,
    required this.foodEntry,
    required this.nutritionTargets,
  });

  @override
  State<ExternalNutritionInfo> createState() => _ExternalNutritionInfoState();
}

class _ExternalNutritionInfoState extends State<ExternalNutritionInfo> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isFavorite = false;

  double multiplier = 1.0;

  @override
  void initState() {
    super.initState();
    _checkIfFavorite();
  }

  Future<void> _checkIfFavorite() async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('menu_favorites')
          .doc(widget.foodEntry.foodItem)
          .get();

      setState(() {
        _isFavorite = doc.exists;
      });
    } catch (e) {
      debugPrint('Error checking favorite status: $e');
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      if (_isFavorite) {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('menu_favorites')
            .doc(widget.foodEntry.foodItem)
            .delete();
      } else {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('menu_favorites')
            .doc(widget.foodEntry.foodItem)
            .set(widget.foodEntry.toJson());
      }

      setState(() {
        _isFavorite = !_isFavorite;
      });
    } catch (e) {
      debugPrint('Error toggling favorite: $e');
    }
  }

  String _calculatePercentage(String nutrient, double value) {
    double? target;

    switch (nutrient) {
      case 'Total Fat':
        target = widget.nutritionTargets?['fat']?.toDouble();
        break;
      case 'Protein':
        target = widget.nutritionTargets?['protein']?.toDouble();
        break;
      case 'Total Carbohydrate':
        target = widget.nutritionTargets?['carbs']?.toDouble();
        break;
      case 'Cholesterol':
        target = widget.nutritionTargets?['cholesterol']?.toDouble();
        break;
      case 'Sodium':
        target = widget.nutritionTargets?['sodium']?.toDouble();
        break;
      case 'Dietary Fiber':
        target = widget.nutritionTargets?['fiber']?.toDouble();
        break;
      case 'Sugars':
        target = widget.nutritionTargets?['sugar']?.toDouble();
        break;
      case 'Calcium':
        target = widget.nutritionTargets?['calcium']?.toDouble();
        break;
      case 'Iron':
        target = widget.nutritionTargets?['iron']?.toDouble();
        break;
      case 'Potassium':
        target = widget.nutritionTargets?['potassium']?.toDouble();
        break;
      case 'Vitamin D':
        target = widget.nutritionTargets?['vitaminD']?.toDouble();
        break;
    }

    if (target == null) return '';

    final percentage = (value / target * 100).round();
    return '$percentage%';
  }

  Widget _buildCalorieCard() {
    final targetCalories =
        widget.nutritionTargets?['calories']?.toDouble() ?? 2000;
    final percentage =
        ((widget.foodEntry.calories / targetCalories) * 100).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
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
            '${widget.foodEntry.calories.toInt()}',
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'calories',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.blue),
            ),
            child: Text(
              '$percentage% of daily goal',
              style: const TextStyle(
                fontSize: 14,
                color: Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Custom App Bar + Header Section
          SliverAppBar(
            expandedHeight: 300, // Adjust this value as needed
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
                    const SizedBox(height: 100), // Space for app bar
                    Text(
                      widget.foodEntry.foodItem,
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
              icon: const Icon(Icons.arrow_back_ios, color: AppTheme.white),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addToDaily,
        label: Text(
            'Add ${(multiplier % 1 == 0) ? multiplier.toInt().toString() : multiplier.toStringAsFixed(1)} serving${multiplier != 1.0 ? 's' : ''} to Daily Log'),
        icon: const Icon(Icons.add),
        backgroundColor: AppTheme.carolinaBlue,
      ),
    );
  }

  void _addToDaily() {
    FoodEntry foodEntry = FoodEntry(
      foodItem: widget.foodEntry.foodItem,
      multiplier: multiplier,
      calories: widget.foodEntry.calories,
      protein: widget.foodEntry.protein,
      carbs: widget.foodEntry.carbs,
      fat: widget.foodEntry.fat,
      saturatedFat: widget.foodEntry.saturatedFat,
      transFat: widget.foodEntry.transFat,
      cholesterol: widget.foodEntry.cholesterol,
      fiber: widget.foodEntry.fiber,
      sugar: widget.foodEntry.sugar,
    );
    final foodEntries = [foodEntry];
    context.pop(foodEntries);
  }

  Widget _buildMultiplierCounter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.remove),
          onPressed: () {
            if (multiplier > 0.5) {
              setState(() {
                multiplier -= 0.5;
              });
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
            setState(() {
              multiplier += 0.5;
            });
          },
        ),
      ],
    );
  }

  Widget _buildMacronutrients() {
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
              'Macronutrients',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.navyBlue,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMacroCircle(
                    'Protein', widget.foodEntry.protein, 'Protein'),
                _buildMacroCircle(
                    'Carbs', widget.foodEntry.carbs, 'Total Carbohydrate'),
                _buildMacroCircle('Fat', widget.foodEntry.fat, 'Total Fat'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroCircle(String label, double value, String nutrientKey) {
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
                  '${value.round()} g',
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
            _buildNutrientRow(
                'Cholesterol', widget.foodEntry.cholesterol, 'mg'),
            _buildNutrientRow('Sodium', widget.foodEntry.sodium, 'mg'),
            _buildNutrientRow('Dietary Fiber', widget.foodEntry.fiber, 'g'),
            _buildNutrientRow('Sugars', widget.foodEntry.sugar, 'g'),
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
            // TODO: Uncomment these lines after adding the fields to the FoodEntry model
            // _buildNutrientRow('Calcium', widget.foodEntry.calcium, 'mg'),
            // _buildNutrientRow('Iron', widget.foodEntry.iron, 'mg'),
            // _buildNutrientRow('Potassium', widget.foodEntry.potassium, 'mg'),
            // _buildNutrientRow('Vitamin D', widget.foodEntry.vitaminD, 'mcg'),
            Center(
              child: Text(
                '\nComing Soon!\n',
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.grey[700],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutrientRow(String nutrient, double value, String unit) {
    if (value == 0.0) return const SizedBox.shrink();

    final percentage = _calculatePercentage(nutrient, value);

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
              '$value $unit',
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
}

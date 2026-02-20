import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../config/app_theme.dart';
import '../../../../models/food_entry.dart';
import '../../../../widgets/nutrition/multiplier_counter.dart';
import '../../../../widgets/nutrition/calorie_display_card.dart';
import '../widgets/macronutrients_card.dart';
import '../widgets/detailed_nutrients_card.dart';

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
    Navigator.pop(context, [foodEntry]);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                MultiplierCounter(
                  multiplier: multiplier,
                  onChanged: (value) {
                    setState(() => multiplier = value);
                  },
                ),
                MacronutrientsCard(
                  proteinValue: '${widget.foodEntry.protein.round()} g',
                  carbsValue: '${widget.foodEntry.carbs.round()} g',
                  fatValue: '${widget.foodEntry.fat.round()} g',
                  proteinPercentage:
                      _calculatePercentage('Protein', widget.foodEntry.protein),
                  carbsPercentage: _calculatePercentage(
                      'Total Carbohydrate', widget.foodEntry.carbs),
                  fatPercentage:
                      _calculatePercentage('Total Fat', widget.foodEntry.fat),
                ),
                const SizedBox(height: 16),
                DetailedNutrientsCard(
                  nutrients: [
                    NutrientData(
                      name: 'Cholesterol',
                      value: '${widget.foodEntry.cholesterol} mg',
                      percentage: _calculatePercentage(
                          'Cholesterol', widget.foodEntry.cholesterol),
                    ),
                    NutrientData(
                      name: 'Sodium',
                      value: '${widget.foodEntry.sodium} mg',
                      percentage: _calculatePercentage(
                          'Sodium', widget.foodEntry.sodium),
                    ),
                    NutrientData(
                      name: 'Dietary Fiber',
                      value: '${widget.foodEntry.fiber} g',
                      percentage: _calculatePercentage(
                          'Dietary Fiber', widget.foodEntry.fiber),
                    ),
                    NutrientData(
                      name: 'Sugars',
                      value: '${widget.foodEntry.sugar} g',
                      percentage: _calculatePercentage(
                          'Sugars', widget.foodEntry.sugar),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const DetailedNutrientsCard(
                  title: 'Vitamins & Minerals',
                  nutrients: [],
                ),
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

  Widget _buildAppBar() {
    final targetCalories =
        widget.nutritionTargets?['calories']?.toDouble() ?? 2000;

    return SliverAppBar(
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
                child: CalorieDisplayCard(
                  calories: widget.foodEntry.calories,
                  targetCalories: targetCalories,
                ),
              ),
            ],
          ),
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: AppTheme.white),
        onPressed: () => Navigator.pop(context),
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
    );
  }
}

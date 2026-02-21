import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../config/app_theme.dart';
import '../../../../widgets/nutrition/multiplier_counter.dart';
import '../../../../widgets/nutrition/calorie_display_card.dart';
import '../../../../widgets/nutrition/dietary_info_card.dart';
import '../select/widgets/macronutrients_card.dart';
import '../select/widgets/detailed_nutrients_card.dart';

class NutritionInfo extends StatefulWidget {
  final FoodItem foodItem;
  final Map<String, dynamic>? nutritionTargets;
  final DateTime? selectedDate;

  const NutritionInfo({
    super.key,
    required this.foodItem,
    required this.nutritionTargets,
    this.selectedDate,
  });

  @override
  State<NutritionInfo> createState() => _NutritionInfoState();
}

class _NutritionInfoState extends State<NutritionInfo> {
  Map<String, String> nutritionInfo = {};
  bool isLoading = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isFavorite = false;

  double multiplier = 1.0;

  final ScrollController _scrollController = ScrollController();
  bool _showTitle = false;

  bool get _isFutureDate {
    if (widget.selectedDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(widget.selectedDate!.year, widget.selectedDate!.month, widget.selectedDate!.day);
    return selected.isAfter(today);
  }

  @override
  void initState() {
    super.initState();
    _checkIfFavorite();
    _processNutrition();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Show title when scrolled past ~200 pixels (when name/calorie section is hidden)
    final shouldShowTitle = _scrollController.offset > 200;
    if (shouldShowTitle != _showTitle) {
      setState(() => _showTitle = shouldShowTitle);
    }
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
        'Total Carbohydrate':
            '${nutrition.totalCarbohydrates?.toString() ?? '0'} g',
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
      final foodEntry =
          FoodEntry.fromFoodItem(widget.foodItem, multiplier: multiplier);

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

  void _addToDaily() {
    final foodEntry =
        FoodEntry.fromFoodItem(widget.foodItem, multiplier: multiplier);
    Navigator.pop(context, [foodEntry]);
  }

  String _findValue(String nutrient) {
    return nutritionInfo[nutrient] ?? '';
  }

  String _calculatePercentage(String nutrient, String value) {
    double? target;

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

    final numericValue =
        double.tryParse(value.replaceAll(RegExp(r'[^\d.]'), ''));

    if (numericValue == null) return '';

    final percentage = (numericValue / target * 100).round();
    return '$percentage%';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          isLoading
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: AppTheme.carolinaBlue),
                      SizedBox(height: 16),
                      Text(
                        "Loading nutrition information...",
                        style: TextStyle(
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
                      controller: _scrollController,
                      slivers: [
                        _buildAppBar(),
                        SliverPadding(
                          padding: const EdgeInsets.all(16),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              MultiplierCounter(
                                multiplier: multiplier,
                                onChanged: (value) {
                                  if (mounted) {
                                    setState(() => multiplier = value);
                                  }
                                },
                              ),
                              MacronutrientsCard(
                                proteinValue: _findValue('Protein'),
                                carbsValue: _findValue('Total Carbohydrate'),
                                fatValue: _findValue('Total Fat'),
                                proteinPercentage: _calculatePercentage(
                                    'Protein', _findValue('Protein')),
                                carbsPercentage: _calculatePercentage(
                                    'Total Carbohydrate',
                                    _findValue('Total Carbohydrate')),
                                fatPercentage: _calculatePercentage(
                                    'Total Fat', _findValue('Total Fat')),
                                servingSize: _findValue('Amount Per Serving'),
                              ),
                              const SizedBox(height: 16),
                              DetailedNutrientsCard(
                                nutrients: [
                                  NutrientData(
                                    name: 'Saturated Fat',
                                    value: _findValue('Saturated Fat'),
                                    percentage: _calculatePercentage(
                                        'Saturated Fat',
                                        _findValue('Saturated Fat')),
                                  ),
                                  NutrientData(
                                    name: 'Trans Fat',
                                    value: _findValue('Trans Fat'),
                                    percentage: _calculatePercentage(
                                        'Trans Fat', _findValue('Trans Fat')),
                                  ),
                                  NutrientData(
                                    name: 'Cholesterol',
                                    value: _findValue('Cholesterol'),
                                    percentage: _calculatePercentage(
                                        'Cholesterol',
                                        _findValue('Cholesterol')),
                                  ),
                                  NutrientData(
                                    name: 'Sodium',
                                    value: _findValue('Sodium'),
                                    percentage: _calculatePercentage(
                                        'Sodium', _findValue('Sodium')),
                                  ),
                                  NutrientData(
                                    name: 'Dietary Fiber',
                                    value: _findValue('Dietary Fiber'),
                                    percentage: _calculatePercentage(
                                        'Dietary Fiber',
                                        _findValue('Dietary Fiber')),
                                  ),
                                  NutrientData(
                                    name: 'Sugars',
                                    value: _findValue('Sugars'),
                                    percentage: _calculatePercentage(
                                        'Sugars', _findValue('Sugars')),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              DetailedNutrientsCard(
                                title: 'Vitamins & Minerals',
                                nutrients: [
                                  NutrientData(
                                    name: 'Calcium',
                                    value: _findValue('Calcium'),
                                    percentage: _calculatePercentage(
                                        'Calcium', _findValue('Calcium')),
                                  ),
                                  NutrientData(
                                    name: 'Iron',
                                    value: _findValue('Iron'),
                                    percentage: _calculatePercentage(
                                        'Iron', _findValue('Iron')),
                                  ),
                                  NutrientData(
                                    name: 'Potassium',
                                    value: _findValue('Potassium'),
                                    percentage: _calculatePercentage(
                                        'Potassium', _findValue('Potassium')),
                                  ),
                                  NutrientData(
                                    name: 'Vitamin D',
                                    value: _findValue('Vitamin D'),
                                    percentage: _calculatePercentage(
                                        'Vitamin D', _findValue('Vitamin D')),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              DietaryInfoCard(
                                properties: widget.foodItem.properties,
                                allergens: widget.foodItem.allergens,
                              ),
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
                  '${_isFutureDate ? 'Plan' : 'Log'} ${(multiplier % 1 == 0) ? multiplier.toInt().toString() : multiplier.toStringAsFixed(1)} serving${multiplier != 1.0 ? 's' : ''}'),
              icon: const Icon(Icons.add),
              backgroundColor: AppTheme.carolinaBlue,
            ),
    );
  }

  Widget _buildAppBar() {
    final calories =
        double.tryParse(_findValue('Calories').replaceAll(',', '')) ?? 0;
    final targetCalories =
        widget.nutritionTargets?['calories']?.toDouble() ?? 2000;

    return SliverAppBar(
      expandedHeight: 320,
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
                child: CalorieDisplayCard(
                  calories: calories,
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
      title: AnimatedOpacity(
        opacity: _showTitle ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: Text(
          widget.foodItem.name,
          style: const TextStyle(
            color: AppTheme.white,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      centerTitle: true,
    );
  }
}

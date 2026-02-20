import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:carolina_calories/utils/void_methods/success_message.dart';
import 'package:flutter/material.dart';
import 'package:carolina_calories/models/food_entry.dart';
import '../../../../../config/app_theme.dart';
import 'log_indicators.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EntryCard extends StatefulWidget {
  final FoodEntry entry;
  final Map<String, dynamic>? nutritionTargets;
  final bool isToday;
  final Function(FoodEntry) onRemove;
  final Function(FoodEntry) onAdd;

  const EntryCard({
    super.key,
    required this.entry,
    required this.nutritionTargets,
    required this.isToday,
    required this.onRemove,
    required this.onAdd,
  });

  @override
  State<EntryCard> createState() => _EntryCardState();
}

class _EntryCardState extends State<EntryCard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _checkIfFavorite();
  }

  Future<void> _checkIfFavorite() async {
    final manualDoc = await _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('manual_favorites')
        .doc(widget.entry.foodItem)
        .get();

    final menuDoc = await _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('menu_favorites')
        .doc(widget.entry.foodItem)
        .get();

    if (mounted) {
      setState(() {
        _isFavorite = manualDoc.exists || menuDoc.exists;
      });
    }
  }

  Future<bool> _isManualFavorite(FoodEntry entry) async {
    final doc = await _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('manual_favorites')
        .doc(entry.foodItem)
        .get();
    return doc.exists;
  }

  Future<void> _showFavoriteTypeDialog(FoodEntry entry) async {
    return showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (BuildContext context) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'Add to Favorites',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                entry.foodItem,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              _buildFavoriteOption(
                icon: Icons.edit_note_rounded,
                title: 'Manual Entry',
                subtitle: 'Add to your personal saved items',
                onTap: () => _addToFavorites(entry, true),
              ),
              const SizedBox(height: 12),
              _buildFavoriteOption(
                icon: Icons.restaurant_menu_rounded,
                title: 'Menu Item',
                subtitle: 'Add to your saved menu items',
                onTap: () => _addToFavorites(entry, false),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFavoriteOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          onTap();
          Navigator.pop(context);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: Theme.of(context).primaryColor,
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
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addToFavorites(FoodEntry entry, bool isManual) async {
    try {
      FoodEntry favoriteEntry = FoodEntry(
        foodItem: entry.foodItem,
        multiplier: 1,
        calories: entry.calories,
        protein: entry.protein,
        carbs: entry.carbs,
        fat: entry.fat,
        fiber: entry.fiber,
        sugar: entry.sugar,
        cholesterol: entry.cholesterol,
        saturatedFat: entry.saturatedFat,
        transFat: entry.transFat,
        calcium: entry.calcium,
        iron: entry.iron,
        potassium: entry.potassium,
        vitaminD: entry.vitaminD,
        sodium: entry.sodium,
      );
      if (isManual) {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('manual_favorites')
            .doc(favoriteEntry.foodItem)
            .set(favoriteEntry.toJson());
      } else {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('menu_favorites')
            .doc(favoriteEntry.foodItem)
            .set(favoriteEntry.toJson());
      }
      setState(() {
        _isFavorite = true;
      });

      if (!mounted) return;
      showSuccessMessage('favorite-added', context);
    } catch (e) {
      showErrorMessage('favorite-failed', context);
    }
  }

  Future<void> _removeFromFavorites(FoodEntry entry, bool isManual) async {
    try {
      if (isManual) {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('manual_favorites')
            .doc(entry.foodItem)
            .delete();
      } else {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('menu_favorites')
            .doc(entry.foodItem)
            .delete();
      }
      setState(() {
        _isFavorite = false;
      });

      if (!mounted) return;
      showSuccessMessage('favorite-removed', context);
    } catch (e) {
      showErrorMessage('favorite-failed', context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final count = widget.entry.multiplier;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        shape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding: const EdgeInsets.all(16),
        leading: _buildCalorieBox(context, entry, count),
        title: _buildTitle(context, entry, count),
        children: [
          _buildExpandedContent(context, entry, count),
        ],
      ),
    );
  }

  Widget _buildCalorieBox(BuildContext context, FoodEntry entry, double count) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          '${(entry.calories * count).toStringAsFixed(0)}\ncal',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildTitle(BuildContext context, FoodEntry entry, double count) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.foodItem,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color:
                          Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'x${(count % 1 == 0) ? count.toInt().toString() : count.toStringAsFixed(1)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: Icon(
                      _isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: _isFavorite ? Colors.red : Colors.grey,
                    ),
                    onPressed: () async {
                      if (_isFavorite) {
                        final isManual = await _isManualFavorite(entry);
                        _removeFromFavorites(entry, isManual);
                      } else {
                        _showFavoriteTypeDialog(entry);
                      }
                    },
                    tooltip: 'Add to favorites',
                  ),
                ],
              ),
            ],
          ),
        ),
        if (widget.isToday) ...[
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            color: Colors.red[400],
            onPressed: () => widget.onRemove(entry),
            tooltip: 'Remove one',
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            color: Theme.of(context).primaryColor,
            onPressed: () => widget.onAdd(entry),
            tooltip: 'Add one more',
          ),
        ],
      ],
    );
  }

  Widget _buildExpandedContent(
      BuildContext context, FoodEntry entry, double count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 12),
        Text(
          'Total Values (x${(count % 1 == 0) ? count.toInt().toString() : count.toStringAsFixed(1)})',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 8),
        _buildMacronutrients(entry, count),
        const SizedBox(height: 16),
        _buildDietaryComponents(entry, count),
        const SizedBox(height: 16),
        _buildMineralsAndVitamins(entry, count),
      ],
    );
  }

  Widget _buildMacronutrients(FoodEntry entry, double count) {
    return Row(
      children: [
        Expanded(
          child: MacroIndicator(
            label: 'Protein',
            value: entry.protein * count,
            maxValue: widget.nutritionTargets?['protein'].toDouble() ?? 50,
            color: AppTheme.protein,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MacroIndicator(
            label: 'Carbs',
            value: entry.carbs * count,
            maxValue: widget.nutritionTargets?['carbs'].toDouble() ?? 250,
            color: AppTheme.carbs,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MacroIndicator(
            label: 'Fat',
            value: entry.fat * count,
            maxValue: widget.nutritionTargets?['fat'].toDouble() ?? 70,
            color: AppTheme.fats,
          ),
        ),
      ],
    );
  }

  Widget _buildDietaryComponents(FoodEntry entry, double count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dietary Components',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: NutrientDetail(
                label: 'Cholesterol',
                value: entry.cholesterol * count,
                target:
                    widget.nutritionTargets?['cholesterol']?.toDouble() ?? 300,
                threshold: 1.5,
                unit: 'mg',
                icon: Icons.monitor_heart_outlined,
                color: Colors.red[400]!,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Fiber',
                value: entry.fiber * count,
                target: widget.nutritionTargets?['fiber']?.toDouble() ?? 25,
                unit: 'g',
                icon: Icons.grass_outlined,
                color: Colors.green,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Sugar',
                value: entry.sugar * count,
                target: widget.nutritionTargets?['sugar']?.toDouble() ?? 25,
                threshold: 1.0,
                unit: 'g',
                icon: Icons.cookie_outlined,
                color: Colors.pink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: NutrientDetail(
                label: 'Saturated Fat',
                value: entry.saturatedFat * count,
                target:
                    widget.nutritionTargets?['saturatedFat']?.toDouble() ?? 20,
                threshold: 1.0,
                unit: 'g',
                icon: Icons.oil_barrel_outlined,
                color: Colors.red[400]!,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Trans Fat',
                value: entry.transFat * count,
                target: widget.nutritionTargets?['transFat']?.toDouble() ?? 2,
                unit: 'g',
                icon: Icons.fastfood_outlined,
                color: Colors.green,
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _buildMineralsAndVitamins(FoodEntry entry, double count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Minerals & Vitamins',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: NutrientDetail(
                label: 'Calcium',
                value: entry.calcium * count,
                target: widget.nutritionTargets?['calcium']?.toDouble() ?? 1000,
                threshold: 2.5,
                unit: 'mg',
                icon: Icons.bubble_chart_outlined,
                color: Colors.blue[300]!,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Iron',
                value: entry.iron * count,
                target: widget.nutritionTargets?['iron']?.toDouble() ?? 18,
                threshold: 5.5,
                unit: 'mg',
                icon: Icons.fitness_center_outlined,
                color: Colors.brown,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Potassium',
                value: entry.potassium * count,
                target:
                    widget.nutritionTargets?['potassium']?.toDouble() ?? 3500,
                threshold: 1.5,
                unit: 'mg',
                icon: Icons.bolt_outlined,
                color: Colors.purple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: NutrientDetail(
                label: 'Vitamin D',
                value: entry.vitaminD * count,
                target: widget.nutritionTargets?['vitaminD']?.toDouble() ?? 20,
                unit: 'mcg',
                icon: Icons.wb_sunny_outlined,
                color: Colors.orange,
              ),
            ),
            Expanded(
              child: NutrientDetail(
                label: 'Sodium',
                value: entry.sodium * count,
                target: widget.nutritionTargets?['sodium']?.toDouble() ?? 2300,
                threshold: 1.0,
                unit: 'mg',
                icon: Icons.water_drop_outlined,
                color: Colors.blue,
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }
}

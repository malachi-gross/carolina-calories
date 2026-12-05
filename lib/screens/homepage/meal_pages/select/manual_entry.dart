import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../models/food_entry.dart';
import '../../../../config/app_theme.dart';
import '../../../main_shell.dart';
import '../../../../widgets/nutrition/multiplier_counter.dart';
import 'widgets/date_meal_picker.dart';
import 'widgets/nutrition_form_fields.dart';

class ManualEntry extends StatefulWidget {
  final Map<String, dynamic>? nutritionTargets;

  const ManualEntry({
    super.key,
    this.nutritionTargets,
  });

  @override
  State<ManualEntry> createState() => _ManualEntryState();
}

class _ManualEntryState extends State<ManualEntry> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _foodItemController = TextEditingController();
  final Map<String, TextEditingController> _controllers = {};
  final ScrollController _scrollController = ScrollController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Map<String, bool> _isPercentageMode = {
    'iron': false,
    'calcium': false,
    'vitaminD': false,
    'potassium': false,
  };
  bool _isSavingToFavorites = false;
  bool _isStarred = false;

  double multiplier = 1.0;

  // Daily values based on FDA guidelines
  static const _dailyValues = {
    'iron': 18,
    'calcium': 1300,
    'vitaminD': 20,
    'potassium': 4700,
  };


  @override
  void initState() {
    super.initState();
    for (var field in [
      'calories',
      'protein',
      'carbs',
      'fat',
      'cholesterol',
      'fiber',
      'sugar',
      'calcium',
      'iron',
      'potassium',
      'vitaminD',
      'sodium'
    ]) {
      _controllers[field] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _foodItemController.dispose();
    _scrollController.dispose();
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  FoodEntry _createFoodEntry() {
    return FoodEntry(
      foodItem: _foodItemController.text,
      multiplier: multiplier,
      calories: double.parse(_controllers['calories']!.text),
      protein: double.parse(_controllers['protein']!.text),
      carbs: double.parse(_controllers['carbs']!.text),
      fat: double.parse(_controllers['fat']!.text),
      cholesterol: double.tryParse(_controllers['cholesterol']!.text) ?? 0,
      fiber: double.tryParse(_controllers['fiber']!.text) ?? 0,
      sugar: double.tryParse(_controllers['sugar']!.text) ?? 0,
      calcium: _isPercentageMode['calcium']!
          ? _percentageToAbsolute('calcium', _controllers['calcium']!.text)
          : (double.tryParse(_controllers['calcium']!.text) ?? 0),
      iron: _isPercentageMode['iron']!
          ? _percentageToAbsolute('iron', _controllers['iron']!.text)
          : (double.tryParse(_controllers['iron']!.text) ?? 0),
      potassium: _isPercentageMode['potassium']!
          ? _percentageToAbsolute('potassium', _controllers['potassium']!.text)
          : (double.tryParse(_controllers['potassium']!.text) ?? 0),
      vitaminD: _isPercentageMode['vitaminD']!
          ? _percentageToAbsolute('vitaminD', _controllers['vitaminD']!.text)
          : (double.tryParse(_controllers['vitaminD']!.text) ?? 0),
      sodium: double.tryParse(_controllers['sodium']!.text) ?? 0,
    );
  }

  Future<void> _saveToFavorites() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSavingToFavorites = true);

    try {
      final foodEntry = _createFoodEntry();
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('manual_favorites')
          .doc(foodEntry.foodItem)
          .set(foodEntry.toJson());

      if (!mounted) return;
      setState(() {
        _isStarred = true;
        _isSavingToFavorites = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSavingToFavorites = false);
      showErrorMessage('Error saving to favorites', context);
    }
  }

  double _percentageToAbsolute(String nutrient, String percentageValue) {
    final percentage = double.tryParse(percentageValue) ?? 0;
    return (percentage * _dailyValues[nutrient]!) / 100;
  }

  void _togglePercentageMode(String fieldName) {
    setState(() {
      _isPercentageMode[fieldName] = !_isPercentageMode[fieldName]!;
      if (_controllers[fieldName]!.text.isNotEmpty) {
        if (_isPercentageMode[fieldName]!) {
          final absolute = double.tryParse(_controllers[fieldName]!.text) ?? 0;
          final percentage = (absolute / _dailyValues[fieldName]!) * 100;
          _controllers[fieldName]!.text = percentage.toStringAsFixed(1);
        } else {
          final absolute =
              _percentageToAbsolute(fieldName, _controllers[fieldName]!.text);
          _controllers[fieldName]!.text = absolute.toStringAsFixed(1);
        }
      }
    });
  }


  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    // Show date/meal picker
    final result = await DateMealPicker.show(context);
    if (result == null || !mounted) return;

    final foodEntry = _createFoodEntry();
    final foodEntries = [foodEntry];

    if (result.isFutureDate) {
      // Route to meal planner
      final dateStr = DateFormat('yyyy-MM-dd').format(result.date);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainShell(
            navigationArgs: {
              'plannerEntries': foodEntries,
              'plannerDate': dateStr,
              'plannerMealTime': result.mealTime,
              'showMenuReturn': false,
              'lastMenuParams': '',
            },
          ),
        ),
      );
    } else {
      // Route to food log for today/past
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainShell(
            navigationArgs: {
              'foodLogEntries': foodEntries,
              'foodLogDate': result.date,
              'showMenuReturn': false,
              'lastMenuParams': '',
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Add Food Entry',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isStarred ? Icons.star : Icons.star_border,
              color: Colors.white,
            ),
            onPressed: _isSavingToFavorites ? null : _saveToFavorites,
            tooltip: 'Save to favorites',
          ),
        ],
      ),
      body: Stack(
        children: [
          GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppTheme.carolinaBlue,
                    AppTheme.carolinaBlue.withValues(alpha: 0.8),
                    Colors.white,
                  ],
                  stops: const [0.0, 0.2, 0.4],
                ),
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildFormCard(),
                          const SizedBox(height: 24),
                          MultiplierCounter(
                            multiplier: multiplier,
                            onChanged: (value) =>
                                setState(() => multiplier = value),
                          ),
                          const SizedBox(height: 24),
                          _buildSubmitButton(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_isSavingToFavorites)
            const LoadingOverlay(message: 'Saving to favorites...'),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    return Card(
      elevation: 8,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NutritionFormField(
              label: 'Food Item',
              controller: _foodItemController,
              icon: Icons.restaurant_menu,
              isTextInput: true,
            ),
            NutritionFormField(
              label: 'Calories',
              controller: _controllers['calories']!,
              suffix: 'kcal',
              icon: Icons.local_fire_department,
            ),
            const FormSectionTitle(title: 'Macronutrients'),
            Row(
              children: [
                Expanded(
                  child: NutritionFormField(
                    label: 'Protein',
                    controller: _controllers['protein']!,
                    suffix: 'g',
                    icon: Icons.egg,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: NutritionFormField(
                    label: 'Carbs',
                    controller: _controllers['carbs']!,
                    suffix: 'g',
                    icon: Icons.breakfast_dining,
                  ),
                ),
              ],
            ),
            NutritionFormField(
              label: 'Fat',
              controller: _controllers['fat']!,
              suffix: 'g',
              icon: Icons.opacity,
            ),
            const FormSectionTitle(title: 'Additional Nutrients'),
            Row(
              children: [
                Expanded(
                  child: NutritionFormField(
                    label: 'Fiber',
                    controller: _controllers['fiber']!,
                    required: false,
                    suffix: 'g',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: NutritionFormField(
                    label: 'Sugar',
                    controller: _controllers['sugar']!,
                    required: false,
                    suffix: 'g',
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: NutritionFormField(
                    label: 'Sodium',
                    controller: _controllers['sodium']!,
                    required: false,
                    suffix: 'mg',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: NutritionFormField(
                    label: 'Cholesterol',
                    controller: _controllers['cholesterol']!,
                    required: false,
                    suffix: 'mg',
                  ),
                ),
              ],
            ),
            const FormSectionTitle(title: 'Micronutrients'),
            PercentageToggleField(
              label: 'Calcium',
              controller: _controllers['calcium']!,
              suffix: 'mg',
              isPercentageMode: _isPercentageMode['calcium']!,
              onToggleMode: () => _togglePercentageMode('calcium'),
            ),
            const SizedBox(height: 16),
            PercentageToggleField(
              label: 'Iron',
              controller: _controllers['iron']!,
              suffix: 'mg',
              isPercentageMode: _isPercentageMode['iron']!,
              onToggleMode: () => _togglePercentageMode('iron'),
            ),
            const SizedBox(height: 16),
            PercentageToggleField(
              label: 'Vitamin D',
              controller: _controllers['vitaminD']!,
              suffix: 'mcg',
              isPercentageMode: _isPercentageMode['vitaminD']!,
              onToggleMode: () => _togglePercentageMode('vitaminD'),
            ),
            const SizedBox(height: 16),
            PercentageToggleField(
              label: 'Potassium',
              controller: _controllers['potassium']!,
              suffix: 'mg',
              isPercentageMode: _isPercentageMode['potassium']!,
              onToggleMode: () => _togglePercentageMode('potassium'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _submitForm,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.carolinaBlue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 4,
      ),
      child: Text(
        'Save ${(multiplier % 1 == 0) ? multiplier.toInt().toString() : multiplier.toStringAsFixed(1)} Food ${multiplier > 1 ? 'Entries' : 'Entry'}',
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

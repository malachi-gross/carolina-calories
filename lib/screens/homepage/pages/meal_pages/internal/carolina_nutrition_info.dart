import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/services/firebase_nutrition_service.dart';
import 'package:carolina_calories/utils/local_nutrition_cache.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../config/app_theme.dart';

class CarolinaNutritionInfo extends StatefulWidget {
  final String selectedItem;
  final String urlIdentifier;
  final Map<String, dynamic>? nutritionTargets;

  const CarolinaNutritionInfo({
    super.key,
    required this.selectedItem,
    required this.urlIdentifier,
    required this.nutritionTargets,
  });

  @override
  State<CarolinaNutritionInfo> createState() => _CarolinaNutritionInfoState();
}

class _CarolinaNutritionInfoState extends State<CarolinaNutritionInfo> {
  Map<String, String> nutritionInfo = {};
  bool isLoading = true;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final FirebaseFunctions _functions;
  bool _isFavorite = false;

  double multiplier = 1.0;

  @override
  void initState() {
    super.initState();
    // Initialize Firebase Functions with proper region
    _functions = FirebaseFunctions.instance;
    // Uncomment the line below if your functions are deployed to a specific region
    // _functions.useFunctionsEmulator('localhost', 5001); // for local testing
    
    _checkIfFavorite();
    _fetchNutritionFromCache();
  }
  
  Future<void> _fetchNutritionFromCache() async {
    try {
      debugPrint('Fetching nutrition for item: ${widget.selectedItem}');
      
      // First, try local cache for immediate response
      final localData = await LocalNutritionCache.getNutrition(widget.selectedItem);
      if (localData != null) {
        debugPrint('Local cache hit for ${widget.selectedItem}');
        _processNutritionFromDirectFetch(localData);
        return;
      }

      debugPrint('Local cache miss, fetching from Firebase');

      // Fetch directly from Firestore nutrition cache
      final nutritionData = await FirebaseNutritionService.getNutritionData(widget.selectedItem);
      
      if (nutritionData != null) {
        debugPrint('Found nutrition data in Firebase for ${widget.selectedItem}');
        
        // Cache locally for faster future access
        await LocalNutritionCache.setNutrition(widget.selectedItem, nutritionData.nutritionFacts);
        
        _processNutritionFromDirectFetch(nutritionData.nutritionFacts);
        return;
      }

      debugPrint('No nutrition data found in Firebase cache, trying cloud function');

      // Fallback to Firebase Functions if not in Firestore cache
      final getNutritionFunction = _functions.httpsCallable('getNutrition');
      final result = await getNutritionFunction.call({
        'foodItem': widget.selectedItem,
      });
      
      debugPrint('getNutrition function result: ${result.data}');
      
      if (result.data != null && result.data is Map && result.data['success'] == true) {
        final cloudNutritionData = result.data['data'] as Map<String, dynamic>;
        
        // Convert to string map for consistency
        Map<String, String> processedData = {};
        cloudNutritionData.forEach((key, value) {
          processedData[key] = value.toString();
        });
        
        debugPrint('Found nutrition data from cloud function: $processedData');
        
        // Cache locally for faster future access
        await LocalNutritionCache.setNutrition(widget.selectedItem, processedData);
        
        _processNutritionFromDirectFetch(processedData);
      } else {
        debugPrint('No nutrition data found, trying to refresh menu and retry');
        // Try to refresh the menu first, then retry
        await _refreshAndFindItem();
      }
    } catch (e) {
      debugPrint('Error fetching nutrition: $e');
      debugPrint('Error type: ${e.runtimeType}');
      
      // Try to refresh as fallback
      try {
        debugPrint('Attempting refresh as fallback');
        await _refreshAndFindItem();
      } catch (refreshError) {
        debugPrint('Refresh also failed: $refreshError');
        // Show error state only if refresh also fails
        setState(() {
          isLoading = false;
        });
        _showErrorDialog();
      }
    }
  }
  
  Future<void> _refreshAndFindItem() async {
    try {
      debugPrint('Refreshing menu to get latest nutrition data');
      final refreshFunction = _functions.httpsCallable('refreshMenu');
      final result = await refreshFunction.call({
        'location': widget.urlIdentifier,
        'date': 'today',
      });
      
      if (result.data != null && result.data is Map && result.data['success'] == true) {
        debugPrint('Menu refreshed, now trying to get nutrition data again');
        
        // After refresh, try to get nutrition data from Firebase first
        final nutritionData = await FirebaseNutritionService.getNutritionData(widget.selectedItem);
        
        if (nutritionData != null) {
          debugPrint('Found nutrition data in Firebase after refresh');
          await LocalNutritionCache.setNutrition(widget.selectedItem, nutritionData.nutritionFacts);
          _processNutritionFromDirectFetch(nutritionData.nutritionFacts);
          return;
        }
        
        // If still not in Firebase cache, try cloud function
        final getNutritionFunction = _functions.httpsCallable('getNutrition');
        final nutritionResult = await getNutritionFunction.call({
          'foodItem': widget.selectedItem,
        });
        
        if (nutritionResult.data != null && nutritionResult.data is Map && 
            nutritionResult.data['success'] == true) {
          final cloudNutritionData = nutritionResult.data['data'] as Map<String, dynamic>;
          
          // Convert to string map for consistency
          Map<String, String> processedData = {};
          cloudNutritionData.forEach((key, value) {
            processedData[key] = value.toString();
          });
          
          await LocalNutritionCache.setNutrition(widget.selectedItem, processedData);
          _processNutritionFromDirectFetch(processedData);
        } else {
          setState(() {
            isLoading = false;
          });
          _showErrorDialog();
        }
      } else {
        setState(() {
          isLoading = false;
        });
        _showErrorDialog();
      }
    } catch (e) {
      debugPrint('Error refreshing menu: $e');
      setState(() {
        isLoading = false;
      });
      _showErrorDialog();
    }
  }
  
  void _processNutritionFromDirectFetch(Map<String, String> nutritionData) {
    setState(() {
      isLoading = false;
      nutritionInfo = {
        'Calories': nutritionData['Calories'] ?? '0',
        'Protein': nutritionData['Protein']?.contains(' g') == true ? 
            nutritionData['Protein']! : '${nutritionData['Protein'] ?? '0'} g',
        'Total Carbohydrate': nutritionData['Carbs']?.contains(' g') == true ? 
            nutritionData['Carbs']! : '${nutritionData['Carbs'] ?? '0'} g',
        'Total Fat': nutritionData['Fat']?.contains(' g') == true ? 
            nutritionData['Fat']! : '${nutritionData['Fat'] ?? '0'} g',
        'Saturated Fat': nutritionData['Saturated Fat']?.contains(' g') == true ? 
            nutritionData['Saturated Fat']! : '${nutritionData['Saturated Fat'] ?? '0'} g',
        'Trans Fat': nutritionData['Trans Fat']?.contains(' g') == true ? 
            nutritionData['Trans Fat']! : '${nutritionData['Trans Fat'] ?? '0'} g',
        'Cholesterol': nutritionData['Cholesterol']?.contains(' mg') == true ? 
            nutritionData['Cholesterol']! : '${nutritionData['Cholesterol'] ?? '0'} mg',
        'Sodium': nutritionData['Sodium']?.contains(' mg') == true ? 
            nutritionData['Sodium']! : '${nutritionData['Sodium'] ?? '0'} mg',
        'Dietary Fiber': nutritionData['Fiber']?.contains(' g') == true ? 
            nutritionData['Fiber']! : '${nutritionData['Fiber'] ?? '0'} g',
        'Sugars': nutritionData['Sugar']?.contains(' g') == true ? 
            nutritionData['Sugar']! : '${nutritionData['Sugar'] ?? '0'} g',
        'Calcium': nutritionData['Calcium']?.contains(' mg') == true ? 
            nutritionData['Calcium']! : '${nutritionData['Calcium'] ?? '0'} mg',
        'Iron': nutritionData['Iron']?.contains(' mg') == true ? 
            nutritionData['Iron']! : '${nutritionData['Iron'] ?? '0'} mg',
        'Potassium': nutritionData['Potassium']?.contains(' mg') == true ? 
            nutritionData['Potassium']! : '${nutritionData['Potassium'] ?? '0'} mg',
        'Vitamin D': nutritionData['Vitamin D']?.contains(' mcg') == true ? 
            nutritionData['Vitamin D']! : '${nutritionData['Vitamin D'] ?? '0'} mcg',
        'Amount Per Serving': nutritionData['Amount Per Serving'] ?? '1 serving',
      };
    });
  }
  
  void _showErrorDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Item Not Found'),
        content: Text(
          'Could not find nutrition information for "${widget.selectedItem}". '
          'This item may no longer be available or the menu may have been updated.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _checkIfFavorite() async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('menu_favorites')
          .doc(widget.selectedItem)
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
      final foodEntry = FoodEntry(
        foodItem: widget.selectedItem,
        calories: double.tryParse(_findValue('Calories')) ?? 0,
        protein: double.tryParse(_findValue('Protein').split(' ').first) ?? 0,
        carbs: double.tryParse(
                _findValue('Total Carbohydrate').split(' ').first) ??
            0,
        fat: double.tryParse(_findValue('Total Fat').split(' ').first) ?? 0,
        cholesterol:
            double.tryParse(_findValue('Cholesterol').split(' ').first) ?? 0,
        fiber:
            double.tryParse(_findValue('Dietary Fiber').split(' ').first) ?? 0,
        sugar: double.tryParse(_findValue('Sugars').split(' ').first) ?? 0,
        calcium: double.tryParse(_findValue('Calcium').split(' ').first) ?? 0,
        iron: double.tryParse(_findValue('Iron').split(' ').first) ?? 0,
        potassium:
            double.tryParse(_findValue('Potassium').split(' ').first) ?? 0,
        vitaminD:
            double.tryParse(_findValue('Vitamin D').split(' ').first) ?? 0,
        sodium: double.tryParse(_findValue('Sodium').split(' ').first) ?? 0,
      );

      if (_isFavorite) {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('menu_favorites')
            .doc(widget.selectedItem)
            .delete();
      } else {
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .collection('menu_favorites')
            .doc(widget.selectedItem)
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
                                    widget.selectedItem,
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
    final foodEntry = FoodEntry(
      foodItem: widget.selectedItem,
      multiplier: multiplier,
      calories: double.parse(
          (double.tryParse(_findValue('Calories')) ?? 0).toStringAsFixed(1)),
      protein: double.parse(
          (double.tryParse(_findValue('Protein').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      carbs: double.parse(
          (double.tryParse(_findValue('Total Carbohydrate').split(' ').first) ??
                  0)
              .toStringAsFixed(1)),
      fat: double.parse(
          (double.tryParse(_findValue('Total Fat').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      saturatedFat: double.parse(
          (double.tryParse(_findValue('Saturated Fat').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      transFat: double.parse(
          (double.tryParse(_findValue('Trans Fat').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      cholesterol: double.parse(
          (double.tryParse(_findValue('Cholesterol').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      fiber: double.parse(
          (double.tryParse(_findValue('Dietary Fiber').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      sugar: double.parse(
          (double.tryParse(_findValue('Sugars').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      calcium: double.parse(
          (double.tryParse(_findValue('Calcium').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      iron: double.parse(
          (double.tryParse(_findValue('Iron').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      potassium: double.parse(
          (double.tryParse(_findValue('Potassium').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      vitaminD: double.parse(
          (double.tryParse(_findValue('Vitamin D').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
      sodium: double.parse(
          (double.tryParse(_findValue('Sodium').split(' ').first) ?? 0)
              .toStringAsFixed(1)),
    );

    final foodEntries = [foodEntry];

    context.pop(foodEntries);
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
    final calories = double.tryParse(_findValue('Calories')) ?? 0;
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
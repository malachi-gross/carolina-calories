import 'dart:convert';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
  String menuUrl = '';
  late WebViewController _controller;
  Map<String, String> nutritionInfo = {};
  bool isLoading = true;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isFavorite = false;

  double multiplier = 1.0;

  @override
  void initState() {
    super.initState();
    menuUrl =
        'https://dining.unc.edu/locations/${widget.urlIdentifier}/?date=today';
    _checkIfFavorite();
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
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            if (isLoading) {
              _fetchNutritionInfo();
            }
          },
        ),
      )
      ..addJavaScriptChannel('NutritionInfoChannel',
          onMessageReceived: (JavaScriptMessage message) =>
              _onMessageReceived(message.message))
      ..loadRequest(Uri.parse(menuUrl));
    return Scaffold(
      body: Stack(
        children: [
          // Hidden WebView
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 1,
              width: 1,
              child: WebViewWidget(controller: _controller),
            ),
          ),
          // Main Content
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
              : CustomScrollView(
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
      floatingActionButton: isLoading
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

  void _onMessageReceived(String message) {
    var data = json.decode(message);

    if (data is List) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        String dataString = data.join(', ');
        List<String> entries = dataString.split(', ');

        for (var entry in entries) {
          final match = RegExp(r'(.+?)\s+(\d+.*)').firstMatch(entry);
          if (match != null) {
            String nutrient = match.group(1)!.trim();
            String value = match.group(2)!.trim();
            nutritionInfo[nutrient] = value;
          }
        }
      });
    } else {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        nutritionInfo = {};
      });
    }
  }

  void _fetchNutritionInfo() async {
    String selectedItem = widget.selectedItem;

    // Allow some time for WebView to be fully loaded
    try {
      // Check if the WebView is ready by running a simple JavaScript
      await _controller.runJavaScript('true');
    } catch (e) {
      // If there's an error, wait a bit longer before trying again
      await Future.delayed(const Duration(milliseconds: 1));
    }
    print('Fetching nutrition info for $selectedItem');

    try {
      await _controller.runJavaScript('''
      const menuItems = document.querySelectorAll("li.menu-item-li a");
      let foundItem = null;

      for (let item of menuItems) {
        if (item.textContent.trim().includes("$selectedItem")) {
          foundItem = item;
          break;
        }
      }

      if (foundItem) {
        foundItem.click();

        setTimeout(() => {
          const nutritionSlider = document.querySelector("#nutrition-slider");
          if (nutritionSlider) {
            const nutritionFacts = [];
            const nutritionRows = nutritionSlider.querySelectorAll(".nutrition-facts-table tr");

            nutritionRows.forEach(row => {
              const label = row.querySelector("th")?.textContent.trim();

              if (label != null) {
                  nutritionFacts.push(label);
              }
            });

            if (Object.keys(nutritionFacts).length === 0) {
              NutritionInfoChannel.postMessage(JSON.stringify({error: "No nutrition info found."}));
            } else {
              NutritionInfoChannel.postMessage(JSON.stringify(nutritionFacts));
            }
          } else {
            NutritionInfoChannel.postMessage(JSON.stringify({error: "Nutrition info not found."}));
          }
        }, 1000);
      } else {
        NutritionInfoChannel.postMessage(JSON.stringify({error: "Menu item not found."}));
      }
    ''');
    } catch (e) {
      print("JavaScript execution error: $e");
    }
  }
}

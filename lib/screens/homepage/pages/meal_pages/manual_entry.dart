import 'dart:convert';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../../../models/food_entry.dart';
import '../../../../config/app_theme.dart';
import '../../../main_shell.dart';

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
  bool _isAnalyzing = false;
  bool _isSavingToFavorites = false;
  bool _isStarred = false;

  double multiplier = 1.0;

  // Initialize Gemini
  final apiKey = dotenv.env['GEMINI_API_KEY']!;
  late final model = GenerativeModel(
    model: 'gemini-1.5-flash',
    apiKey: apiKey,
  );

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

      // Save to Firestore favorites collection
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

  // Convert percentage to absolute value
  double _percentageToAbsolute(String nutrient, String percentageValue) {
    final percentage = double.tryParse(percentageValue) ?? 0;
    // Daily values based on FDA guidelines
    final dailyValues = {
      'iron': 18, // mg
      'calcium': 1300, // mg
      'vitaminD': 20, // mcg
      'potassium': 4700, // mg
    };
    return (percentage * dailyValues[nutrient]!) / 100;
  }

  // Show image source selection dialog
  Future<void> _showImageSourceDialog() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Select Image Source',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navyBlue,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildImageSourceOption(
                      icon: Icons.camera_alt,
                      label: 'Camera',
                      onTap: () {
                        Navigator.pop(context);
                        _analyzeNutritionLabel(ImageSource.camera);
                      },
                    ),
                    _buildImageSourceOption(
                      icon: Icons.photo_library,
                      label: 'Gallery',
                      onTap: () {
                        Navigator.pop(context);
                        _analyzeNutritionLabel(ImageSource.gallery);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  // Build image source option widget
  Widget _buildImageSourceOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.carolinaBlue.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: AppTheme.carolinaBlue,
              size: 32,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppTheme.navyBlue,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _analyzeNutritionLabel(ImageSource source) async {
    final ImagePicker picker = ImagePicker();

    try {
      final XFile? image = await picker.pickImage(source: source);
      if (image == null) {
        return;
      }

      setState(() => _isAnalyzing = true);

      // Prepare the image for Gemini
      final bytes = await image.readAsBytes();

      // Prompt for Gemini
      const prompt = '''
      Analyze this nutrition label image and extract the following values. Respond ONLY with the JSON object, no additional text or formatting:
      {
        "foodItem": "name of the food",
        "calories": numeric value,
        "protein": numeric value in grams,
        "carbs": numeric value in grams,
        "fat": numeric value in grams,
        "cholesterol": numeric value in mg,
        "fiber": numeric value in grams,
        "sugar": numeric value in grams,
        "calcium": numeric value in mg,
        "iron": numeric value in mg,
        "potassium": numeric value in mg,
        "vitaminD": numeric value in mcg,
        "sodium": numeric value in mg
      }
      Only include numeric values, no units. If a value is not found, use 0.
      ''';

      // Get response from Gemini
      final List<Part> parts = [
        DataPart('image/jpeg', bytes),
        TextPart(prompt)
      ];
      final content = [Content.multi(parts)];
      final response = await model.generateContent(content);

      // Clean and parse the JSON response
      String cleanJson = response.text ?? '';

      // Remove any markdown code block indicators
      cleanJson = cleanJson.replaceAll('```json', '').replaceAll('```', '');

      // Trim whitespace
      cleanJson = cleanJson.trim();

      // Handle empty response
      if (cleanJson.isEmpty) {
        throw Exception('Empty response from Gemini');
      }

      // Parse the JSON response
      final nutritionData = jsonDecode(cleanJson) as Map<String, dynamic>;

      // Update the form fields
      setState(() {
        _foodItemController.text = nutritionData['foodItem'] ?? '';

        for (var entry in _controllers.entries) {
          final value = nutritionData[entry.key];
          if (value != null) {
            entry.value.text = value.toString();
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      print('Error details: $e'); // More detailed error logging
      showErrorMessage(
          'Error analyzing nutrition label: ${e.toString()}', context);
    } finally {
      setState(() => _isAnalyzing = false);
    }
  }

  Widget _buildTextField(String label, TextEditingController controller,
      {bool required = true, String? suffix, IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        keyboardType: label == 'Food Item'
            ? TextInputType.text
            : const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: label == 'Food Item'
            ? null
            : [FilteringTextInputFormatter.allow(RegExp(r'^\d+(\.\d*)?'))],
        style: const TextStyle(fontSize: 16),
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          prefixIcon: icon != null
              ? Icon(icon, color: AppTheme.carolinaBlue.withOpacity(0.7))
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: AppTheme.carolinaBlue, width: 2),
          ),
          filled: true,
          fillColor: Colors.white,
          labelStyle: TextStyle(color: Colors.grey.shade600),
          floatingLabelStyle: const TextStyle(color: AppTheme.carolinaBlue),
        ),
        validator: (value) {
          if (required && (value == null || value.isEmpty)) {
            return '$label is required';
          }
          if (label != 'Food Item' && value != null && value.isNotEmpty) {
            if (double.tryParse(value) == null) {
              return 'Please enter a valid number';
            }
          }
          return null;
        },
      ),
    );
  }

  Widget _buildNutrientField(String label, String fieldName,
      {String? suffix, bool canBePercentage = false}) {
    if (!canBePercentage) {
      return _buildTextField(label, _controllers[fieldName]!,
          required: false, suffix: suffix);
    }

    return TextFormField(
      controller: _controllers[fieldName]!,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'^\d+(\.\d*)?')),
      ],
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.carolinaBlue, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        labelStyle: TextStyle(color: Colors.grey.shade600),
        floatingLabelStyle: const TextStyle(color: AppTheme.carolinaBlue),
        suffixIcon: Container(
          margin: const EdgeInsets.all(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isPercentageMode[fieldName]! ? '' : suffix ?? '',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () {
                  setState(() {
                    _isPercentageMode[fieldName] =
                        !_isPercentageMode[fieldName]!;
                    if (_controllers[fieldName]!.text.isNotEmpty) {
                      if (_isPercentageMode[fieldName]!) {
                        final dailyValues = {
                          'iron': 18,
                          'calcium': 1300,
                          'vitaminD': 20,
                          'potassium': 4700,
                        };
                        final absolute =
                            double.tryParse(_controllers[fieldName]!.text) ?? 0;
                        final percentage =
                            (absolute / dailyValues[fieldName]!) * 100;
                        _controllers[fieldName]!.text =
                            percentage.toStringAsFixed(1);
                      } else {
                        final absolute = _percentageToAbsolute(
                            fieldName, _controllers[fieldName]!.text);
                        _controllers[fieldName]!.text =
                            absolute.toStringAsFixed(1);
                      }
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.carolinaBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(
                    _isPercentageMode[fieldName]!
                        ? Icons.percent
                        : Icons.straighten,
                    color: AppTheme.carolinaBlue,
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
      validator: (value) {
        if (value != null && value.isNotEmpty) {
          if (double.tryParse(value) == null) {
            return 'Please enter a valid number';
          }
        }
        return null;
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.carolinaBlue,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDuplicateCounter() {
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
        Text(
          (multiplier % 1 == 0)
              ? multiplier.toInt().toString()
              : multiplier.toStringAsFixed(1),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.navyBlue,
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

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      final foodEntry = _createFoodEntry();
      final foodEntries = [foodEntry];
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainShell(
            navigationArgs: {
              'foodEntries': foodEntries,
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
            icon: const Icon(Icons.photo_camera, color: Colors.white),
            onPressed: _isAnalyzing ? null : _showImageSourceDialog,
            tooltip: 'Scan nutrition label',
          ),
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
                    AppTheme.carolinaBlue.withOpacity(0.8),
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
                          Card(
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
                                  _buildTextField(
                                    'Food Item',
                                    _foodItemController,
                                    icon: Icons.restaurant_menu,
                                  ),
                                  _buildTextField(
                                    'Calories',
                                    _controllers['calories']!,
                                    suffix: 'kcal',
                                    icon: Icons.local_fire_department,
                                  ),
                                  _buildSectionTitle('Macronutrients'),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildTextField(
                                          'Protein',
                                          _controllers['protein']!,
                                          suffix: 'g',
                                          icon: Icons.egg,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildTextField(
                                          'Carbs',
                                          _controllers['carbs']!,
                                          suffix: 'g',
                                          icon: Icons.breakfast_dining,
                                        ),
                                      ),
                                    ],
                                  ),
                                  _buildTextField(
                                    'Fat',
                                    _controllers['fat']!,
                                    suffix: 'g',
                                    icon: Icons.opacity,
                                  ),
                                  _buildSectionTitle('Additional Nutrients'),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildTextField(
                                          'Fiber',
                                          _controllers['fiber']!,
                                          required: false,
                                          suffix: 'g',
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildTextField(
                                          'Sugar',
                                          _controllers['sugar']!,
                                          required: false,
                                          suffix: 'g',
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildTextField(
                                          'Sodium',
                                          _controllers['sodium']!,
                                          required: false,
                                          suffix: 'mg',
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildTextField(
                                          'Cholesterol',
                                          _controllers['cholesterol']!,
                                          required: false,
                                          suffix: 'mg',
                                        ),
                                      ),
                                    ],
                                  ),
                                  _buildSectionTitle('Micronutrients'),
                                  _buildNutrientField(
                                    'Calcium',
                                    'calcium',
                                    suffix: 'mg',
                                    canBePercentage: true,
                                  ),
                                  const SizedBox(height: 16),
                                  _buildNutrientField(
                                    'Iron',
                                    'iron',
                                    suffix: 'mg',
                                    canBePercentage: true,
                                  ),
                                  const SizedBox(height: 16),
                                  _buildNutrientField(
                                    'Vitamin D',
                                    'vitaminD',
                                    suffix: 'mcg',
                                    canBePercentage: true,
                                  ),
                                  const SizedBox(height: 16),
                                  _buildNutrientField(
                                    'Potassium',
                                    'potassium',
                                    suffix: 'mg',
                                    canBePercentage: true,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _buildDuplicateCounter(),
                          const SizedBox(height: 24),
                          ElevatedButton(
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
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_isAnalyzing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Analyzing nutrition label...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_isSavingToFavorites)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Saving to favorites...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

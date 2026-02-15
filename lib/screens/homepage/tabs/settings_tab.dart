import 'package:carolina_calories/utils/void_methods/delete_user.dart';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:carolina_calories/utils/void_methods/logout_user.dart';
import 'package:carolina_calories/utils/void_methods/success_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../config/app_theme.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final List<String> _activityLevels = [
    'Sedentary',
    'Lightly Active',
    'Moderately Active',
    'Very Active',
    'Extremely Active'
  ];

  final List<String> _goals = [
    'Lose Weight',
    'Maintain Weight',
    'Gain Weight',
  ];

  // Form controllers
  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _weightController;
  late TextEditingController _heightController;
  late TextEditingController _caloriesController;
  late TextEditingController _proteinController;
  late TextEditingController _carbsController;
  late TextEditingController _fatController;
  late TextEditingController _saturatedFatController;
  late TextEditingController _transFatController;
  late TextEditingController _fiberController;
  late TextEditingController _calciumController;
  late TextEditingController _ironController;
  late TextEditingController _potassiumController;
  late TextEditingController _vitaminDController;
  late TextEditingController _sodiumController;

  late TextEditingController _targetWeightController;
  late TextEditingController _targetWeeksController;
  bool _showWeightTargetFields = false;

  String _gender = 'Male';
  String _activityLevel = 'Sedentary';
  String _goal = 'Maintain Weight';
  bool _manualGoals = false;

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _ageController = TextEditingController();
    _weightController = TextEditingController();
    _heightController = TextEditingController();
    _caloriesController = TextEditingController();
    _proteinController = TextEditingController();
    _carbsController = TextEditingController();
    _fatController = TextEditingController();
    _saturatedFatController = TextEditingController();
    _transFatController = TextEditingController();
    _fiberController = TextEditingController();
    _calciumController = TextEditingController();
    _ironController = TextEditingController();
    _potassiumController = TextEditingController();
    _vitaminDController = TextEditingController();
    _sodiumController = TextEditingController();
    _targetWeightController = TextEditingController();
    _targetWeeksController = TextEditingController();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _saturatedFatController.dispose();
    _transFatController.dispose();
    _fiberController.dispose();
    _calciumController.dispose();
    _ironController.dispose();
    _potassiumController.dispose();
    _vitaminDController.dispose();
    _sodiumController.dispose();
    _targetWeightController.dispose();
    _targetWeeksController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();

      final userData = userDoc.data();
      if (userData != null) {
        final nutritionTargets = userData['nutritionTargets'] ?? {};
        final weightGoal = userData['weightGoal'] ?? {};

        setState(() {
          _nameController.text = userData['name'] ?? '';
          _ageController.text = userData['age']?.toString() ?? '';
          _weightController.text = userData['weight']?.toString() ?? '';
          _heightController.text = userData['height']?.toString() ?? '';
          _gender = userData['gender'] ?? 'Male';
          _activityLevel = userData['activityLevel'] ?? 'Sedentary';
          _goal = userData['goal'] ?? 'Maintain Weight';

          // Load flattened nutrition targets
          _caloriesController.text =
              nutritionTargets['calories']?.toString() ?? '';
          _proteinController.text =
              nutritionTargets['protein']?.toString() ?? '';
          _carbsController.text = nutritionTargets['carbs']?.toString() ?? '';
          _fatController.text = nutritionTargets['fat']?.toString() ?? '';
          _saturatedFatController.text =
              nutritionTargets['saturatedFat']?.toString() ?? '';
          _transFatController.text =
              nutritionTargets['transFat']?.toString() ?? '';
          _fiberController.text = nutritionTargets['fiber']?.toString() ?? '';
          _calciumController.text =
              nutritionTargets['calcium']?.toString() ?? '';
          _ironController.text = nutritionTargets['iron']?.toString() ?? '';
          _potassiumController.text =
              nutritionTargets['potassium']?.toString() ?? '';
          _vitaminDController.text =
              nutritionTargets['vitaminD']?.toString() ?? '';
          _sodiumController.text = nutritionTargets['sodium']?.toString() ?? '';

          _showWeightTargetFields = _goal != 'Maintain Weight';
          _targetWeightController.text =
              weightGoal['targetWeight']?.toString() ?? '';
          _targetWeeksController.text =
              weightGoal['targetWeeks']?.toString() ?? '';

          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  Future<void> _saveUserData() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        Map<String, dynamic> nutritionTargets;
        double weight = double.parse(_weightController.text);
        double height = double.parse(_heightController.text);
        int age = int.parse(_ageController.text);

        if (_manualGoals) {
          // Use manually entered values in flattened structure
          nutritionTargets = {
            'calories': int.parse(_caloriesController.text),
            'protein': int.parse(_proteinController.text),
            'carbs': int.parse(_carbsController.text),
            'fat': int.parse(_fatController.text),
            'saturatedFat': int.parse(_saturatedFatController.text),
            'transFat': int.parse(_transFatController.text),
            'fiber': int.parse(_fiberController.text),
            'calcium': int.parse(_calciumController.text),
            'iron': int.parse(_ironController.text),
            'potassium': int.parse(_potassiumController.text),
            'vitaminD': int.parse(_vitaminDController.text),
            'sodium': int.parse(_sodiumController.text),
            'sugar': (int.parse(_carbsController.text) * 0.1).round(),
            'cholesterol': 300,
          };
        } else {
          // Calculate targets automatically
          double bmr;
          if (_gender == 'Male') {
            bmr = 66.47 + (6.24 * weight) + (12.7 * height) - (6.75 * age);
          } else {
            bmr = 655.1 + (4.35 * weight) + (4.7 * height) - (4.7 * age);
          }

          double activityMultiplier;
          switch (_activityLevel) {
            case 'Sedentary':
              activityMultiplier = 1.2;
              break;
            case 'Lightly Active':
              activityMultiplier = 1.375;
              break;
            case 'Moderately Active':
              activityMultiplier = 1.55;
              break;
            case 'Very Active':
              activityMultiplier = 1.725;
              break;
            case 'Extremely Active':
              activityMultiplier = 1.9;
              break;
            default:
              activityMultiplier = 1.2;
          }

          double maintenanceCalories = bmr * activityMultiplier;
          double targetCalories = maintenanceCalories;

          // Calculate target calories based on weight goals
          if (_showWeightTargetFields &&
              _targetWeightController.text.isNotEmpty &&
              _targetWeeksController.text.isNotEmpty) {
            double targetWeight = double.parse(_targetWeightController.text);
            int targetWeeks = int.parse(_targetWeeksController.text);

            // Calculate required weekly weight change
            double totalWeightChange = targetWeight - weight;
            double weeklyWeightChange = totalWeightChange / targetWeeks;

            // Each pound of weight change requires approximately 3500 calories
            double dailyCalorieAdjustment = (weeklyWeightChange * 3500) / 7;

            // Adjust target calories based on weight goal
            targetCalories = maintenanceCalories + dailyCalorieAdjustment;

            // Ensure minimum safe calories (1200 for women, 1500 for men)
            double minSafeCalories = _gender == 'Male' ? 1500 : 1200;
            targetCalories =
                targetCalories.clamp(minSafeCalories, double.infinity);
          } else {
            // Default adjustments if no specific target is set
            switch (_goal) {
              case 'Lose Weight':
                targetCalories = maintenanceCalories - 500;
                break;
              case 'Gain Weight':
                targetCalories = maintenanceCalories + 500;
                break;
              default:
                targetCalories = maintenanceCalories;
            }
          }

          // Calculate all targets in a flattened structure
          double proteinGoal = weight * 0.8;
          double fatGoal = (targetCalories * 0.25) / 9;
          double carbGoal =
              (targetCalories - (proteinGoal * 4) - (fatGoal * 9)) / 4;

          double fiberGoal = 25.0;
          if (_gender == 'Male' && age <= 50) {
            fiberGoal = 38.0;
          } else if (_gender == 'Male') {
            fiberGoal = 30.0;
          } else if (_gender == 'Female' && age <= 50) {
            fiberGoal = 25.0;
          } else {
            fiberGoal = 21.0;
          }

          double calciumGoal = age <= 50 ? 1000 : 1200;
          double ironGoal = (_gender == 'Female' && age <= 50) ? 18 : 8;
          double vitaminDGoal = age <= 70 ? 15 : 20;

          double saturatedFatGoal = (targetCalories * 0.08) / 9;
          double transFatGoal = (targetCalories * 0.01) / 9;

          nutritionTargets = {
            'calories': targetCalories.round(),
            'protein': proteinGoal.round(),
            'carbs': carbGoal.round(),
            'fat': fatGoal.round(),
            'saturatedFat': saturatedFatGoal.round(),
            'transFat': transFatGoal.round(),
            'fiber': fiberGoal.round(),
            'sugar': (carbGoal * 0.1).round(),
            'cholesterol': 300,
            'calcium': calciumGoal.round(),
            'iron': ironGoal.round(),
            'potassium': 3500,
            'vitaminD': vitaminDGoal.round(),
            'sodium': 2300,
          };
        }

        Map<String, dynamic> weightGoalData = {};
        if (_showWeightTargetFields &&
            _targetWeightController.text.isNotEmpty &&
            _targetWeeksController.text.isNotEmpty) {
          weightGoalData = {
            'startWeight': weight,
            'targetWeight': double.parse(_targetWeightController.text),
            'targetWeeks': int.parse(_targetWeeksController.text),
            'startDate': FieldValue.serverTimestamp(),
            'weeklyWeightLogs': [],
          };
        }

        // Save to Firestore
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .update({
          'name': _nameController.text,
          'age': int.parse(_ageController.text),
          'weight': double.parse(_weightController.text),
          'height': double.parse(_heightController.text),
          'gender': _gender,
          'activityLevel': _activityLevel,
          'goal': _goal,
          'nutritionTargets': nutritionTargets,
          'weightGoal': weightGoalData,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        showSuccessMessage('Profile updated successfully', context);
      } catch (e) {
        if (!mounted) return;
        showErrorMessage('Failed to update profile', context);
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  void _updateCalculatedGoals() {
    if (!_manualGoals &&
        _weightController.text.isNotEmpty &&
        _heightController.text.isNotEmpty &&
        _ageController.text.isNotEmpty) {
      double weight = double.parse(_weightController.text);
      double height = double.parse(_heightController.text);
      int age = int.parse(_ageController.text);

      // Calculate BMR
      double bmr;
      if (_gender == 'Male') {
        bmr = 66.47 + (6.24 * weight) + (12.7 * height) - (6.75 * age);
      } else {
        bmr = 655.1 + (4.35 * weight) + (4.7 * height) - (4.7 * age);
      }

      // Calculate activity multiplier
      double activityMultiplier;
      switch (_activityLevel) {
        case 'Sedentary':
          activityMultiplier = 1.2;
          break;
        case 'Lightly Active':
          activityMultiplier = 1.375;
          break;
        case 'Moderately Active':
          activityMultiplier = 1.55;
          break;
        case 'Very Active':
          activityMultiplier = 1.725;
          break;
        case 'Extremely Active':
          activityMultiplier = 1.9;
          break;
        default:
          activityMultiplier = 1.2;
      }

      double maintenanceCalories = bmr * activityMultiplier;
      double targetCalories;

      switch (_goal) {
        case 'Lose Weight':
          targetCalories = maintenanceCalories - 500;
          break;
        case 'Gain Weight':
          targetCalories = maintenanceCalories + 500;
          break;
        default:
          targetCalories = maintenanceCalories;
      }

      // Calculate all nutrition targets
      double proteinGoal = weight * 0.8;
      double fatGoal = (targetCalories * 0.25) / 9;
      double carbGoal =
          (targetCalories - (proteinGoal * 4) - (fatGoal * 9)) / 4;

      double saturatedFatGoal = (targetCalories * 0.08) / 9;
      double transFatGoal = (targetCalories * 0.01) / 9;

      double fiberGoal = 25.0;
      if (_gender == 'Male' && age <= 50) {
        fiberGoal = 38.0;
      } else if (_gender == 'Male') {
        fiberGoal = 30.0;
      } else if (_gender == 'Female' && age <= 50) {
        fiberGoal = 25.0;
      } else {
        fiberGoal = 21.0;
      }

      double calciumGoal = age <= 50 ? 1000 : 1200;
      double ironGoal = (_gender == 'Female' && age <= 50) ? 18 : 8;
      double vitaminDGoal = age <= 70 ? 15 : 20;

      setState(() {
        _caloriesController.text = targetCalories.round().toString();
        _proteinController.text = proteinGoal.round().toString();
        _carbsController.text = carbGoal.round().toString();
        _fatController.text = fatGoal.round().toString();
        _saturatedFatController.text = saturatedFatGoal.round().toString();
        _transFatController.text = transFatGoal.round().toString();
        _fiberController.text = fiberGoal.round().toString();
        _calciumController.text = calciumGoal.round().toString();
        _ironController.text = ironGoal.round().toString();
        _potassiumController.text = '3500';
        _vitaminDController.text = vitaminDGoal.round().toString();
        _sodiumController.text = '2300';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.carolinaBlue, AppTheme.mediumGray],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 125,
              floating: false,
              pinned: true,
              automaticallyImplyLeading: false,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  color: AppTheme.carolinaBlue,
                ),
                title: const Text(
                  'Profile Settings',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Form(
                key: _formKey,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      _buildProfileHeader(),
                      const SizedBox(height: 24),
                      _buildPersonalInfoSection(),
                      const SizedBox(height: 24),
                      _buildGoalsSection(),
                      const SizedBox(height: 24),
                      _buildNutritionTargetsSection(),
                      const SizedBox(height: 32),
                      _buildSaveButton(),
                      const SizedBox(height: 32),
                      _buildAccountActions(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Column(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: const Color(0xFF4B9CD3), width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Center(
            child: Text(
              _nameController.text.isNotEmpty
                  ? _nameController.text[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: Color(0xFF13294B),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          _nameController.text,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF13294B),
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalInfoSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.person_outline, color: Color(0xFF4B9CD3)),
              SizedBox(width: 12),
              Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildTextField(
            controller: _nameController,
            label: 'Full Name',
            icon: Icons.badge_outlined,
            validator: (value) =>
                value?.isEmpty ?? true ? 'Please enter your name' : null,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _ageController,
                  label: 'Age',
                  icon: Icons.cake_outlined,
                  keyboardType: TextInputType.number,
                  suffix: 'years',
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Required';
                    final age = int.tryParse(value!);
                    if (age == null || age < 13 || age > 120) {
                      return 'Invalid age';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDropdown(
                  value: _gender,
                  label: 'Gender',
                  icon: Icons.people_outline,
                  items: ['Male', 'Female', 'Other'],
                  onChanged: (value) => setState(() => _gender = value!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _weightController,
                  label: 'Weight',
                  icon: Icons.monitor_weight_outlined,
                  suffix: 'lbs',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Required';
                    final weight = double.tryParse(value!);
                    if (weight == null || weight < 50 || weight > 500) {
                      return 'Invalid weight';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildTextField(
                  controller: _heightController,
                  label: 'Height',
                  icon: Icons.height_outlined,
                  suffix: 'inches',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Required';
                    final height = double.tryParse(value!);
                    if (height == null || height < 36 || height > 96) {
                      return 'Invalid height';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionTargetsSection() {
    if (!_manualGoals) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.restaurant_menu_outlined, color: Color(0xFF4B9CD3)),
              SizedBox(width: 12),
              Text(
                'Nutrition Targets',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildNutritionTextField(
            controller: _caloriesController,
            label: 'Daily Calories',
            suffix: 'kcal',
          ),
          const SizedBox(height: 16),
          const Text(
            'Macronutrients',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF13294B),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildNutritionTextField(
                  controller: _proteinController,
                  label: 'Protein',
                  suffix: 'g',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildNutritionTextField(
                  controller: _carbsController,
                  label: 'Carbs',
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildNutritionTextField(
                  controller: _fatController,
                  label: 'Fat',
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildNutritionTextField(
                  controller: _saturatedFatController,
                  label: 'Saturated Fat',
                  suffix: 'g',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildNutritionTextField(
                  controller: _transFatController,
                  label: 'Trans Fat',
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Micronutrients',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF13294B),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildNutritionTextField(
                  controller: _calciumController,
                  label: 'Calcium',
                  suffix: 'mg',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildNutritionTextField(
                  controller: _ironController,
                  label: 'Iron',
                  suffix: 'mg',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildNutritionTextField(
                  controller: _potassiumController,
                  label: 'Potassium',
                  suffix: 'mg',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildNutritionTextField(
                  controller: _vitaminDController,
                  label: 'Vitamin D',
                  suffix: 'mcg',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildNutritionTextField(
                  controller: _sodiumController,
                  label: 'Sodium',
                  suffix: 'mg',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildNutritionTextField(
                  controller: _fiberController,
                  label: 'Fiber',
                  suffix: 'g',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionTextField({
    required TextEditingController controller,
    required String label,
    required String suffix,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (value) {
        if (value?.isEmpty ?? true) return 'Required';
        final number = int.tryParse(value!);
        if (number == null || number < 0) return 'Invalid value';
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4B9CD3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4B9CD3), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }

  // Modify the _buildGoalsSection to include the manual goals toggle:
  Widget _buildGoalsSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.flag_outlined, color: Color(0xFF4B9CD3)),
              SizedBox(width: 12),
              Text(
                'Goals & Activity',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildDropdown(
            value: _activityLevel,
            label: 'Activity Level',
            icon: Icons.directions_run_outlined,
            items: _activityLevels,
            onChanged: (value) {
              setState(() {
                _activityLevel = value!;
                _updateCalculatedGoals();
              });
            },
          ),
          const SizedBox(height: 16),
          _buildDropdown(
            value: _goal,
            label: 'Goal',
            icon: Icons.track_changes_outlined,
            items: _goals,
            onChanged: (value) {
              setState(() {
                _goal = value!;
                _showWeightTargetFields = value != 'Maintain Weight';
                if (!_showWeightTargetFields) {
                  _targetWeightController.clear();
                  _targetWeeksController.clear();
                }
                _updateCalculatedGoals();
              });
            },
          ),
          if (_showWeightTargetFields) ...[
            const SizedBox(height: 16),
            _buildTextField(
              controller: _targetWeightController,
              label: 'Target Weight (Optional)',
              icon: Icons.monitor_weight_outlined,
              suffix: 'lbs',
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value?.isEmpty ?? true) return null; // Optional field
                final targetWeight = double.tryParse(value!);
                final currentWeight = double.tryParse(_weightController.text);
                if (targetWeight == null ||
                    targetWeight < 50 ||
                    targetWeight > 500) {
                  return 'Invalid weight';
                }
                if (_goal == 'Lose Weight' && targetWeight >= currentWeight!) {
                  return 'Target weight must be less than current weight';
                }
                if (_goal == 'Gain Weight' && targetWeight <= currentWeight!) {
                  return 'Target weight must be greater than current weight';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _targetWeeksController,
              label: 'Target Timeframe (Optional)',
              icon: Icons.calendar_today_outlined,
              suffix: 'weeks',
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value?.isEmpty ?? true) return null; // Optional field
                final weeks = int.tryParse(value!);
                if (weeks == null || weeks < 1 || weeks > 52) {
                  return 'Please enter 1-52 weeks';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text(
              'Set Custom Nutrition Targets',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF13294B),
              ),
            ),
            subtitle: const Text(
              'Manually manage your daily nutrition goals',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
            value: _manualGoals,
            onChanged: (bool value) {
              setState(() {
                _manualGoals = value;
                if (!value) {
                  _updateCalculatedGoals();
                }
              });
            },
            activeColor: AppTheme.carolinaBlue,
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? suffix,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF4B9CD3)),
        suffixText: suffix,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4B9CD3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4B9CD3), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required String label,
    required IconData icon,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF4B9CD3)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4B9CD3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4B9CD3), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
      items: items
          .map((item) => DropdownMenuItem(
                value: item,
                child: Text(item),
              ))
          .toList(),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: AppTheme.carolinaBlue,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4B9CD3).withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _saveUserData,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                'Save Changes',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildAccountActions() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.settings_outlined,
                color: AppTheme.carolinaBlue,
              ),
              SizedBox(width: 12),
              Text(
                'Account Actions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.carolinaBlue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextButton.icon(
              onPressed: () => logoutUser(context),
              icon: const Icon(
                Icons.logout,
                color: Colors.white,
              ),
              label: const Text(
                'Logout',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              style: TextButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.red.shade500,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextButton.icon(
              onPressed: () => deleteUser(context),
              icon: const Icon(
                Icons.delete_forever,
                color: Colors.white,
              ),
              label: const Text(
                'Delete Account',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              style: TextButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

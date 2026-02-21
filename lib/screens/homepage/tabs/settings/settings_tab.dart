import 'package:carolina_calories/utils/void_methods/delete_user.dart';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:carolina_calories/utils/void_methods/logout_user.dart';
import 'package:carolina_calories/utils/void_methods/success_message.dart';
import 'package:carolina_calories/utils/functions/height_utils.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../config/app_theme.dart';
import 'widgets/profile_header.dart';
import 'widgets/personal_info_section.dart';
import 'widgets/goals_section.dart';
import 'widgets/nutrition_targets_section.dart';
import 'widgets/account_actions.dart';
import 'widgets/save_button.dart';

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
          _heightController.text = userData['height'] != null
              ? formatHeightForDisplay(userData['height'] as double)
              : '';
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
        double height = parseHeightString(_heightController.text)!;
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
          nutritionTargets = _calculateNutritionTargets(weight, height, age);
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
          'height': parseHeightString(_heightController.text)!,
          'gender': _gender,
          'activityLevel': _activityLevel,
          'goal': _goal,
          'nutritionTargets': nutritionTargets,
          'weightGoal': weightGoalData,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        showSuccessMessage('profile-saved', context);
      } catch (e) {
        if (!mounted) return;
        showErrorMessage('profile-update-failed', context);
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Map<String, dynamic> _calculateNutritionTargets(
      double weight, double height, int age) {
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
    double targetCalories = maintenanceCalories;

    // Calculate target calories based on weight goals
    if (_showWeightTargetFields &&
        _targetWeightController.text.isNotEmpty &&
        _targetWeeksController.text.isNotEmpty) {
      double targetWeight = double.parse(_targetWeightController.text);
      int targetWeeks = int.parse(_targetWeeksController.text);

      double totalWeightChange = targetWeight - weight;
      double weeklyWeightChange = totalWeightChange / targetWeeks;
      double dailyCalorieAdjustment = (weeklyWeightChange * 3500) / 7;

      targetCalories = maintenanceCalories + dailyCalorieAdjustment;

      double minSafeCalories = _gender == 'Male' ? 1500 : 1200;
      targetCalories = targetCalories.clamp(minSafeCalories, double.infinity);
    } else {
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

    // Calculate all nutrition targets
    double proteinGoal = weight * 0.8;
    double fatGoal = (targetCalories * 0.25) / 9;
    double carbGoal = (targetCalories - (proteinGoal * 4) - (fatGoal * 9)) / 4;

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

    return {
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

  void _updateCalculatedGoals() {
    if (!_manualGoals &&
        _weightController.text.isNotEmpty &&
        _heightController.text.isNotEmpty &&
        _ageController.text.isNotEmpty) {
      double weight = double.parse(_weightController.text);
      double? height = parseHeightString(_heightController.text);
      if (height == null) return;
      int age = int.parse(_ageController.text);

      final targets = _calculateNutritionTargets(weight, height, age);

      setState(() {
        _caloriesController.text = targets['calories'].toString();
        _proteinController.text = targets['protein'].toString();
        _carbsController.text = targets['carbs'].toString();
        _fatController.text = targets['fat'].toString();
        _saturatedFatController.text = targets['saturatedFat'].toString();
        _transFatController.text = targets['transFat'].toString();
        _fiberController.text = targets['fiber'].toString();
        _calciumController.text = targets['calcium'].toString();
        _ironController.text = targets['iron'].toString();
        _potassiumController.text = targets['potassium'].toString();
        _vitaminDController.text = targets['vitaminD'].toString();
        _sodiumController.text = targets['sodium'].toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SafeArea(
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Form(
            key: _formKey,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Text(
                    'Settings',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.navyBlue,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ProfileHeader(name: _nameController.text),
                  ),
                  const SizedBox(height: 24),
                  PersonalInfoSection(
                    nameController: _nameController,
                    ageController: _ageController,
                    weightController: _weightController,
                    heightController: _heightController,
                    gender: _gender,
                    onGenderChanged: (value) =>
                        setState(() => _gender = value!),
                  ),
                  const SizedBox(height: 24),
                  GoalsSection(
                    activityLevel: _activityLevel,
                    goal: _goal,
                    manualGoals: _manualGoals,
                    showWeightTargetFields: _showWeightTargetFields,
                    weightController: _weightController,
                    targetWeightController: _targetWeightController,
                    targetWeeksController: _targetWeeksController,
                    activityLevels: _activityLevels,
                    goals: _goals,
                    onActivityLevelChanged: (value) {
                      setState(() {
                        _activityLevel = value!;
                        _updateCalculatedGoals();
                      });
                    },
                    onGoalChanged: (value) {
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
                    onManualGoalsChanged: (value) {
                      setState(() {
                        _manualGoals = value;
                        if (!value) {
                          _updateCalculatedGoals();
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  NutritionTargetsSection(
                    manualGoals: _manualGoals,
                    caloriesController: _caloriesController,
                    proteinController: _proteinController,
                    carbsController: _carbsController,
                    fatController: _fatController,
                    saturatedFatController: _saturatedFatController,
                    transFatController: _transFatController,
                    fiberController: _fiberController,
                    calciumController: _calciumController,
                    ironController: _ironController,
                    potassiumController: _potassiumController,
                    vitaminDController: _vitaminDController,
                    sodiumController: _sodiumController,
                  ),
                  const SizedBox(height: 32),
                  SaveButton(
                    isLoading: _isLoading,
                    onPressed: _saveUserData,
                  ),
                  const SizedBox(height: 32),
                  AccountActions(
                    onLogout: () => logoutUser(context),
                    onDeleteAccount: () => deleteUser(context),
                    isGuest: _auth.currentUser?.isAnonymous ?? false,
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

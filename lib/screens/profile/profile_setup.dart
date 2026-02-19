import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';

import '../../config/app_theme.dart';
import '../main_shell.dart';

class ProfileSetup extends StatefulWidget {
  const ProfileSetup({super.key});

  @override
  State<ProfileSetup> createState() => _ProfileSetupState();
}

class _ProfileSetupState extends State<ProfileSetup> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _targetWeightController = TextEditingController();
  final TextEditingController _targetWeeksController = TextEditingController();

  String _gender = 'Male';
  String _activityLevel = 'Sedentary';
  String _goal = 'Maintain Weight';
  bool _showWeightTargetFields = false;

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

  bool _isLoading = false;
  int _currentStep = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _targetWeightController.dispose();
    _targetWeeksController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 200,
              floating: false,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.carolinaBlue,
                        AppTheme.carolinaBlue.withOpacity(0.8),
                      ],
                    ),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.fitness_center,
                          size: 60,
                          color: Colors.white,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Let\'s Get Started!',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                title: Text(
                  'Step ${_currentStep + 1} of 3',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildProgressIndicator(),
                      const SizedBox(height: 24),
                      _buildCurrentStep(),
                      const SizedBox(height: 32),
                      _buildNavigationButtons(),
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

  Widget _buildProgressIndicator() {
    return Row(
      children: List.generate(
        3,
        (index) => Expanded(
          child: Container(
            height: 4,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: index <= _currentStep
                  ? const Color(0xFF4B9CD3)
                  : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildBasicInfoStep();
      case 1:
        return _buildBodyMetricsStep();
      case 2:
        return _buildGoalsStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildBasicInfoStep() {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: _currentStep == 0 ? 1.0 : 0.0,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Basic Information',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                controller: _nameController,
                label: 'Full Name',
                icon: Icons.person_outline,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Please enter your name' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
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
              const SizedBox(height: 16),
              _buildDropdown(
                value: _gender,
                label: 'Gender',
                icon: Icons.people_outline,
                items: ['Male', 'Female', 'Other'],
                onChanged: (value) => setState(() => _gender = value!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBodyMetricsStep() {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: _currentStep == 1 ? 1.0 : 0.0,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Body Metrics',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
              const SizedBox(height: 24),
              _buildTextField(
                controller: _weightController,
                label: 'Current Weight',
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
              const SizedBox(height: 16),
              _buildTextField(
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoalsStep() {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: _currentStep == 2 ? 1.0 : 0.0,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Goals & Activity',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
              const SizedBox(height: 24),
              _buildDropdown(
                value: _activityLevel,
                label: 'Activity Level',
                icon: Icons.directions_run_outlined,
                items: _activityLevels,
                onChanged: (value) => setState(() => _activityLevel = value!),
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
                    if (value?.isEmpty ?? true) return 'Required';
                    final targetWeight = double.tryParse(value!);
                    final currentWeight =
                        double.tryParse(_weightController.text);
                    if (targetWeight == null ||
                        targetWeight < 50 ||
                        targetWeight > 500) {
                      return 'Invalid weight';
                    }
                    if (_goal == 'Lose Weight' &&
                        targetWeight >= currentWeight!) {
                      return 'Target weight must be less than current weight';
                    }
                    if (_goal == 'Gain Weight' &&
                        targetWeight <= currentWeight!) {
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
                    if (value?.isEmpty ?? true) return 'Required';
                    final weeks = int.tryParse(value!);
                    if (weeks == null || weeks < 1 || weeks > 52) {
                      return 'Please enter 1-52 weeks';
                    }
                    return null;
                  },
                ),
              ],
            ],
          ),
        ),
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

  Widget _buildNavigationButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (_currentStep > 0)
          TextButton(
            onPressed: () => setState(() => _currentStep--),
            child: const Row(
              children: [
                Icon(Icons.arrow_back),
                SizedBox(width: 8),
                Text('Back'),
              ],
            ),
          )
        else
          const SizedBox(width: 100),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleNextStep,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4B9CD3),
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _currentStep == 2 ? 'Complete Setup' : 'Next',
                      style: const TextStyle(fontSize: 16),
                    ),
                    if (_currentStep != 2) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  void _handleNextStep() {
    if (_currentStep < 2) {
      if (_formKey.currentState?.validate() ?? false) {
        setState(() => _currentStep++);
      }
    } else {
      _submitForm();
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState?.validate() ?? false) {
      _formKey.currentState?.save();

      setState(() => _isLoading = true);

      try {
        // Calculate BMR using Harris-Benedict equation
        double bmr;
        int age = int.parse(_ageController.text);
        double weight = double.parse(_weightController.text);
        double height = double.parse(_heightController.text);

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

        // Calculate target calories based on weight goals
        double targetCalories = maintenanceCalories;

        if (_showWeightTargetFields) {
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

        // Calculate nutrition targets
        Map<String, dynamic> nutritionTargets = _calculateNutritionTargets(
          targetCalories: targetCalories,
          weight: weight,
          age: age,
        );

        // Prepare weight goal data
        Map<String, dynamic> weightGoalData = {};
        if (_showWeightTargetFields) {
          weightGoalData = {
            'startWeight': weight,
            'targetWeight': double.parse(_targetWeightController.text),
            'targetWeeks': int.parse(_targetWeeksController.text),
            'startDate': FieldValue.serverTimestamp(),
            'weeklyWeightLogs': [],
          };
        }

        // Save to Firestore
        await _firestore.collection('users').doc(_auth.currentUser!.uid).set({
          'name': _nameController.text,
          'age': age,
          'weight': weight,
          'height': height,
          'gender': _gender,
          'activityLevel': _activityLevel,
          'goal': _goal,
          'nutritionTargets': nutritionTargets,
          'weightGoal': weightGoalData,
          'setupComplete': true,
          'createdAt': FieldValue.serverTimestamp(),
          'accountSetup': true,
        });

        // Navigate to home page
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainShell()),
          (route) => false,
        );
      } catch (e) {
        showErrorMessage(
            'Error setting up profile. Please try again.', context);
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Map<String, dynamic> _calculateNutritionTargets({
    required double targetCalories,
    required double weight,
    required int age,
  }) {
    // Calculate protein (0.8g per pound of body weight)
    double proteinGoal = weight * 0.8;

    // Calculate fat (25% of calories)
    double fatGoal = (targetCalories * 0.25) / 9;

    // Calculate carbs (remaining calories)
    double carbGoal = (targetCalories - (proteinGoal * 4) - (fatGoal * 9)) / 4;

    // Calculate fiber based on age and gender
    double fiberGoal;
    if (_gender == 'Male' && age <= 50) {
      fiberGoal = 38.0;
    } else if (_gender == 'Male') {
      fiberGoal = 30.0;
    } else if (_gender == 'Female' && age <= 50) {
      fiberGoal = 25.0;
    } else {
      fiberGoal = 21.0;
    }

    double saturatedFatGoal = (targetCalories * 0.08) / 9;
    double transFatGoal = (targetCalories * 0.01) / 9;

    // Return nutrition targets
    return {
      'calories': targetCalories.round(),
      'protein': proteinGoal.round(),
      'carbs': carbGoal.round(),
      'fat': fatGoal.round(),
      'saturatedFat': saturatedFatGoal.round(),
      'transFat': transFatGoal.round(),
      'cholesterol': 300,
      'fiber': fiberGoal.round(),
      'sugar': (carbGoal * 0.1).round(),
      'calcium': age <= 50 ? 1000 : 1200,
      'iron': (_gender == 'Female' && age <= 50) ? 18 : 8,
      'potassium': 3500,
      'vitaminD': age <= 70 ? 15 : 20,
      'sodium': 2300,
    };
  }
}

// lib/screens/account/account_page.dart
import 'package:carolina_calories/utils/void_methods/delete_user.dart';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:carolina_calories/utils/void_methods/logout_user.dart';
import 'package:carolina_calories/utils/void_methods/success_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../config/app_theme.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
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
  String _gender = 'Male';
  String _activityLevel = 'Sedentary';
  String _goal = 'Maintain Weight';

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _ageController = TextEditingController();
    _weightController = TextEditingController();
    _heightController = TextEditingController();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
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
        setState(() {
          _nameController.text = userData['name'] ?? '';
          _ageController.text = userData['age']?.toString() ?? '';
          _weightController.text = userData['weight']?.toString() ?? '';
          _heightController.text = userData['height']?.toString() ?? '';
          _gender = userData['gender'] ?? 'Male';
          _activityLevel = userData['activityLevel'] ?? 'Sedentary';
          _goal = userData['goal'] ?? 'Maintain Weight';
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
        // Calculate BMR using Harris-Benedict equation
        double bmr;
        double weight = double.parse(_weightController.text);
        double height = double.parse(_heightController.text);
        int age = int.parse(_ageController.text);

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

        // Adjust calories based on goal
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

        // Calculate macros and micros
        Map<String, dynamic> macros =
            _calculateMacroTargets(targetCalories, weight);
        Map<String, dynamic> micros = _calculateMicroTargets(age);

        // Prepare nutrition targets
        Map<String, dynamic> nutritionTargets = {
          'calories': targetCalories.round(),
          'macros': macros,
          'micros': micros,
        };

        // Save to Firestore
        await _firestore
            .collection('users')
            .doc(_auth.currentUser!.uid)
            .update({
          'name': _nameController.text,
          'age': age,
          'weight': weight,
          'height': height,
          'gender': _gender,
          'activityLevel': _activityLevel,
          'goal': _goal,
          'nutritionTargets': nutritionTargets,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        showSuccessMessage('', context);
      } catch (e) {
        if (!mounted) return;
        showErrorMessage('', context);
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Map<String, dynamic> _calculateMacroTargets(
      double targetCalories, double weight) {
    double proteinGoal = weight * 0.8;
    double fatGoal = (targetCalories * 0.25) / 9;
    double carbGoal = (targetCalories - (proteinGoal * 4) - (fatGoal * 9)) / 4;

    double fiberGoal = 25.0;
    if (_gender == 'Male' && int.parse(_ageController.text) <= 50) {
      fiberGoal = 38.0;
    } else if (_gender == 'Male') {
      fiberGoal = 30.0;
    } else if (_gender == 'Female' && int.parse(_ageController.text) <= 50) {
      fiberGoal = 25.0;
    } else {
      fiberGoal = 21.0;
    }

    return {
      'protein': proteinGoal.round(),
      'carbs': carbGoal.round(),
      'fat': fatGoal.round(),
      'cholesterol': 300,
      'fiber': fiberGoal.round(),
      'sugar': (carbGoal * 0.1).round(),
    };
  }

  Map<String, dynamic> _calculateMicroTargets(int age) {
    double calciumGoal = age <= 50 ? 1000 : 1200;
    double ironGoal = (_gender == 'Female' && age <= 50) ? 18 : 8;
    double vitaminDGoal = age <= 70 ? 600 : 800;

    return {
      'calcium': calciumGoal.round(),
      'iron': ironGoal.round(),
      'potassium': 3500,
      'vitaminD': vitaminDGoal.round(),
      'sodium': 2300,
    };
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
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppTheme.carolinaBlue, AppTheme.mediumGray],
                    ),
                  ),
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
            onChanged: (value) => setState(() => _activityLevel = value!),
          ),
          const SizedBox(height: 16),
          _buildDropdown(
            value: _goal,
            label: 'Goal',
            icon: Icons.track_changes_outlined,
            items: _goals,
            onChanged: (value) => setState(() => _goal = value!),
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

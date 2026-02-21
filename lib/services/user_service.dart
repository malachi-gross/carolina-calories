import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Service that manages user data with real-time updates.
/// Consolidates user data management from homepage.dart, menu_drawer.dart, and account_page.dart.
class UserService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  StreamSubscription<DocumentSnapshot>? _userSubscription;

  // User profile data
  String _userName = '';
  String _email = '';
  String _phoneNumber = '';
  String _goal = '';
  bool _isWeightGain = false;
  Map<String, dynamic>? _nutritionTargets;
  bool _isLoading = true;
  bool _isInitialized = false;

  // Getters
  String get userName => _userName;
  String get email => _email;
  String get phoneNumber => _phoneNumber;
  String get goal => _goal;
  bool get isWeightGain => _isWeightGain;
  Map<String, dynamic>? get nutritionTargets => _nutritionTargets;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;

  String? get currentUserId => _auth.currentUser?.uid;

  String get formattedPhoneNumber {
    if (_phoneNumber.isEmpty || _phoneNumber.length < 12) return '';
    return '+1 (${_phoneNumber.substring(2, 5)}) ${_phoneNumber.substring(5, 8)}-${_phoneNumber.substring(8)}';
  }

  bool get isEmailAccount => _auth.currentUser?.email != null;

  /// Initialize the service and start listening to user data
  void initialize() {
    if (_isInitialized) return;
    if (_auth.currentUser == null) return;

    _userSubscription = _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.data();
        _userName = data?['name'] ?? '';
        _email = _auth.currentUser?.email ?? '';
        _phoneNumber = _auth.currentUser?.phoneNumber ?? '';
        _goal = data?['goal'] ?? '';
        _isWeightGain = _goal == 'Gain Weight';
        _nutritionTargets = data?['nutritionTargets'];
        _isLoading = false;
        _isInitialized = true;
        notifyListeners();
      }
    }, onError: (e) {
      debugPrint('Error listening to user data: $e');
      _isLoading = false;
      notifyListeners();
    });
  }

  /// Update user name
  Future<void> updateUserName(String name) async {
    if (_auth.currentUser == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .update({'name': name});
      // Stream listener will update local state
    } catch (e) {
      debugPrint('Error updating user name: $e');
      rethrow;
    }
  }

  /// Update user goal
  Future<void> updateGoal(String goal) async {
    if (_auth.currentUser == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .update({'goal': goal});
    } catch (e) {
      debugPrint('Error updating goal: $e');
      rethrow;
    }
  }

  /// Update nutrition targets
  Future<void> updateNutritionTargets(Map<String, dynamic> targets) async {
    if (_auth.currentUser == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .update({'nutritionTargets': targets});
    } catch (e) {
      debugPrint('Error updating nutrition targets: $e');
      rethrow;
    }
  }

  /// Update any user field
  Future<void> updateUserField(String field, dynamic value) async {
    if (_auth.currentUser == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .update({field: value});
    } catch (e) {
      debugPrint('Error updating $field: $e');
      rethrow;
    }
  }

  /// Get user data once (for initial load or refresh)
  Future<Map<String, dynamic>?> getUserDataOnce() async {
    if (_auth.currentUser == null) return null;

    try {
      final doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();

      return doc.data();
    } catch (e) {
      debugPrint('Error getting user data: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }

  /// Clear all user data and cancel subscriptions
  void clear() {
    _userSubscription?.cancel();
    _userSubscription = null;
    _userName = '';
    _email = '';
    _phoneNumber = '';
    _goal = '';
    _isWeightGain = false;
    _nutritionTargets = null;
    _isLoading = false;
    _isInitialized = false;
    notifyListeners();
  }
}

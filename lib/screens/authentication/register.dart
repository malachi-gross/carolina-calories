import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:carolina_calories/services/auth_services.dart';
import 'package:flutter_multi_formatter/flutter_multi_formatter.dart';

import '../../config/app_theme.dart';
import '../../utils/mixins/resend_cooldown_mixin.dart';

class Register extends StatefulWidget {
  final Function()? onTap;
  const Register({super.key, required this.onTap});

  @override
  State<Register> createState() => _RegisterState();
}

class _RegisterState extends State<Register> with ResendCooldownMixin {
  bool isEmailAuth = true;
  bool isCodeSent = false;

  String verificationId = '';
  String verificationCode = '';
  int? _resendToken;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final phoneController = TextEditingController();
  final codeController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Password strength indicators
  bool _hasMinLength = false;
  bool _hasUppercase = false;

  void _checkPasswordStrength(String password) {
    setState(() {
      _hasMinLength = password.length >= 8;
      _hasUppercase = password.contains(RegExp(r'[A-Z]'));
    });
  }

  bool get _isPasswordStrong => _hasMinLength && _hasUppercase;

  Widget _buildStrengthIndicator(bool condition, String text) {
    return Row(
      children: [
        Icon(
          condition ? Icons.check_circle : Icons.cancel,
          color: condition ? Colors.green : Colors.grey,
          size: 16,
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            color: condition ? Colors.green : Colors.grey,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  void _toggleAuthMethod() {
    setState(() {
      isEmailAuth = !isEmailAuth;
    });
  }

  @override
  void dispose() {
    disposeCooldown();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    phoneController.dispose();
    codeController.dispose();
    super.dispose();
  }

  Future<void> _sendSmsCode({bool isResend = false}) async {
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: "+1${phoneController.text.trim()}",
      forceResendingToken: isResend ? _resendToken : null,
      verificationCompleted: (PhoneAuthCredential credential) async {
        try {
          await FirebaseAuth.instance.signInWithCredential(credential);
        } on FirebaseAuthException catch (e) {
          if (!mounted) return;
          showErrorMessage(e.code, context);
        }
        if (!mounted) return;
        AuthService().handleAuthenticationSuccess(context);
      },
      verificationFailed: (FirebaseAuthException e) {
        if (!context.mounted) return;
        showErrorMessage(e.code, context);
      },
      codeSent: (String verId, int? resendToken) {
        setState(() {
          isCodeSent = true;
          verificationId = verId;
          _resendToken = resendToken;
        });
        if (isResend) {
          initCooldown();
        }
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  Future<void> _resendSmsCode() async {
    if (isCooldownActive) return;
    await handleResend(() => _sendSmsCode(isResend: true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF4B9CD3)),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Join Carolina Calories',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4B9CD3),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Text(
                    'Make the most of your dining experience',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),

                  if (isEmailAuth) ...[
                    Column(
                      children: [
                        // Email Field
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            controller: emailController,
                            decoration: InputDecoration(
                              labelText: 'Email',
                              prefixIcon: const Icon(Icons.email_outlined,
                                  color: Color(0xFF4B9CD3)),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              floatingLabelStyle:
                                  const TextStyle(color: Color(0xFF4B9CD3)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Password Field with Strength Indicator
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            controller: passwordController,
                            obscureText: _obscurePassword,
                            onChanged: _checkPasswordStrength,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline,
                                  color: Color(0xFF4B9CD3)),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  color: Colors.grey,
                                ),
                                onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              floatingLabelStyle:
                                  const TextStyle(color: Color(0xFF4B9CD3)),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Confirm Password Field
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            controller: confirmPasswordController,
                            obscureText: _obscureConfirmPassword,
                            decoration: InputDecoration(
                              labelText: 'Confirm Password',
                              prefixIcon: const Icon(Icons.lock_outline,
                                  color: Color(0xFF4B9CD3)),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  color: Colors.grey,
                                ),
                                onPressed: () => setState(() =>
                                    _obscureConfirmPassword =
                                        !_obscureConfirmPassword),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              floatingLabelStyle:
                                  const TextStyle(color: Color(0xFF4B9CD3)),
                            ),
                          ),
                        ),

                        // Password Requirements
                        const SizedBox(height: 8),

                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildStrengthIndicator(
                                  _hasMinLength, 'At least 8 characters'),
                              _buildStrengthIndicator(
                                  _hasUppercase, 'Contains uppercase letter'),
                            ],
                          ),
                        ),
                      ],
                    )
                  ] else ...[
                    // Phone Number Field
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Phone Number',
                          prefixIcon:
                              const Icon(Icons.phone, color: Color(0xFF4B9CD3)),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          floatingLabelStyle:
                              const TextStyle(color: Color(0xFF4B9CD3)),
                        ),
                        inputFormatters: [
                          MaskedInputFormatter('(###) ###-####')
                        ],
                      ),
                    ),
                    if (isCodeSent) ...[
                      const SizedBox(height: 20),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextField(
                          controller: codeController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: 'SMS Code',
                            prefixIcon: const Icon(Icons.phone,
                                color: Color(0xFF4B9CD3)),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            floatingLabelStyle:
                                const TextStyle(color: Color(0xFF4B9CD3)),
                          ),
                        ),
                      ),
                      // Resend SMS Code Button
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: isCooldownActive ? null : _resendSmsCode,
                          child: Text(
                            formatCooldownText('Resend Code'),
                            style: TextStyle(
                              color: isCooldownActive
                                  ? Colors.grey
                                  : const Color(0xFF4B9CD3),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],

                  const SizedBox(height: 32),

                  // Sign Up Button with gradient
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.carolinaBlue,
                          AppTheme.carolinaBlue.withValues(alpha: 0.6),
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ElevatedButton(
                      onPressed: () async {
                        if (isEmailAuth) {
                          if (!_isPasswordStrong) {
                            showErrorMessage('weak-password', context);
                            return;
                          }

                          AuthService().emailAuthentication(
                            context,
                            emailController.text.trim(),
                            passwordController.text.trim(),
                            confirmPasswordController.text.trim(),
                            'register',
                          );
                        } else if (!isEmailAuth && !isCodeSent) {
                          await _sendSmsCode();
                        } else if (!isEmailAuth && isCodeSent) {
                          try {
                            PhoneAuthCredential credential =
                                PhoneAuthProvider.credential(
                              verificationId: verificationId,
                              smsCode: codeController.text.trim(),
                            );

                            await FirebaseAuth.instance
                                .signInWithCredential(credential);
                            if (!context.mounted) return;
                            AuthService().handleAuthenticationSuccess(context);
                          } on FirebaseAuthException catch (e) {
                            if (!context.mounted) return;
                            showErrorMessage(e.code, context);
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        isEmailAuth
                            ? 'Create Account'
                            : isCodeSent
                                ? 'Create Account'
                                : 'Send Code',
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          thickness: 0.5,
                          color: Colors.grey[700],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10.0),
                        child: Text(
                          'Or continue with',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          thickness: 0.5,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Google button
                      GestureDetector(
                        onTap: () {
                          AuthService().googleAuthentication(context);
                        },
                        child: Image.asset(
                          'assets/google.png',
                          width: 48,
                          height: 48,
                        ),
                      ),

                      const SizedBox(width: 32),

                      // Apple button
                      GestureDetector(
                        onTap: () {
                          AuthService().appleAuthentication(context);
                        },
                        child: Image.asset(
                          'assets/apple.png',
                          width: 48,
                          height: 48,
                        ),
                      ),

                      const SizedBox(width: 32),

                      GestureDetector(
                        onTap: _toggleAuthMethod,
                        child: Icon(
                          isEmailAuth ? Icons.phone : Icons.email,
                          color: const Color(0xFF4B9CD3),
                          size: 48,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Anonymous login / Continue as Guest
                  GestureDetector(
                    onTap: () {
                      AuthService().anonymousAuthentication(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFF4B9CD3)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_outline, color: Color(0xFF4B9CD3)),
                          SizedBox(width: 8),
                          Text(
                            'Continue as Guest',
                            style: TextStyle(
                              color: Color(0xFF4B9CD3),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          thickness: 0.5,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Already have an account?",
                        style: TextStyle(color: Colors.grey),
                      ),
                      TextButton(
                        onPressed: widget.onTap,
                        child: const Text(
                          'Log In',
                          style: TextStyle(
                            color: Color(0xFF4B9CD3),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 48),
                  const Column(
                    children: [
                      Text(
                        'Why Join Carolina Calories?',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.carolinaBlue,
                        ),
                      ),
                      SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _FeatureIcon(
                            icon: Icons.restaurant_menu,
                            label: 'Daily Menus',
                          ),
                          _FeatureIcon(
                            icon: Icons.track_changes,
                            label: 'Nutrition Tracker',
                          ),
                          _FeatureIcon(
                            icon: Icons.calendar_month,
                            label: 'Meal Planner',
                          ),
                        ],
                      ),
                      SizedBox(height: 24),
                      Text(
                        'All in one place!',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.carolinaBlue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureIcon extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureIcon({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0xFF4B9CD3), size: 28),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}

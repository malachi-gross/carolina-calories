import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/flutter_multi_formatter.dart';
import 'package:carolina_calories/services/auth_services.dart';

import '../../config/app_theme.dart';
import '../../utils/mixins/resend_cooldown_mixin.dart';
import '../../utils/void_methods/error_message.dart';
import 'forgot_password.dart';

class Login extends StatefulWidget {
  final Function()? onTap;
  const Login({super.key, required this.onTap});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> with ResendCooldownMixin {
  bool isEmailAuth = true;
  bool isCodeSent = false;

  String verificationId = '';
  String verificationCode = '';
  int? _resendToken;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final phoneController = TextEditingController();
  final codeController = TextEditingController();

  bool _obscureText = true;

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
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Carolina Calories',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4B9CD3), // Carolina Blue
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Text(
                    'Your Carolina dining companion',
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
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            autofillHints: const [AutofillHints.email],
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
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            autofillHints: const [AutofillHints.password],
                            controller: passwordController,
                            obscureText: _obscureText,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline,
                                  color: Color(0xFF4B9CD3)),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureText
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  color: Colors.grey,
                                ),
                                onPressed: () => setState(
                                    () => _obscureText = !_obscureText),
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
                      ],
                    ),
                    // Forgot Password
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ForgotPassword()),
                        ),
                        child: const Text(
                          'Forgot password?',
                          style: TextStyle(color: Color(0xFF4B9CD3)),
                        ),
                      ),
                    ),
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

                  const SizedBox(height: 24),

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
                          AuthService().emailAuthentication(
                            context,
                            emailController.text.trim(),
                            passwordController.text.trim(),
                            '',
                            'login',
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
                            ? 'Login'
                            : isCodeSent
                                ? 'Login'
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
                        onTap: () {
                          _toggleAuthMethod();
                        },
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

                  // Sign Up Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "New to Carolina Calories?",
                        style: TextStyle(color: Colors.grey),
                      ),
                      TextButton(
                        onPressed: widget.onTap,
                        child: const Text(
                          'Sign Up',
                          style: TextStyle(
                            color: Color(0xFF4B9CD3),
                            fontWeight: FontWeight.bold,
                          ),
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

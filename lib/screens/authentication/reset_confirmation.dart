import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../utils/void_methods/success_message.dart';
import '../../config/app_theme.dart';
import '../../utils/mixins/resend_cooldown_mixin.dart';
import '../../utils/void_methods/error_message.dart';
import '../../widgets/common/spam_folder_note.dart';
import 'login.dart';
import 'register.dart';

class ResetConfirmation extends StatefulWidget {
  final String email;

  const ResetConfirmation({super.key, required this.email});

  @override
  State<ResetConfirmation> createState() => _ResetConfirmationState();
}

class _ResetConfirmationState extends State<ResetConfirmation>
    with ResendCooldownMixin {
  String? email;
  bool isResending = false;

  @override
  void initState() {
    super.initState();
    email = widget.email;
  }

  @override
  void dispose() {
    disposeCooldown();
    super.dispose();
  }

  Future<void> resendResetLink() async {
    if (isCooldownActive) return;

    setState(() => isResending = true);
    await handleResend(() async {
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(
          email: widget.email.trim(),
        );
        if (!mounted) return;
        showSuccessMessage('link-sent', context);
      } on FirebaseAuthException catch (e) {
        if (!mounted) return;
        showErrorMessage(e.code, context);
      }
    });
    if (mounted) setState(() => isResending = false);
  }

  void _navigateToLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => Login(
          onTap: () => _navigateToRegister(),
        ),
      ),
      (route) => false,
    );
  }

  void _navigateToRegister() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => Register(
          onTap: () => _navigateToLogin(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = isCooldownActive || isResending;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.close, color: AppTheme.carolinaBlue),
              onPressed: _navigateToLogin,
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.carolinaBlue.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mail_outline,
                      size: 48,
                      color: AppTheme.carolinaBlue,
                    ),
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'Check Your Email',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.carolinaBlue,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'We\'ve sent a password reset link to:',
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.email,
                    style: TextStyle(
                      color: Colors.grey[900],
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Spam Folder Note
                  const SpamFolderNote(),

                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: isDisabled ? null : resendResetLink,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDisabled
                          ? Colors.grey
                          : AppTheme.carolinaBlue,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isResending
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            formatCooldownText('Resend Link'),
                            style: const TextStyle(
                                fontSize: 18, color: Colors.white),
                          ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _navigateToLogin,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: AppTheme.carolinaBlue),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Back to Login',
                      style: TextStyle(
                        fontSize: 18,
                        color: AppTheme.carolinaBlue,
                      ),
                    ),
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

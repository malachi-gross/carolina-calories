import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../utils/functions/is_account_setup.dart';
import '../../utils/mixins/resend_cooldown_mixin.dart';
import '../../utils/void_methods/delete_user.dart';
import '../../config/app_theme.dart';
import '../../widgets/common/spam_folder_note.dart';
import '../main_shell.dart';
import '../profile/profile_setup.dart';

class EmailVerification extends StatefulWidget {
  const EmailVerification({super.key});

  @override
  State<EmailVerification> createState() => _EmailVerificationState();
}

class _EmailVerificationState extends State<EmailVerification>
    with ResendCooldownMixin {
  late StreamSubscription<User?> _authStateSubscription;

  @override
  void initState() {
    super.initState();
    FirebaseAuth.instance.currentUser?.sendEmailVerification();
    initCooldown();

    _authStateSubscription =
        Stream.periodic(const Duration(seconds: 5)).asyncMap((_) async {
      await FirebaseAuth.instance.currentUser?.reload();
      return FirebaseAuth.instance.currentUser;
    }).listen((user) async {
      if (user != null) {
        await user.reload();
        if (user.emailVerified) {
          if (await isAccountSetup()) {
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const MainShell()),
              (route) => false,
            );
          } else {
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const ProfileSetup()),
              (route) => false,
            );
          }
          _authStateSubscription.cancel();
        }
      }
    });
  }

  @override
  void dispose() {
    _authStateSubscription.cancel();
    disposeCooldown();
    super.dispose();
  }

  Future<void> _resendVerificationEmail() async {
    await handleResend(() async {
      try {
        await FirebaseAuth.instance.currentUser?.sendEmailVerification();
      } catch (e) {
        debugPrint('$e');
      }
    });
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
                    'Verify Your Email',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4B9CD3),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Text(
                    'Complete Your Registration',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),

                  // Email Icon
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4B9CD3).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mark_email_unread,
                      size: 64,
                      color: Color(0xFF4B9CD3),
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Email Info Container
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.black87,
                              height: 1.5,
                            ),
                            children: [
                              const TextSpan(
                                text: 'We\'ve sent a verification email to\n',
                              ),
                              TextSpan(
                                text:
                                    FirebaseAuth.instance.currentUser?.email ??
                                        '',
                                style: const TextStyle(
                                  color: Color(0xFF4B9CD3),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Please check your inbox and click the verification link to continue.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Spam Folder Note
                  const SpamFolderNote(),

                  const SizedBox(height: 24),

                  // Resend Email Button with gradient
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isCooldownActive
                            ? [Colors.grey, Colors.grey.withValues(alpha: 0.6)]
                            : [
                                AppTheme.carolinaBlue,
                                AppTheme.carolinaBlue.withValues(alpha: 0.6),
                              ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ElevatedButton(
                      onPressed:
                          isCooldownActive ? null : _resendVerificationEmail,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        disabledBackgroundColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        formatCooldownText('Resend Verification Email'),
                        style: TextStyle(
                          fontSize: 18,
                          color: isCooldownActive
                              ? Colors.white70
                              : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Cancel Account Button
                  TextButton(
                    onPressed: () => deleteUser(context),
                    child: const Text(
                      'Cancel Account Creation',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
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

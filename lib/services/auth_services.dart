import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../screens/authentication/email_verification.dart';
import '../screens/main_shell.dart';
import '../screens/profile/profile_setup.dart';
import '../utils/functions/is_account_setup.dart';
import '../utils/functions/is_account_verified.dart';

class AuthService {
  void emailAuthentication(
    BuildContext context,
    String email,
    String password,
    String confirmPassword,
    String loginOrRegister,
  ) async {
    try {
      if (loginOrRegister == 'login') {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else if (loginOrRegister == 'register') {
        if (password != confirmPassword) {
          showErrorMessage('password-mismatch', context);
          return;
        }
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      }

      if (!context.mounted) return;
      handleAuthenticationSuccess(context);
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      showErrorMessage(e.code, context);
    }
  }

  void googleAuthentication(BuildContext context) async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

      if (googleUser == null) return;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);

      if (!context.mounted) return;
      handleAuthenticationSuccess(context);
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      showErrorMessage(e.code, context);
    }
  }

  void appleAuthentication(BuildContext context) async {
    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final oauthCredential = OAuthProvider("apple.com").credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      await FirebaseAuth.instance.signInWithCredential(oauthCredential);

      // Capture name from Apple credential (only available on first sign-in)
      String? fullName;
      if (appleCredential.givenName != null ||
          appleCredential.familyName != null) {
        fullName =
            '${appleCredential.givenName ?? ''} ${appleCredential.familyName ?? ''}'
                .trim();
      }

      if (!context.mounted) return;
      handleAuthenticationSuccess(context, initialName: fullName);
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      print('Apple Sign-In error: $e');
      showErrorMessage(e.code, context);
    } catch (e) {
      if (!context.mounted) return;
      print('Apple Sign-In error: $e');
      showErrorMessage('apple-sign-in-failed', context);
    }
  }

  void phoneAuthentication(
    BuildContext context,
    String phoneNumber,
  ) async {
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
          if (!context.mounted) return;
          handleAuthenticationSuccess(context);
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!context.mounted) return;
          showErrorMessage(e.code, context);
        },
        codeSent: (String verificationId, int? resendToken) {
          // Phone verification is handled inline in login/register screens
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          // Phone verification is handled inline in login/register screens
        },
      );
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      showErrorMessage(e.code, context);
    }
  }

  void anonymousAuthentication(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signInAnonymously();
      if (!context.mounted) return;
      handleAuthenticationSuccess(context);
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      showErrorMessage(e.code, context);
    }
  }

  void handleAuthenticationSuccess(BuildContext context,
      {String? initialName}) async {
    showDialog(
      context: context,
      builder: (context) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      },
    );

    User? user = FirebaseAuth.instance.currentUser;
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool('isLoggedIn', true);

    if (await isAccountSetup() && await isAccountVerified()) {
      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } else if (await isAccountVerified()) {
      await FirebaseFirestore.instance.collection('users').doc(user?.uid).set({
        'accountSetup': false,
      });

      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => ProfileSetup(initialName: initialName)),
        (route) => false,
      );
    } else if (await isAccountSetup()) {
      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const EmailVerification()),
        (route) => false,
      );
    } else {
      await FirebaseFirestore.instance.collection('users').doc(user?.uid).set({
        'accountSetup': false,
      });

      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const EmailVerification()),
        (route) => false,
      );
    }
  }
}

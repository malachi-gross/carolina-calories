import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/functions/is_account_setup.dart';
import '../utils/functions/is_account_verified.dart';

class AuthService {
  // TODO: Change the authentication method to use the new authentication flow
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

  void googleAuthentication(
    BuildContext context,
  ) async {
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
          if (!context.mounted) return;
          context.go('/phone-verification', extra: verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (!context.mounted) return;
          context.go('/phone-verification', extra: verificationId);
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

  void handleAuthenticationSuccess(BuildContext context) async {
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
      context.go('/homepage', extra: {'': ''});
    } else if (await isAccountVerified()) {
      await FirebaseFirestore.instance.collection('users').doc(user?.uid).set({
        'accountSetup': false,
      });

      if (!context.mounted) return;
      context.go('/profile');
    } else if (await isAccountSetup()) {
      if (!context.mounted) return;
      context.go('/email-verification');
    } else {
      await FirebaseFirestore.instance.collection('users').doc(user?.uid).set({
        'accountSetup': false,
      });

      if (!context.mounted) return;
      context.go('/email-verification');
    }
  }
}

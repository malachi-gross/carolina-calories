import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/functions/is_account_setup.dart';

class AuthService {
  // Email/password authentication
  void emailAuthentication(BuildContext context, String email, String password,
      String confirmPassword, String loginOrRegister) async {
    // AuthCredential credential = EmailAuthProvider.credential(
    //   email: email,
    //   password: password,
    // );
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
      if (loginOrRegister == 'login') {
        bool accountSetup = await isAccountSetup();

        if (!context.mounted) return;
        if (accountSetup) {
          context.go('/homepage');
        } else {
          context.go('/profileSetup');
        }
      } else if (loginOrRegister == 'register') {
        User? user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({'accountSetup': false});
        }
        if (!context.mounted) return;
        context.go('/profileSetup');
      }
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

    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool('isLoggedIn', true);
  }
}

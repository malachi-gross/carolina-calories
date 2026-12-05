import 'dart:io' show Platform;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

enum AuthMethod { apple, google, email }

/// The person backed out of the provider's sheet. Not an error to show.
class AuthCancelled implements Exception {
  const AuthCancelled();
}

/// The Apple ID, Google account or email already has a Carolina Calories
/// account, so the guest can't be linked to it. Switching signs in to that
/// account; the guest's data stays behind.
class AccountExists implements Exception {
  const AccountExists(this.method, this.credential, {this.email});
  final AuthMethod method;
  final AuthCredential? credential;
  final String? email;
}

/// A sign-in failure worth telling the person about, in plain words.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Guest-first auth. Everyone starts anonymous; "Save your data" links a
/// provider to the same uid, so nothing they logged moves or is lost.
class AuthService {
  AuthService(this._auth);
  final FirebaseAuth _auth;
  bool _googleReady = false;

  User? get user => _auth.currentUser;
  bool get isGuest => user?.isAnonymous ?? true;

  static bool get appleAvailable => Platform.isIOS || Platform.isMacOS;

  /// Links [method] to the guest (or, when [link] is false, signs in to an
  /// existing account instead).
  Future<void> continueWith(AuthMethod method, {bool link = true}) async {
    switch (method) {
      case AuthMethod.apple:
        await _apple(link: link);
      case AuthMethod.google:
        await _withCredential(
          await _googleCredential(),
          AuthMethod.google,
          link,
        );
      case AuthMethod.email:
        throw ArgumentError('Use createWithEmail or signInWithEmail');
    }
  }

  Future<void> _apple({required bool link}) async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    final u = user;
    try {
      if (link && u != null && u.isAnonymous) {
        await u.linkWithProvider(provider);
      } else {
        await _auth.signInWithProvider(provider);
      }
    } on FirebaseAuthException catch (e) {
      throw _translate(e, AuthMethod.apple);
    }
  }

  Future<AuthCredential> _googleCredential() async {
    final g = GoogleSignIn.instance;
    if (!_googleReady) {
      await g.initialize();
      _googleReady = true;
    }
    try {
      final account = await g.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        throw const AuthFailure('Google didn’t return a sign-in token.');
      }
      return GoogleAuthProvider.credential(idToken: token);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw const AuthCancelled();
      }
      throw AuthFailure('Google sign-in didn’t finish (${e.code.name}).');
    }
  }

  Future<void> _withCredential(
    AuthCredential cred,
    AuthMethod method,
    bool link,
  ) async {
    final u = user;
    try {
      if (link && u != null && u.isAnonymous) {
        await u.linkWithCredential(cred);
      } else {
        await _auth.signInWithCredential(cred);
      }
    } on FirebaseAuthException catch (e) {
      throw _translate(e, method, fallback: cred);
    }
  }

  /// Gives the guest an email and password. No verification wall: a
  /// verification email goes out in the background.
  Future<void> createWithEmail(String email, String password) async {
    final cred = EmailAuthProvider.credential(
      email: email.trim(),
      password: password,
    );
    final u = user;
    try {
      if (u != null && u.isAnonymous) {
        await u.linkWithCredential(cred);
      } else {
        await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      }
    } on FirebaseAuthException catch (e) {
      throw _translate(e, AuthMethod.email, fallback: cred, email: email);
    }
    // Best effort; never blocks the app.
    try {
      await user?.sendEmailVerification();
    } on Object catch (_) {}
  }

  Future<void> signInWithEmail(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _translate(e, AuthMethod.email);
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _translate(e, AuthMethod.email);
    }
  }

  /// Signs in to the account that already existed (see [AccountExists]).
  Future<void> switchTo(AccountExists existing) async {
    try {
      if (existing.credential != null) {
        await _auth.signInWithCredential(existing.credential!);
      } else if (existing.method == AuthMethod.apple) {
        await _apple(link: false);
      } else {
        throw const AuthFailure(
          'Sign in to that account from the welcome screen.',
        );
      }
    } on FirebaseAuthException catch (e) {
      throw _translate(e, existing.method);
    }
  }

  /// Signs out and starts a fresh guest session, which lands on Welcome.
  Future<void> signOut() async {
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } on Object catch (_) {}
    }
    await _auth.signOut();
    await _auth.signInAnonymously();
  }

  /// Which providers the current account has, for the Me screen.
  List<AuthMethod> get linked => [
    for (final p in user?.providerData ?? const <UserInfo>[])
      switch (p.providerId) {
        'apple.com' => AuthMethod.apple,
        'google.com' => AuthMethod.google,
        _ => AuthMethod.email,
      },
  ];

  static Exception _translate(
    FirebaseAuthException e,
    AuthMethod method, {
    AuthCredential? fallback,
    String? email,
  }) {
    final code = e.code;
    if (code.contains('cancel')) return const AuthCancelled();
    switch (code) {
      case 'credential-already-in-use':
      case 'email-already-in-use':
      case 'account-exists-with-different-credential':
        return AccountExists(
          method,
          e.credential ?? fallback,
          email: e.email ?? email,
        );
      case 'invalid-email':
        return const AuthFailure('That email doesn’t look right.');
      case 'weak-password':
        return const AuthFailure('Use at least 6 characters for the password.');
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
      case 'INVALID_LOGIN_CREDENTIALS':
        return const AuthFailure('Email or password is incorrect.');
      case 'too-many-requests':
        return const AuthFailure(
          'Too many tries. Wait a minute and try again.',
        );
      case 'network-request-failed':
        return const AuthFailure(
          'No connection. Try again when you’re online.',
        );
      case 'provider-already-linked':
        return const AuthFailure('This account already uses that sign-in.');
      default:
        return AuthFailure(e.message ?? 'Sign-in didn’t work ($code).');
    }
  }
}

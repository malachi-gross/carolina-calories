import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'firebase_options.dart';

/// Run against the local emulators with
/// `flutter run --dart-define=CC_EMULATOR=true`.
const useEmulator = bool.fromEnvironment('CC_EMULATOR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (useEmulator) {
    const host = 'localhost';
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);
  } else {
    // Callables enforce App Check. Debug builds print a debug token to the
    // console; register it in the Firebase console to call real functions.
    await FirebaseAppCheck.instance.activate(
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  }

  const reportCrashes = kReleaseMode && !useEmulator;
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
    reportCrashes,
  );
  if (reportCrashes) {
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  // Guest-first: everyone gets an anonymous account right away and can link
  // Apple, Google or email later without losing data.
  if (FirebaseAuth.instance.currentUser == null) {
    unawaited(
      FirebaseAuth.instance.signInAnonymously().then<void>(
        (_) {},
        onError: (Object e) => debugPrint('Anonymous sign-in failed: $e'),
      ),
    );
  }

  runApp(const ProviderScope(child: CarolinaCaloriesApp()));
}

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/time/day_key.dart';
import 'auth_service.dart';
import 'device_services.dart';
import 'models/user.dart';
import 'repositories/dining_repository.dart';
import 'repositories/user_repositories.dart';

// ---- Firebase instances (overridden in tests) -------------------------------
final firebaseAuthProvider = Provider<FirebaseAuth>(
  (_) => FirebaseAuth.instance,
);
final firestoreProvider = Provider<FirebaseFirestore>(
  (_) => FirebaseFirestore.instance,
);
final functionsProvider = Provider<FirebaseFunctions>(
  (_) => FirebaseFunctions.instance,
);

// ---- Auth --------------------------------------------------------------------
/// userChanges, not authStateChanges: linking a guest to Apple, Google or
/// email keeps the uid, so only userChanges reports it (and Me must stop
/// showing "You're a guest").
final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(firebaseAuthProvider).userChanges(),
);

final uidProvider = Provider<String?>(
  (ref) => ref.watch(authStateProvider).valueOrNull?.uid,
);

String _requireUid(Ref ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) throw StateError('No signed-in user');
  return uid;
}

// ---- Clock -------------------------------------------------------------------
/// The campus day, rolling over at midnight in Chapel Hill.
final todayProvider = StreamProvider<DayKey>((ref) {
  final controller = StreamController<DayKey>();
  Timer? timer;
  void schedule() {
    controller.add(DayKey.today());
    timer = Timer(
      DayKey.untilRollover() + const Duration(seconds: 1),
      schedule,
    );
  }

  schedule();
  ref.onDispose(() {
    timer?.cancel();
    controller.close();
  });
  return controller.stream;
});

/// Ticks every 30 s for countdowns ("closes in 28 min").
final nowProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now());
});

// ---- Repositories ----------------------------------------------------------
/// Dining data is readable only when signed in, and Firestore ends a
/// listener for good once the rules refuse it (as they do the moment someone
/// signs out). Following the uid gives each sign-in fresh listeners, and
/// opens none while signed out.
final diningRepositoryProvider = Provider(
  (ref) => DiningRepository(
    ref.watch(firestoreProvider),
    signedIn: ref.watch(uidProvider) != null,
  ),
);

final profileRepositoryProvider = Provider(
  (ref) => ProfileRepository(ref.watch(firestoreProvider), _requireUid(ref)),
);
final entriesRepositoryProvider = Provider(
  (ref) => EntriesRepository(ref.watch(firestoreProvider), _requireUid(ref)),
);
final daysRepositoryProvider = Provider(
  (ref) => DaysRepository(ref.watch(firestoreProvider), _requireUid(ref)),
);
final weightsRepositoryProvider = Provider(
  (ref) => WeightsRepository(ref.watch(firestoreProvider), _requireUid(ref)),
);
final favoritesRepositoryProvider = Provider(
  (ref) => FavoritesRepository(ref.watch(firestoreProvider), _requireUid(ref)),
);
final customFoodsRepositoryProvider = Provider(
  (ref) =>
      CustomFoodsRepository(ref.watch(firestoreProvider), _requireUid(ref)),
);
final scanRepositoryProvider = Provider(
  (ref) => ScanRepository(
    ref.watch(firestoreProvider),
    ref.watch(functionsProvider),
    _requireUid(ref),
  ),
);
final accountRepositoryProvider = Provider(
  (ref) => AccountRepository(ref.watch(functionsProvider)),
);

// ---- Common streams ----------------------------------------------------------
/// The signed-in user's profile; null until it exists.
final profileProvider = StreamProvider<UserProfile?>((ref) {
  if (ref.watch(uidProvider) == null) return Stream.value(null);
  return ref.watch(profileRepositoryProvider).watch();
});

final prefsProvider = Provider<Prefs>(
  (ref) => ref.watch(profileProvider).valueOrNull?.prefs ?? const Prefs(),
);

// ---- Services ----------------------------------------------------------------
final authServiceProvider = Provider(
  (ref) => AuthService(ref.watch(firebaseAuthProvider)),
);

final pushPlatformProvider = Provider<PushPlatform>(
  (_) => FcmPushPlatform(FirebaseMessaging.instance),
);

final notificationsServiceProvider = Provider<NotificationsService>((ref) {
  final registry = DeviceRegistry(
    ref.watch(firestoreProvider),
    ref.watch(pushPlatformProvider),
  );
  ref.onDispose(registry.dispose);
  return registry;
});

final locationServiceProvider = Provider<LocationService>(
  (_) => GeolocatorLocationService(),
);

// ---- The person's food ---------------------------------------------------------
/// Today's entries, eaten and planned.
final todayEntriesProvider = StreamProvider<List<Entry>>((ref) {
  if (ref.watch(uidProvider) == null) return Stream.value(const []);
  final day = ref.watch(todayProvider).valueOrNull ?? DayKey.today();
  return ref.watch(entriesRepositoryProvider).watchDay(day);
});

/// Recipe ids eaten in the last two days (today included), so picks rotate.
final recentRecipeIdsProvider = StreamProvider<Set<String>>((ref) {
  if (ref.watch(uidProvider) == null) return Stream.value(const {});
  final day = ref.watch(todayProvider).valueOrNull ?? DayKey.today();
  return ref
      .watch(entriesRepositoryProvider)
      .watchRange(day.addDays(-2), day)
      .map(
        (es) => {
          for (final e in es)
            if (!e.planned && e.recipeId != null) e.recipeId!,
        },
      );
});

final favoritesProvider = StreamProvider<List<Favorite>>((ref) {
  if (ref.watch(uidProvider) == null) return Stream.value(const []);
  return ref.watch(favoritesRepositoryProvider).watch();
});

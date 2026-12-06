import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import 'router.dart';

/// Opens a route, e.g. from a tapped alert. Overridden in tests.
final openRouteProvider = Provider<void Function(String)>(
  (ref) =>
      (route) => ref.read(routerProvider).go(route),
);

/// Who should get favorite alerts on this device: the signed-in uid while
/// alerts are on, otherwise null.
final _alertsUidProvider = Provider<String?>((ref) {
  final uid = ref.watch(uidProvider);
  final on = ref.watch(prefsProvider.select((p) => p.notifyFavorites));
  return on ? uid : null;
});

/// Whether the person is past onboarding, so a tapped alert can open.
final _onboardedProvider = Provider<bool>(
  (ref) => ref.watch(
    profileProvider.select((p) => p.valueOrNull?.onboarded == true),
  ),
);

/// Keeps favorite alerts wired up while the app runs: registers this device
/// for the signed-in account whenever alerts are on, and opens the screen a
/// tapped alert points to once the person is past onboarding.
///
/// Listener callbacks act only on the value they are handed and never
/// `ref.read` another provider: they can run while Riverpod is flushing that
/// provider's dependencies, and reading it then rebuilds it mid-walk
/// (ConcurrentModificationError on launch, when the uid arrives just after
/// the signed-out profile).
final pushWiringProvider = Provider<void>((ref) {
  final service = ref.watch(notificationsServiceProvider);

  void sync(String? uid) {
    if (uid != null) {
      unawaited(service.resume(uid));
    } else {
      service.pause();
    }
  }

  String? pending;
  var onboarded = false;
  void flush() {
    final route = pending;
    if (route == null || !onboarded) return;
    pending = null;
    // After the router's own redirect for this frame (splash → dining).
    Future<void>(() => ref.read(openRouteProvider)(route));
  }

  void open(String route) {
    pending = route;
    flush();
  }

  ref
    ..listen(_alertsUidProvider, (_, uid) => sync(uid), fireImmediately: true)
    ..listen(_onboardedProvider, (_, done) {
      onboarded = done;
      flush();
    }, fireImmediately: true);

  unawaited(
    service.initialRoute().then((r) {
      if (r != null) open(r);
    }),
  );
  final sub = service.openedRoutes.listen(open);
  ref.onDispose(sub.cancel);
});

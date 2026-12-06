import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import 'router.dart';

/// Opens a route, e.g. from a tapped alert. Overridden in tests.
final openRouteProvider = Provider<void Function(String)>(
  (ref) =>
      (route) => ref.read(routerProvider).go(route),
);

/// Keeps favorite alerts wired up while the app runs: registers this device
/// for the signed-in account whenever alerts are on, and opens the screen a
/// tapped alert points to once the person is past onboarding.
final pushWiringProvider = Provider<void>((ref) {
  final service = ref.watch(notificationsServiceProvider);

  void sync() {
    final uid = ref.read(uidProvider);
    final on = ref.read(prefsProvider).notifyFavorites;
    if (uid != null && on) {
      unawaited(service.resume(uid));
    } else {
      service.pause();
    }
  }

  String? pending;
  void flush() {
    final route = pending;
    if (route == null) return;
    if (ref.read(profileProvider).valueOrNull?.onboarded != true) return;
    pending = null;
    // After the router's own redirect for this frame (splash → dining).
    Future<void>(() => ref.read(openRouteProvider)(route));
  }

  void open(String route) {
    pending = route;
    flush();
  }

  ref
    ..listen(uidProvider, (_, _) => sync())
    ..listen(prefsProvider, (prev, next) {
      if (prev?.notifyFavorites != next.notifyFavorites) sync();
    })
    ..listen(profileProvider, (_, _) => flush());
  sync();

  unawaited(
    service.initialRoute().then((r) {
      if (r != null) open(r);
    }),
  );
  final sub = service.openedRoutes.listen(open);
  ref.onDispose(sub.cancel);
});

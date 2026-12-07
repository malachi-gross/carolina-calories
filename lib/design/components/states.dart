import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../device.dart';
import 'sections.dart';

/// True when [error] means "no connection" rather than a real failure.
bool isOfflineError(Object? error) =>
    error is FirebaseException &&
    (error.code == 'unavailable' || error.code == 'deadline-exceeded');

/// Something didn't load. Plain words, never the raw exception, and a way
/// to try again. Logging keeps working offline, so the copy says so.
class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.what, this.error, this.onRetry});

  /// "menus", "your log", "your progress".
  final String what;
  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = isOfflineError(error);
    return EmptyState(
      title: offline ? 'You’re offline' : 'Couldn’t load $what',
      body: offline
          ? 'This will fill in once you’re connected. Anything you log is '
                'saved on this ${deviceNoun(context)} and syncs later.'
          : 'Check your connection and try again. If it keeps happening, '
                'restart the app.',
      action: onRetry == null
          ? null
          : OutlinedButton(
              key: const Key('retry'),
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
    );
  }
}

/// "Couldn’t update targets. Try again in a moment.", or the offline
/// version, for a snackbar. [action] is a verb phrase: "update targets".
String failedText(String action, Object error) => isOfflineError(error)
    ? 'You’re offline, so this didn’t go through. Try again once you’re '
          'connected.'
    : 'Couldn’t $action. Try again in a moment.';

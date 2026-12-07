import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components/states.dart';
import '../log/log_actions.dart';

/// Writes here never wait for the server: Firestore applies them locally at
/// once (offline too). Only a rejection comes back, as a message.
void _report(
  ScaffoldMessengerState messenger,
  Future<void> write,
  String what,
) {
  unawaited(
    write.catchError((Object e) {
      messenger.showSnackBar(SnackBar(content: Text(failedText(what, e))));
    }),
  );
}

void markEaten(BuildContext context, WidgetRef ref, Entry e) {
  HapticFeedback.lightImpact();
  _report(
    ScaffoldMessenger.of(context),
    ref.read(entriesRepositoryProvider).markEaten(e.id),
    'mark that eaten',
  );
}

void saveEntry(BuildContext context, WidgetRef ref, Entry e) {
  _report(
    ScaffoldMessenger.of(context),
    ref.read(entriesRepositoryProvider).update(e),
    'save that change',
  );
}

/// Deletes [e] and offers Undo, which writes it back with the same id and
/// timestamp. [onUndo] lets a list un-hide the row it hid.
void deleteWithUndo(
  BuildContext context,
  WidgetRef ref,
  Entry e, {
  VoidCallback? onUndo,
}) {
  final repo = ref.read(entriesRepositoryProvider);
  final messenger = ScaffoldMessenger.of(context);
  HapticFeedback.mediumImpact();
  _report(messenger, repo.delete(e.id), 'delete that');
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('Deleted ${e.name}'),
        duration: undoWindow(context),
        persist: false,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            onUndo?.call();
            _report(messenger, repo.update(e), 'restore that');
          },
        ),
      ),
    );
}

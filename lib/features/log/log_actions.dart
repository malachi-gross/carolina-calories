import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/dining.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components/states.dart';
import '../../domain/food/meals.dart';
import '../../domain/time/day_key.dart';
import 'log_confirmation.dart';

/// Full recipe (all nutrients, ingredients) for a menu item, cached.
final recipeProvider = FutureProvider.family<Recipe?, String>(
  (ref, id) => ref.watch(diningRepositoryProvider).recipe(id),
);

/// Where food is being logged from.
class LogPlace {
  const LogPlace({
    required this.location,
    required this.locationName,
    this.source = 'menu',
  });

  final String location;
  final String locationName;

  /// `menu` (hall) or `static` (chain).
  final String source;
}

/// One food and how much of it.
typedef Portion = ({MenuItem item, double servings});

/// A per-serving entry snapshot. The full recipe's nutrients win when we
/// have them; otherwise the menu summary's macros. Missing nutrients stay
/// missing (unknown, not zero).
Entry entryFor(
  MenuItem item, {
  Recipe? recipe,
  required double servings,
  required MealSlot slot,
  required DayKey day,
  required bool planned,
  required LogPlace place,
}) {
  final nutrients = <String, double>{
    if (item.proteinG != null) 'protein_g': item.proteinG!,
    if (item.carbsG != null) 'carbs_g': item.carbsG!,
    if (item.fatG != null) 'fat_g': item.fatG!,
    ...?recipe?.nutrients,
  };
  final p = nutrients['protein_g'], c = nutrients['carbs_g'];
  final f = nutrients['fat_g'];
  final kcal =
      recipe?.calories ??
      item.calories ??
      (p != null && c != null && f != null ? p * 4 + c * 4 + f * 9 : 0);
  return Entry(
    date: day.id,
    meal: slot.label,
    name: item.name,
    servings: servings,
    calories: kcal.toDouble(),
    nutrients: nutrients,
    recipeId: item.id,
    location: place.location,
    servingSize: recipe?.servingSize ?? item.servingSize,
    planned: planned,
    source: place.source,
  );
}

class LogActions {
  LogActions(this._ref);
  final Ref _ref;

  /// Logs (or plans) [portions] for today. Returns the new entry ids as
  /// soon as the write is applied locally (see [EntriesRepository.addAll]).
  Future<({List<String> ids, Future<void> synced})> log(
    List<Portion> portions, {
    required MealSlot slot,
    required bool planned,
    required LogPlace place,
  }) async {
    final day = _ref.read(todayProvider).valueOrNull ?? DayKey.today();
    final recipes = await Future.wait([
      for (final p in portions) _recipe(p.item.id),
    ]);
    final entries = [
      for (var i = 0; i < portions.length; i++)
        entryFor(
          portions[i].item,
          recipe: recipes[i],
          servings: portions[i].servings,
          slot: slot,
          day: day,
          planned: planned,
          place: place,
        ),
    ];
    return _ref.read(entriesRepositoryProvider).addAll(entries);
  }

  Future<void> undo(List<String> ids) =>
      _ref.read(entriesRepositoryProvider).deleteAll(ids);

  /// The full recipe if it arrives quickly; a slow network never blocks a
  /// log (the summary macros are enough).
  Future<Recipe?> _recipe(String id) async {
    try {
      return await _ref
          .read(recipeProvider(id).future)
          .timeout(const Duration(seconds: 2));
    } on Object catch (_) {
      return null;
    }
  }
}

final logActionsProvider = Provider(LogActions.new);

/// How long an Undo bar stays: long enough to read and reach, longer
/// when large text makes the bar slower to read.
Duration undoWindow(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1.35
    ? const Duration(seconds: 10)
    : const Duration(seconds: 8);

/// Logs or plans, then confirms with a snackbar that offers Undo.
Future<bool> logWithUndo(
  BuildContext context,
  WidgetRef ref,
  List<Portion> portions, {
  required MealSlot slot,
  required bool planned,
  required LogPlace place,
}) async {
  if (portions.isEmpty) return false;
  final messenger = ScaffoldMessenger.of(context);
  final window = undoWindow(context);
  final actions = ref.read(logActionsProvider);
  unawaited(HapticFeedback.mediumImpact());
  final ({List<String> ids, Future<void> synced}) write;
  try {
    write = await actions.log(
      portions,
      slot: slot,
      planned: planned,
      place: place,
    );
  } on Object catch (e) {
    debugPrint('log failed: $e');
    messenger.showSnackBar(SnackBar(content: Text(failedText('save that', e))));
    return false;
  }
  final what = portions.length == 1
      ? portions.single.item.name
      : '${portions.length} items';
  // Offline the write waits in the local cache and syncs later; only a
  // server rejection is worth telling the person about.
  unawaited(
    write.synced.catchError((Object e) {
      debugPrint('log rejected: $e');
      messenger.showSnackBar(
        SnackBar(content: Text('Couldn’t save $what. Try again in a moment.')),
      );
    }),
  );
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: LogConfirmation(
          text: planned ? 'Planned for ${slot.label}: $what' : 'Logged $what',
          newIds: write.ids,
          planned: planned,
        ),
        duration: window,
        // An action makes a SnackBar stay until tapped; Undo should time out.
        persist: false,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => unawaited(actions.undo(write.ids)),
        ),
      ),
    );
  return true;
}

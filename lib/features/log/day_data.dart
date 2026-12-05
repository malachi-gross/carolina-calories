import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../domain/food/meals.dart';
import '../../domain/nutrition/totals.dart';
import '../../domain/time/day_key.dart';

/// One day's entries, eaten and planned, oldest first.
final entriesForDayProvider = StreamProvider.family<List<Entry>, DayKey>((
  ref,
  day,
) {
  if (ref.watch(uidProvider) == null) return Stream.value(const []);
  return ref.watch(entriesRepositoryProvider).watchDay(day);
});

/// The person's daily targets, or null with no goals set.
class Targets {
  const Targets({this.calories, this.proteinG, this.carbsG, this.fatG});
  final double? calories, proteinG, carbsG, fatG;

  static Targets? of(UserProfile? p) {
    final g = p?.goals;
    if (g == null || g.calories == null) return null;
    return Targets(
      calories: g.calories,
      proteinG: g.proteinG,
      carbsG: g.carbsG,
      fatG: g.fatG,
    );
  }
}

final targetsProvider = Provider<Targets?>(
  (ref) => Targets.of(ref.watch(profileProvider).valueOrNull),
);

/// Totals of what was eaten (planned entries don't count).
Totals eatenTotals(Iterable<Entry> entries) =>
    sumTotals(entries.where((e) => !e.planned));

/// Entries grouped by meal slot, in slot order; empty slots left out.
Map<MealSlot, List<Entry>> byMeal(Iterable<Entry> entries) {
  final out = <MealSlot, List<Entry>>{
    for (final s in MealSlot.values) s: <Entry>[],
  };
  for (final e in entries) {
    out[MealSlot.fromName(e.meal)]!.add(e);
  }
  out.removeWhere((_, v) => v.isEmpty);
  return out;
}

/// Food and weigh-ins over the last [historyDays], for Progress.
const historyDays = 90;

class History {
  const History({
    required this.end,
    required this.intakeByDay,
    required this.nutrientsByDay,
    required this.weighIns,
  });

  final DayKey end;

  /// Calories eaten per logged day (days with nothing eaten are absent).
  final Map<DayKey, double> intakeByDay;

  /// Totals per logged day.
  final Map<DayKey, Totals> nutrientsByDay;
  final Map<DayKey, double> weighIns;

  static History build({
    required DayKey end,
    required Iterable<Entry> entries,
    required Iterable<WeighIn> weights,
  }) {
    final byDay = <DayKey, List<Entry>>{};
    for (final e in entries) {
      if (e.planned) continue;
      (byDay[e.day] ??= []).add(e);
    }
    final totals = {for (final d in byDay.entries) d.key: sumTotals(d.value)};
    return History(
      end: end,
      intakeByDay: {for (final t in totals.entries) t.key: t.value.calories},
      nutrientsByDay: totals,
      weighIns: {for (final w in weights) w.day: w.kg},
    );
  }

  /// Most recent weigh-in on or before [end].
  ({DayKey day, double kg})? get latestWeight {
    if (weighIns.isEmpty) return null;
    final d = (weighIns.keys.toList()..sort()).last;
    return (day: d, kg: weighIns[d]!);
  }
}

/// Entries are read straight (not from `days/`) so a log shows up in Progress
/// at once, offline included; the server totals only mirror them.
final historyProvider = StreamProvider<History>((ref) {
  if (ref.watch(uidProvider) == null) {
    return Stream.value(
      History.build(end: DayKey.today(), entries: const [], weights: const []),
    );
  }
  final end = ref.watch(todayProvider).valueOrNull ?? DayKey.today();
  final from = end.addDays(-(historyDays - 1));
  final entries = ref.watch(entriesRepositoryProvider).watchRange(from, end);
  final weights = ref.watch(weightsRepositoryProvider).watchSince(from);
  return _combine(entries, weights, (es, ws) {
    return History.build(end: end, entries: es, weights: ws);
  });
});

Stream<R> _combine<A, B, R>(
  Stream<A> a,
  Stream<B> b,
  R Function(A, B) f,
) async* {
  A? lastA;
  B? lastB;
  var hasA = false, hasB = false;
  final merged = StreamGroupLite<Object?>([
    a.map((v) => (0, v)),
    b.map((v) => (1, v)),
  ]);
  await for (final ev in merged.stream) {
    final (i, v) = ev! as (int, Object?);
    if (i == 0) {
      lastA = v as A;
      hasA = true;
    } else {
      lastB = v as B;
      hasB = true;
    }
    if (hasA && hasB) yield f(lastA as A, lastB as B);
  }
}

/// Merges streams without pulling in package:async.
class StreamGroupLite<T> {
  StreamGroupLite(List<Stream<T>> streams) {
    var open = streams.length;
    for (final s in streams) {
      _subs.add(
        s.listen(
          _controller.add,
          onError: _controller.addError,
          onDone: () {
            if (--open == 0) _controller.close();
          },
        ),
      );
    }
    _controller.onCancel = () {
      for (final s in _subs) {
        s.cancel();
      }
    };
  }

  final _controller = StreamController<T>();
  final _subs = <StreamSubscription<T>>[];
  Stream<T> get stream => _controller.stream;
}

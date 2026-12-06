import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../domain/nutrition/energy.dart';
import '../domain/nutrition/goals.dart';
import '../domain/nutrition/units.dart';
import '../domain/time/day_key.dart';
import 'models/user.dart';

/// Carries a v3 user's profile and weigh-ins into v4, once, when they first
/// open the update.
///
/// v3 (the previous App Store app, same project) kept a profile on
/// `users/{uid}` in pounds and inches, and weigh-ins in
/// `users/{uid}/weight_logs/{yyyy-MM-dd}` as `{weight (lb), date}`. Its food
/// logs and meal plans are left where they are: v4 doesn't read them.
/// Nothing v3 wrote is changed or deleted, so v3 installs keep working.

/// True for a doc v3 set up and v4 hasn't touched yet.
bool isV3Profile(Map<String, dynamic> d) =>
    !d.containsKey('onboarded') &&
    (d['setupComplete'] == true || d['nutritionTargets'] is Map);

class V3Migration {
  const V3Migration({required this.profile, required this.weighIns});

  final UserProfile profile;

  /// kg by day, with when it was logged.
  final Map<DayKey, ({double kg, DateTime at})> weighIns;
}

double? _num(Object? v) => v is num && v.isFinite ? v.toDouble() : null;

DateTime? _time(Object? v) => v is Timestamp ? v.toDate() : null;

/// Maps v3's data onto v4. Targets are recomputed by v4's own rules (floors,
/// rate caps, maintenance for minors) from v3's body data, goal and pace,
/// rather than copied, so they behave like any v4 goal.
V3Migration migrateV3(
  Map<String, dynamic> d,
  Map<String, Map<String, dynamic>> weightLogs, {
  required DateTime now,
}) {
  final weighIns = <DayKey, ({double kg, DateTime at})>{};
  weightLogs.forEach((id, log) {
    final day = DayKey.tryParse(id);
    final lb = _num(log['weight']);
    if (day == null || lb == null || lb <= 0 || lb >= 1000) return;
    weighIns[day] = (kg: lbToKg(lb), at: _time(log['date']) ?? now);
  });

  // v3 kept the latest weight on the profile too. Keep it when there's no
  // log, dated when the profile was last saved.
  final profileLb = _num(d['weight']);
  if (weighIns.isEmpty &&
      profileLb != null &&
      profileLb > 0 &&
      profileLb < 1000) {
    final at = _time(d['updatedAt']) ?? _time(d['createdAt']);
    if (at != null) weighIns[DayKey.of(at)] = (kg: lbToKg(profileLb), at: at);
  }
  final latestDay = weighIns.keys.fold<DayKey?>(
    null,
    (a, b) => a == null || b.id.compareTo(a.id) > 0 ? b : a,
  );
  final weightKg = latestDay == null
      ? (profileLb != null && profileLb > 0 ? lbToKg(profileLb) : null)
      : weighIns[latestDay]!.kg;

  // v3 stored age when it was asked, at setup.
  final age = _num(d['age'])?.round();
  final askedYear = (_time(d['createdAt']) ?? now).year;
  final birthYear = age != null && age > 0 && age < 120
      ? askedYear - age
      : null;

  final inches = _num(d['height']);
  final heightCm = inches != null && inches > 0 && inches < 110
      ? inches * 2.54
      : null;

  final sex = switch (d['gender']) {
    'Male' => Sex.male,
    'Female' => Sex.female,
    _ => Sex.unspecified,
  };
  final activity = switch (d['activityLevel']) {
    'Lightly Active' => ActivityLevel.light,
    'Moderately Active' => ActivityLevel.moderate,
    'Very Active' => ActivityLevel.active,
    'Extremely Active' => ActivityLevel.veryActive,
    _ => ActivityLevel.sedentary,
  };
  final mode = switch (d['goal']) {
    'Lose Weight' => GoalMode.lose,
    'Gain Weight' => GoalMode.gain,
    _ => GoalMode.maintain,
  };

  // The pace v3 was asked for: start to target over the weeks given.
  final wg = d['weightGoal'];
  double? targetKg, rateKg;
  if (wg is Map) {
    final start = _num(wg['startWeight']), target = _num(wg['targetWeight']);
    final weeks = _num(wg['targetWeeks']);
    if (target != null && target > 0 && target < 1000) {
      targetKg = lbToKg(target);
    }
    if (start != null && target != null && weeks != null && weeks > 0) {
      rateKg = lbToKg((target - start).abs() / weeks);
    }
  }
  rateKg ??= mode == GoalMode.maintain ? 0 : lbToKg(1); // v4's default pace

  final name = d['name'];
  final displayName = name is String && name.trim().isNotEmpty
      ? (name.trim().length > 60 ? name.trim().substring(0, 60) : name.trim())
      : null;

  final canCompute = weightKg != null && heightCm != null && birthYear != null;
  final result = canCompute
      ? computeGoals(
          GoalInput(
            weightKg: weightKg,
            heightCm: heightCm,
            birthYear: birthYear,
            sex: sex,
            activity: activity,
            mode: mode,
            rateKgPerWeek: rateKg,
          ),
          currentYear: now.year,
        )
      : null;

  return V3Migration(
    weighIns: weighIns,
    profile: UserProfile(
      displayName: displayName,
      // v3 was a tracker: everyone there counted calories.
      intent:
          (result == null
                  ? Intent.track
                  : result.mode == GoalMode.maintain
                  ? Intent.track
                  : Intent.goal)
              .name,
      onboarded: true,
      birthYear: birthYear,
      heightCm: heightCm,
      sex: sex.name,
      activityLevel: activity.key,
      goals: result == null
          ? null
          : Goals(
              mode: result.mode.name,
              calories: result.calories.toDouble(),
              proteinG: result.proteinG.toDouble(),
              carbsG: result.carbsG.toDouble(),
              fatG: result.fatG.toDouble(),
              weightKg: result.mode == GoalMode.maintain ? null : targetKg,
              rateKgPerWeek: result.rateKgPerWeek,
            ),
      tdee: result == null
          ? null
          : Tdee(estimate: result.maintenance.clamp(800, 6000).toDouble()),
      prefs: const Prefs(units: 'imperial'),
    ),
  );
}

/// Reads what v3 left and writes the v4 version. Writes are never awaited
/// (offline, the profile stream picks them up locally at once); weigh-ins go
/// first so the profile marking the migration done lands last.
Future<void> runV3Migration(
  FirebaseFirestore db,
  String uid,
  Map<String, dynamic> profileDoc, {
  DateTime? now,
}) async {
  final user = db.collection('users').doc(uid);
  final logs = <String, Map<String, dynamic>>{};
  try {
    final q = await user
        .collection('weight_logs')
        .get()
        .timeout(const Duration(seconds: 10));
    for (final s in q.docs) {
      logs[s.id] = s.data();
    }
  } catch (e) {
    // Offline with nothing cached: keep the profile, skip the history.
    debugPrint('v3 weight_logs: $e');
  }

  final m = migrateV3(profileDoc, logs, now: now ?? DateTime.now());
  final weights = user.collection('weights');
  final entries = m.weighIns.entries.toList();
  for (var i = 0; i < entries.length; i += 400) {
    final batch = db.batch();
    for (final e in entries.skip(i).take(400)) {
      batch.set(weights.doc(e.key.id), {
        'kg': e.value.kg,
        'logged_at': Timestamp.fromDate(e.value.at),
      });
    }
    unawaited(
      batch.commit().catchError((Object e) => debugPrint('v3 weights: $e')),
    );
  }
  unawaited(
    user
        .set({
          ...m.profile.toJson(),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .catchError((Object e) => debugPrint('v3 profile: $e')),
  );
}

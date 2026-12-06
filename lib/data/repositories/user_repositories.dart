import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../domain/time/day_key.dart';
import '../firestore_x.dart';
import '../models/user.dart';
import '../v3_migration.dart';

/// `users/{uid}`
class ProfileRepository {
  ProfileRepository(this._db, this.uid);
  final FirebaseFirestore _db;
  final String uid;

  DocumentReference<Json> get _doc => _db.collection('users').doc(uid);

  /// A doc v3 left behind is migrated first (see v3_migration.dart): that
  /// snapshot is held back, so the app stays on its splash instead of
  /// flashing Welcome, and the next one carries the v4 profile. Tried once
  /// per stream, so a rejected write falls back to normal onboarding rather
  /// than looping.
  Stream<UserProfile?> watch() {
    var triedV3 = false;
    return _doc.snapshots().asyncExpand((s) async* {
      final data = s.data();
      if (data != null && !triedV3 && isV3Profile(data)) {
        triedV3 = true;
        await runV3Migration(_db, uid, data);
        return;
      }
      yield data == null ? null : UserProfile.fromJson(data);
    });
  }

  /// Writes the whole profile (merging, so server-only keys survive).
  Future<void> save(UserProfile p) => _doc.set({
    ...p.toJson(),
    'updated_at': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));

  /// Partial update with dotted paths, e.g. `{'prefs.hide_calories': true}`.
  Future<void> patch(Map<String, Object?> fields) => _doc.set(
    _expand({...fields, 'updated_at': FieldValue.serverTimestamp()}),
    SetOptions(merge: true),
  );

  static Map<String, Object?> _expand(Map<String, Object?> dotted) {
    final out = <String, Object?>{};
    dotted.forEach((k, v) {
      final parts = k.split('.');
      var m = out;
      for (final p in parts.take(parts.length - 1)) {
        m = (m[p] ??= <String, Object?>{}) as Map<String, Object?>;
      }
      m[parts.last] = v;
    });
    return out;
  }
}

/// `users/{uid}/entries`: logged and planned food.
class EntriesRepository {
  EntriesRepository(this._db, this.uid);
  final FirebaseFirestore _db;
  final String uid;

  CollectionReference<Json> get _col =>
      _db.collection('users').doc(uid).collection('entries');

  Stream<List<Entry>> watchDay(DayKey day) => _col
      .where('date', isEqualTo: day.id)
      .orderBy('logged_at')
      .snapshots()
      .map((q) => q.mapDocs(Entry.fromJson));

  Stream<List<Entry>> watchRange(DayKey from, DayKey to) => _col
      .where('date', isGreaterThanOrEqualTo: from.id)
      .where('date', isLessThanOrEqualTo: to.id)
      .snapshots()
      .map((q) => q.mapDocs(Entry.fromJson));

  Future<String> add(Entry e) async {
    final ref = await _col.add(_toDoc(e));
    return ref.id;
  }

  /// Writes [entries] in one batch. The ids (for Undo) come back at once:
  /// Firestore applies the write locally straight away, and [synced]
  /// completes only when the server confirms, which never happens offline.
  /// Callers must not wait on it to update the UI.
  ({List<String> ids, Future<void> synced}) addAll(Iterable<Entry> entries) {
    final batch = _db.batch();
    final ids = <String>[];
    for (final e in entries) {
      final ref = _col.doc();
      ids.add(ref.id);
      batch.set(ref, _toDoc(e));
    }
    return (ids: ids, synced: batch.commit());
  }

  Future<void> update(Entry e) => _col.doc(e.id).set(_toDoc(e));

  Future<void> delete(String id) => _col.doc(id).delete();

  Future<void> deleteAll(Iterable<String> ids) async {
    final batch = _db.batch();
    for (final id in ids) {
      batch.delete(_col.doc(id));
    }
    await batch.commit();
  }

  /// Turns a planned entry into an eaten one, timestamped now.
  Future<void> markEaten(String id) =>
      _col.doc(id).update({'planned': false, 'logged_at': Timestamp.now()});

  static Json _toDoc(Entry e) => {
    ...e.copyWith(loggedAt: e.loggedAt ?? DateTime.now()).toJson(),
  };
}

/// `users/{uid}/days`: totals written by the on_entry_written function.
class DaysRepository {
  DaysRepository(this._db, this.uid);
  final FirebaseFirestore _db;
  final String uid;

  Stream<List<DayTotals>> watchRange(DayKey from, DayKey to) => _db
      .collection('users')
      .doc(uid)
      .collection('days')
      .where(FieldPath.documentId, isGreaterThanOrEqualTo: from.id)
      .where(FieldPath.documentId, isLessThanOrEqualTo: to.id)
      .snapshots()
      .map((q) => q.mapDocs(DayTotals.fromJson));
}

/// `users/{uid}/weights/{date}`: one weigh-in per day.
class WeightsRepository {
  WeightsRepository(this._db, this.uid);
  final FirebaseFirestore _db;
  final String uid;

  CollectionReference<Json> get _col =>
      _db.collection('users').doc(uid).collection('weights');

  Stream<List<WeighIn>> watchSince(DayKey from) => _col
      .where(FieldPath.documentId, isGreaterThanOrEqualTo: from.id)
      .snapshots()
      .map(
        (q) =>
            q.mapDocs(WeighIn.fromJson)..sort((a, b) => a.id.compareTo(b.id)),
      );

  Future<void> put(DayKey day, double kg) =>
      _col.doc(day.id).set({'kg': kg, 'logged_at': Timestamp.now()});

  Future<void> delete(DayKey day) => _col.doc(day.id).delete();
}

/// `users/{uid}/favorites`
class FavoritesRepository {
  FavoritesRepository(this._db, this.uid);
  final FirebaseFirestore _db;
  final String uid;

  CollectionReference<Json> get _col =>
      _db.collection('users').doc(uid).collection('favorites');

  Stream<List<Favorite>> watch() =>
      _col.snapshots().map((q) => q.mapDocs(Favorite.fromJson));

  /// Keyed by recipe id when there is one, so favoriting twice is a no-op.
  Future<void> add(Favorite f) {
    final data = {...f.toJson(), 'added_at': Timestamp.now()};
    return f.recipeId != null
        ? _col.doc(f.recipeId).set(data)
        : _col.add(data).then((_) {});
  }

  Future<void> remove(String id) => _col.doc(id).delete();
}

/// `users/{uid}/custom_foods`
class CustomFoodsRepository {
  CustomFoodsRepository(this._db, this.uid);
  final FirebaseFirestore _db;
  final String uid;

  CollectionReference<Json> get _col =>
      _db.collection('users').doc(uid).collection('custom_foods');

  Stream<List<CustomFood>> watch() =>
      _col.snapshots().map((q) => q.mapDocs(CustomFood.fromJson));

  Future<void> add(CustomFood f) => _col.add(f.toJson());
  Future<void> delete(String id) => _col.doc(id).delete();
}

/// Scans used today: `ai_usage/{uid}`, written by estimate_nutrition.
class ScanUsage {
  const ScanUsage({required this.used, required this.limit});
  final int used;
  final int limit;
  int get left => (limit - used).clamp(0, limit);

  /// Matches the function's AI_DAILY_LIMIT default, until a scan stores it.
  static const defaultLimit = 20;
}

/// Photo nutrition estimates.
class ScanRepository {
  ScanRepository(this._db, this._functions, this.uid);
  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;
  final String uid;

  Stream<ScanUsage> watchUsage(DayKey today) =>
      _db.collection('ai_usage').doc(uid).snapshots().map((s) {
        final d = s.data();
        final limit = (d?['limit'] as num?)?.toInt() ?? ScanUsage.defaultLimit;
        final used = d != null && d['date'] == today.id
            ? (d['count'] as num?)?.toInt() ?? 0
            : 0;
        return ScanUsage(used: used, limit: limit);
      });

  /// Sends a photo (base64) and an optional note; returns the raw estimate:
  /// `{name, items: [{name, portion, calories, nutrients, note?}], remaining}`.
  /// Throws [FirebaseFunctionsException]: `resource-exhausted` when today's
  /// scans are used up, `failed-precondition` when no food was found.
  Future<Map<String, dynamic>> estimate({
    required String imageBase64,
    required String mimeType,
    String? note,
  }) async {
    final res = await _functions
        .httpsCallable(
          'estimate_nutrition',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 70)),
        )
        .call<Map<String, dynamic>>({
          'image': imageBase64,
          'mime_type': mimeType,
          if (note != null && note.trim().isNotEmpty) 'text': note.trim(),
        });
    return Map<String, dynamic>.from(res.data);
  }
}

/// Account-level server calls.
class AccountRepository {
  AccountRepository(this._functions);
  final FirebaseFunctions _functions;

  /// Deletes all of the user's data and the auth account. Throws a
  /// [FirebaseFunctionsException] with message `requires-recent-login` when
  /// the person must sign in again first.
  Future<void> deleteAccount() =>
      _functions.httpsCallable('delete_account').call<void>();
}

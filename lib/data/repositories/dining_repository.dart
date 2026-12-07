import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/time/day_key.dart';
import '../firestore_x.dart';
import '../models/dining.dart';

/// Public dining data: hours, menus, recipes and chain menus. Read-only.
///
/// The rules let only signed-in users read it. While [signedIn] is false
/// nothing is fetched: streams stay pending and lookups come back empty.
class DiningRepository {
  DiningRepository(this._db, {this.signedIn = true});
  final FirebaseFirestore _db;
  final bool signedIn;

  Stream<HoursDay?> watchHours(DayKey day) => !signedIn
      ? const Stream.empty()
      : _db
            .collection('hours')
            .doc(day.id)
            .snapshots()
            .map((s) => s.exists ? HoursDay.fromJson(s.data()!) : null);

  /// True while [day]'s hours come from this phone's cache rather than the
  /// server: offline, or not yet confirmed.
  Stream<bool> watchHoursFromCache(DayKey day) => !signedIn
      ? Stream.value(false)
      : _db
            .collection('hours')
            .doc(day.id)
            .snapshots(includeMetadataChanges: true)
            .map((s) => s.metadata.isFromCache)
            .distinct();

  /// Every hall menu for [day] (closed ones included).
  Stream<List<Menu>> watchMenus(DayKey day) => !signedIn
      ? const Stream.empty()
      : _db
            .collection('menus')
            .where('date', isEqualTo: day.id)
            .snapshots()
            .map((q) => q.mapDocs(Menu.fromJson));

  Stream<Menu?> watchMenu(String slug, DayKey day) => !signedIn
      ? const Stream.empty()
      : _db
            .collection('menus')
            .doc(Menu.docId(slug, day))
            .snapshots()
            .map((s) => s.exists ? Menu.fromJson(s.data()!) : null);

  Future<Recipe?> recipe(String id) async {
    if (!signedIn) return null;
    final s = await _db.collection('recipes').doc(id).get();
    final d = s.withId();
    return d == null ? null : Recipe.fromJson(d);
  }

  Stream<List<StaticMenu>> watchStaticMenus() => !signedIn
      ? const Stream.empty()
      : _db
            .collection('static_menus')
            .snapshots()
            .map((q) => q.mapDocs(StaticMenu.fromJson));

  Future<List<Location>> locations() async {
    if (!signedIn) return const [];
    final q = await _db.collection('locations').get();
    return q.docs
        .map((d) => Location.fromJson({...d.data(), 'slug': d.id}))
        .toList();
  }

  /// Recipes whose name has a word starting with [prefix] (lowercase).
  Future<List<Recipe>> search(String prefix, {int limit = 30}) async {
    final p = prefix.trim().toLowerCase();
    if (p.isEmpty || !signedIn) return const [];
    final q = await _db
        .collection('recipes')
        .where('search', arrayContains: p)
        .limit(limit)
        .get();
    return q.mapDocs(Recipe.fromJson);
  }
}

import 'package:carolina_calories/data/auth_service.dart';
import 'package:carolina_calories/data/providers.dart';
import 'package:carolina_calories/data/repositories/user_repositories.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:carolina_calories/features/me/goals_editor.dart';
import 'package:carolina_calories/features/me/me_screen.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

final today = DayKey.today();
final now = today.start.add(const Duration(hours: 10));

class FakeAccount implements AccountRepository {
  FakeAccount({this.error});
  final Object? error;
  int calls = 0;

  @override
  Future<void> deleteAccount() async {
    calls++;
    if (error != null) throw error!;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeUser implements User {
  @override
  bool get isAnonymous => false;
  @override
  String? get email => 'ram@example.edu';
  @override
  String? get displayName => null;
  @override
  List<UserInfo> get providerData => const [];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeAuth implements AuthService {
  int signOuts = 0;

  @override
  Future<void> signOut() async => signOuts++;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const goalProfile = {
  'onboarded': true,
  'intent': 'goal',
  'birth_year': 2003,
  'height_cm': 178.0,
  'sex': 'male',
  'activity_level': 'light',
  'goals': {
    'mode': 'lose',
    'calories': 2200.0,
    'protein_g': 150.0,
    'carbs_g': 230.0,
    'fat_g': 70.0,
    'rate_kg_per_week': -0.45,
  },
  'tdee': {'estimate': 2700.0, 'source': 'formula'},
};

Future<FakeFirebaseFirestore> seed({
  Map<String, Object?> profile = goalProfile,
  bool weighIn = true,
}) async {
  final db = FakeFirebaseFirestore();
  final user = db.collection('users').doc(uid);
  await user.set(profile);
  if (weighIn) {
    await user.collection('weights').doc(today.addDays(-3).id).set({
      'kg': 80.0,
      'logged_at': ts(today.addDays(-3).start),
    });
  }
  return db;
}

Future<Map<String, dynamic>> readProfile(FakeFirebaseFirestore db) async =>
    (await db.collection('users').doc(uid).get()).data()!;

Future<void> pumpMe(
  WidgetTester t,
  FakeFirebaseFirestore db, {
  FakeAccount? account,
  FakeAuth? auth,
  Widget screen = const MeScreen(),
  Size size = const Size(390, 844),
}) async {
  await pumpScreen(t, screen, size: size, [
    ...fakeApp(db, now: now),
    authStateProvider.overrideWith((_) => Stream.value(null)),
    accountRepositoryProvider.overrideWithValue(account ?? FakeAccount()),
    authServiceProvider.overrideWithValue(auth ?? FakeAuth()),
  ]);
  await t.pump(const Duration(milliseconds: 200));
}

Future<void> scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'names the device: phone, or iPad on an iPad',
    (t) async {
      final db = await seed();
      await pumpMe(t, db);
      await scrollTo(t, find.text('ON THIS PHONE'));
      expect(
        find.textContaining('Location stays on your phone.'),
        findsOneWidget,
      );

      await pumpMe(t, db, size: const Size(1032, 1376));
      await scrollTo(t, find.text('ON THIS IPAD'));
      expect(find.text('ON THIS PHONE'), findsNothing);
      expect(
        find.textContaining('Location stays on your iPad.'),
        findsOneWidget,
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('guest sees Save your data and their goal', (t) async {
    final db = await seed();
    await pumpMe(t, db);
    expect(find.byKey(const Key('save-your-data')), findsOneWidget);
    expect(find.text('Losing weight'), findsOneWidget);
    expect(find.text('2,200 kcal · 150g protein a day'), findsOneWidget);
  });

  testWidgets('privacy toggles write prefs', (t) async {
    final db = await seed();
    await pumpMe(t, db);
    await scrollTo(t, find.byKey(const Key('hide-goals')));
    await t.tap(find.byKey(const Key('hide-calories')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('hide-weight')));
    await t.pumpAndSettle();
    final prefs = (await readProfile(db))['prefs'] as Map;
    expect(prefs['hide_calories'], isTrue);
    expect(prefs['hide_weight'], isTrue);
    expect(prefs['hide_goals'], isNot(true));
    // Goals tile drops kcal once calories are hidden.
    await t.scrollUntilVisible(
      find.text('150g protein a day'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('kcal'), findsNothing);
  });

  testWidgets('units and diet edit prefs; goals and weights untouched', (
    t,
  ) async {
    final db = await seed();
    await pumpMe(t, db);
    await t.tap(find.text('kg · cm'));
    await t.pumpAndSettle();
    await scrollTo(t, find.text('Vegetarian'));
    await t.tap(find.text('Vegetarian'));
    await t.pumpAndSettle();
    final p = await readProfile(db);
    expect((p['prefs'] as Map)['units'], 'metric');
    expect((p['prefs'] as Map)['diet'], ['vegetarian']);
    expect((p['goals'] as Map)['calories'], 2200.0);
    final w = await db.collection('users').doc(uid).collection('weights').get();
    expect(w.docs, hasLength(1));
  });

  testWidgets('picks lean toward what Me says; carbs one way only', (t) async {
    final db = await seed();
    await pumpMe(t, db);
    await scrollTo(t, find.text('Lower fat'));
    await t.tap(find.text('Lower fat'));
    await t.pumpAndSettle();
    await t.tap(find.text('Lower carb'));
    await t.pumpAndSettle();
    await t.tap(find.text('More carbs'));
    await t.pumpAndSettle();
    final p = await readProfile(db);
    expect((p['prefs'] as Map)['emphasis'], ['low_fat', 'high_carb']);
  });

  testWidgets('favorite alerts asks for permission first', (t) async {
    final db = await seed();
    final notifications = FakeNotifications();
    await pumpScreen(t, const MeScreen(), [
      ...fakeApp(db, now: now, notifications: notifications),
      authStateProvider.overrideWith((_) => Stream.value(null)),
    ]);
    await t.pump(const Duration(milliseconds: 200));
    await scrollTo(t, find.byKey(const Key('notify-favorites')));
    await t.tap(find.byKey(const Key('notify-favorites')));
    await t.pumpAndSettle();
    expect(notifications.asked, 1);
    expect(((await readProfile(db))['prefs'] as Map)['notify_favorites'], true);
  });

  testWidgets('turning alerts off removes this phone', (t) async {
    final db = await seed(
      profile: {
        ...goalProfile,
        'prefs': {'notify_favorites': true},
      },
    );
    final notifications = FakeNotifications();
    await pumpScreen(t, const MeScreen(), [
      ...fakeApp(db, now: now, notifications: notifications),
      authStateProvider.overrideWith((_) => Stream.value(null)),
    ]);
    await t.pump(const Duration(milliseconds: 200));
    await scrollTo(t, find.byKey(const Key('notify-favorites')));
    await t.tap(find.byKey(const Key('notify-favorites')));
    await t.pumpAndSettle();
    expect(notifications.asked, 0);
    expect(notifications.disabled, [uid]);
    expect(
      ((await readProfile(db))['prefs'] as Map)['notify_favorites'],
      false,
    );
  });

  testWidgets('sign out removes this phone from alerts first', (t) async {
    final db = await seed();
    final notifications = FakeNotifications();
    final auth = FakeAuth();
    await pumpScreen(t, const MeScreen(), [
      ...fakeApp(db, now: now, notifications: notifications),
      authStateProvider.overrideWith((_) => Stream.value(FakeUser())),
      authServiceProvider.overrideWithValue(auth),
    ]);
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.byKey(const Key('sign-out')));
    await t.pumpAndSettle();
    expect(notifications.disabled, [uid]);
    expect(auth.signOuts, 1);
  });

  testWidgets('delete all data needs DELETE typed, then starts fresh', (
    t,
  ) async {
    final db = await seed();
    final account = FakeAccount();
    final auth = FakeAuth();
    await pumpMe(t, db, account: account, auth: auth);
    await scrollTo(t, find.byKey(const Key('delete-account')));
    await t.tap(find.byKey(const Key('delete-account')));
    await t.pumpAndSettle();
    final confirm = find.byKey(const Key('delete-confirm'));
    expect(t.widget<FilledButton>(confirm).onPressed, isNull);
    await t.enterText(find.byKey(const Key('delete-confirm-input')), 'delete');
    await t.pump();
    await t.tap(confirm);
    await t.pumpAndSettle();
    expect(account.calls, 1);
    expect(auth.signOuts, 1);
    expect(find.text('All your data was deleted.'), findsOneWidget);
  });

  testWidgets('delete asks to sign in again when the server requires it', (
    t,
  ) async {
    final db = await seed();
    final account = FakeAccount(
      error: FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'requires-recent-login',
      ),
    );
    final auth = FakeAuth();
    await pumpMe(t, db, account: account, auth: auth);
    await scrollTo(t, find.byKey(const Key('delete-account')));
    await t.tap(find.byKey(const Key('delete-account')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('delete-confirm-input')), 'DELETE');
    await t.pump();
    await t.tap(find.byKey(const Key('delete-confirm')));
    await t.pumpAndSettle();
    expect(auth.signOuts, 0);
    expect(find.textContaining('sign out and back in'), findsOneWidget);
  });

  testWidgets('goals editor recomputes; same weight writes no weigh-in', (
    t,
  ) async {
    final db = await seed();
    await pumpMe(t, db, screen: const GoalsEditor());
    expect(find.text('176.4'), findsOneWidget);
    await t.tap(find.text('Maintain'));
    await t.pumpAndSettle();
    await scrollTo(t, find.byKey(const Key('goals-save')));
    await t.tap(find.byKey(const Key('goals-save')));
    await t.pumpAndSettle();
    final p = await readProfile(db);
    final goals = p['goals'] as Map;
    expect(goals['mode'], 'maintain');
    expect(p['intent'], 'track');
    // Maintenance for this person is well above the old cut.
    expect((goals['calories'] as num), greaterThan(2200));
    final w = await db.collection('users').doc(uid).collection('weights').get();
    expect(w.docs.map((d) => d.id), [today.addDays(-3).id]);
  });

  testWidgets('goals editor: a new weight lands on today only', (t) async {
    final db = await seed();
    await pumpMe(t, db, screen: const GoalsEditor());
    await t.enterText(find.byKey(const Key('weight')), '170');
    await scrollTo(t, find.byKey(const Key('goals-save')));
    await t.tap(find.byKey(const Key('goals-save')));
    await t.pumpAndSettle();
    final w = await db.collection('users').doc(uid).collection('weights').get();
    final byId = {for (final d in w.docs) d.id: d.data()['kg'] as num};
    expect(byId[today.addDays(-3).id], 80.0);
    expect(byId[today.id], closeTo(77.1, 0.1));
  });

  testWidgets('goals editor: under 18 gets maintenance only', (t) async {
    final db = await seed(
      profile: {...goalProfile, 'birth_year': now.year - 16},
    );
    await pumpMe(t, db, screen: const GoalsEditor());
    expect(find.byKey(const Key('minor-note')), findsOneWidget);
    expect(find.text('Lose'), findsNothing);
    await scrollTo(t, find.byKey(const Key('goals-save')));
    await t.tap(find.byKey(const Key('goals-save')));
    await t.pumpAndSettle();
    expect(((await readProfile(db))['goals'] as Map)['mode'], 'maintain');
  });
}

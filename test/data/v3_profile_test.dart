import 'package:carolina_calories/data/models/user.dart';
import 'package:carolina_calories/data/repositories/user_repositories.dart';
import 'package:carolina_calories/data/v3_migration.dart';
import 'package:carolina_calories/domain/time/day_key.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// The App Store update lands on users whose data v3 wrote. Their profile
/// and weigh-ins come along; nothing of v3's is changed.
void main() {
  final now = DateTime(2026, 12, 6, 12);
  Map<String, dynamic> v3({Map<String, dynamic> extra = const {}}) => {
    'name': ' Alice ',
    'age': 20,
    'weight': 160.0,
    'height': 66.0,
    'gender': 'Female',
    'activityLevel': 'Moderately Active',
    'goal': 'Lose Weight',
    'nutritionTargets': {'calories': 1800, 'protein': 120},
    'weightGoal': {
      'startWeight': 170.0,
      'targetWeight': 150.0,
      'targetWeeks': 20,
    },
    'setupComplete': true,
    'accountSetup': true,
    'createdAt': Timestamp.fromDate(DateTime(2025, 9, 1)),
    ...extra,
  };

  group('isV3Profile', () {
    test('a set-up v3 doc, not one v4 has touched or a bare stub', () {
      expect(isV3Profile(v3()), isTrue);
      expect(isV3Profile({...v3(), 'onboarded': false}), isFalse);
      expect(isV3Profile({'accountSetup': false}), isFalse);
      expect(isV3Profile({'display_name': 'A', 'onboarded': true}), isFalse);
    });
  });

  group('migrateV3', () {
    test('maps body data, goal and pace onto v4 units and keys', () {
      final m = migrateV3(v3(), {
        '2026-11-01': {
          'weight': 165.0,
          'date': Timestamp.fromDate(DateTime(2026, 11, 1)),
        },
        '2026-12-01': {
          'weight': 160.0,
          'date': Timestamp.fromDate(DateTime(2026, 12, 1)),
        },
      }, now: now);
      final p = m.profile;
      expect(p.onboarded, isTrue);
      expect(p.displayName, 'Alice');
      expect(p.birthYear, 2005); // age 20 when asked, in 2025
      expect(p.heightCm, closeTo(167.64, 0.01));
      expect(p.sex, 'female');
      expect(p.activityLevel, 'moderate');
      expect(p.intent, 'goal');
      expect(p.prefs.units, 'imperial');
      expect(p.goals!.mode, 'lose');
      // 20 lb over 20 weeks = 1 lb/week, recomputed by v4's rules.
      expect(p.goals!.rateKgPerWeek, closeTo(-0.4536, 0.001));
      expect(p.goals!.weightKg, closeTo(68.04, 0.01));
      expect(p.goals!.calories, greaterThan(1200));
      expect(p.tdee!.estimate, greaterThan(p.goals!.calories!));
      expect(m.weighIns.keys.map((d) => d.id), ['2026-11-01', '2026-12-01']);
      expect(m.weighIns[DayKey.parse('2026-12-01')]!.kg, closeTo(72.57, 0.01));
    });

    test(
      'without logs, the profile weight is kept, dated when it was saved',
      () {
        final m = migrateV3(
          v3(
            extra: {'updatedAt': Timestamp.fromDate(DateTime(2026, 10, 3, 9))},
          ),
          {},
          now: now,
        );
        expect(m.weighIns.keys.single.id, '2026-10-03');
        expect(m.weighIns.values.single.kg, closeTo(72.57, 0.01));
      },
    );

    test('maintain is a tracker with no target weight', () {
      final m = migrateV3(
        v3(
          extra: {'goal': 'Maintain Weight', 'weightGoal': <String, dynamic>{}},
        ),
        {},
        now: now,
      );
      expect(m.profile.intent, 'track');
      expect(m.profile.goals!.mode, 'maintain');
      expect(m.profile.goals!.weightKg, isNull);
      expect(m.profile.goals!.rateKgPerWeek, 0);
    });

    test('a minor asking to lose gets maintenance, as in v4 onboarding', () {
      final m = migrateV3(v3(extra: {'age': 16}), {}, now: now);
      expect(m.profile.goals!.mode, 'maintain');
      expect(m.profile.intent, 'track');
    });

    test('missing or junk body data skips goals, keeps the rest', () {
      final m = migrateV3(
        {
          'name': 'Bo',
          'setupComplete': true,
          'gender': 'Other',
          'height': 'tall',
        },
        {
          'not-a-date': {'weight': 150.0},
          '2026-12-01': {'weight': -3},
        },
        now: now,
      );
      expect(m.profile.goals, isNull);
      expect(m.profile.tdee, isNull);
      expect(m.profile.heightCm, isNull);
      expect(m.profile.sex, 'unspecified');
      expect(m.profile.intent, 'track');
      expect(m.weighIns, isEmpty);
    });
  });

  group('ProfileRepository.watch', () {
    test(
      'migrates once, behind the splash, and leaves v3 data in place',
      () async {
        final db = FakeFirebaseFirestore();
        final user = db.collection('users').doc('alice');
        await user.set(v3());
        await user.collection('weight_logs').doc('2026-12-01').set({
          'weight': 160.0,
          'date': Timestamp.fromDate(DateTime(2026, 12, 1)),
        });

        final first = await ProfileRepository(db, 'alice').watch().first;
        expect(first!.onboarded, isTrue); // never emitted the v3 profile
        expect(first.goals!.mode, 'lose');

        final w = await user.collection('weights').doc('2026-12-01').get();
        expect(w.data()!['kg'], closeTo(72.57, 0.01));
        expect(w.data()!.keys.toSet(), {'kg', 'logged_at'});

        final doc = (await user.get()).data()!;
        expect(doc['setupComplete'], isTrue); // v3's fields untouched
        expect(doc['nutritionTargets'], {'calories': 1800, 'protein': 120});
        final logs = await user.collection('weight_logs').get();
        expect(logs.docs, hasLength(1));
      },
    );

    test('a v4 profile streams as before', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('users').doc('bob').set({
        'display_name': 'Bob',
        'onboarded': true,
      });
      final p = await ProfileRepository(db, 'bob').watch().first;
      expect(p!.displayName, 'Bob');
      expect(
        await db
            .collection('users')
            .doc('bob')
            .collection('weights')
            .get()
            .then((q) => q.docs),
        isEmpty,
      );
    });

    test('a missing doc is null', () async {
      final p = await ProfileRepository(
        FakeFirebaseFirestore(),
        'x',
      ).watch().first;
      expect(p, isNull);
    });
  });

  test('v4 reads a v3 doc it has not migrated as not onboarded', () {
    final p = UserProfile.fromJson(v3());
    expect(p.onboarded, isFalse);
    expect(p.goals, isNull);
  });
}

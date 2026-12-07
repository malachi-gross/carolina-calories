import 'dart:async';
import 'dart:io';

import 'package:carolina_calories/data/device_services.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

class FakePush implements PushPlatform {
  FakePush({this.granted = true, this.failRegister = false});
  bool granted;
  bool failRegister;
  int prompts = 0;
  int registers = 0;
  Map<String, dynamic>? launchData;
  final fids = StreamController<String>.broadcast(sync: true);
  final tapData = StreamController<Map<String, dynamic>>.broadcast();

  @override
  String get platform => 'ios';

  @override
  Future<bool> requestPermission() async {
    prompts++;
    return granted;
  }

  @override
  Future<bool> isAuthorized() async => granted;

  @override
  Future<void> register() async {
    registers++;
    if (failRegister) throw StateError('no APNs token');
  }

  @override
  Stream<String> get registrations => fids.stream;

  @override
  Future<Map<String, dynamic>?> initialTap() async => launchData;

  @override
  Stream<Map<String, dynamic>> get taps => tapData.stream;
}

/// Field names the devices rule allows, read from firestore.rules.
Set<String> deviceRuleKeys() {
  final rules = File('firestore.rules').readAsStringSync();
  final at = rules.indexOf('match /devices/');
  final list = RegExp(
    r'hasOnly\(\[([^\]]*)\]',
  ).firstMatch(rules.substring(at))!;
  return RegExp(r"'([a-z_]+)'").allMatches(list[1]!).map((m) => m[1]!).toSet();
}

void main() {
  late FakeFirebaseFirestore db;
  late FakePush push;
  late DeviceRegistry registry;

  setUp(() {
    db = FakeFirebaseFirestore();
    push = FakePush();
    registry = DeviceRegistry(db, push);
  });
  tearDown(() => registry.dispose());

  Future<List<String>> devices(String uid) async {
    await pumpEventQueue();
    final q = await db.collection('users').doc(uid).collection('devices').get();
    return [for (final d in q.docs) d.id];
  }

  group('DeviceRegistry', () {
    test(
      'enable asks, registers, and saves the id the backend sends to',
      () async {
        expect(await registry.enable('u1'), isTrue);
        expect(push.prompts, 1);
        expect(push.registers, 1);
        push.fids.add('fid-1');
        expect(await devices('u1'), ['fid-1']);
        final doc = await db
            .collection('users')
            .doc('u1')
            .collection('devices')
            .doc('fid-1')
            .get();
        expect(doc.data()!.keys.toSet(), deviceRuleKeys());
        expect(doc.data()!['platform'], 'ios');
      },
    );

    test('a denied permission registers nothing', () async {
      push.granted = false;
      expect(await registry.enable('u1'), isFalse);
      expect(push.registers, 0);
      push.fids.add('fid-1');
      expect(await devices('u1'), isEmpty);
    });

    test('a failed registration still counts as allowed', () async {
      push.failRegister = true;
      expect(await registry.enable('u1'), isTrue);
      await pumpEventQueue();
      expect(await devices('u1'), isEmpty);
    });

    test('an id that arrived earlier is saved at once', () async {
      push.fids.add('fid-early');
      await registry.enable('u1');
      expect(await devices('u1'), ['fid-early']);
    });

    test('a new id replaces the old one', () async {
      await registry.enable('u1');
      push.fids.add('fid-1');
      await pumpEventQueue();
      push.fids.add('fid-2');
      expect(await devices('u1'), ['fid-2']);
    });

    test('resume never prompts and registers once per account', () async {
      await registry.resume('u1');
      await registry.resume('u1');
      expect(push.prompts, 0);
      expect(push.registers, 1);
      push.fids.add('fid-1');
      expect(await devices('u1'), ['fid-1']);
    });

    test('resume does nothing without permission', () async {
      push.granted = false;
      await registry.resume('u1');
      expect(push.registers, 0);
    });

    test('pause stops saving; disable removes this device', () async {
      await registry.enable('u1');
      push.fids.add('fid-1');
      expect(await devices('u1'), ['fid-1']);
      await registry.disable('u1');
      expect(await devices('u1'), isEmpty);
      push.fids.add('fid-2');
      expect(await devices('u1'), isEmpty);

      await registry.resume('u1');
      registry.pause();
      push.fids.add('fid-3');
      expect(await devices('u1'), ['fid-2']);
    });

    test('taps map to safe in-app routes', () async {
      push.launchData = {'route': '/dining', 'date': '2026-12-07'};
      expect(await registry.initialRoute(), '/dining');
      final routes = <String>[];
      final sub = registry.openedRoutes.listen(routes.add);
      push.tapData
        ..add({'route': '/today'})
        ..add({'route': 'https://evil.example/dining'})
        ..add({'nothing': 'here'});
      await pumpEventQueue();
      expect(routes, ['/today']);
      await sub.cancel();
    });
  });

  group('routeFromPush', () {
    test('allows tab roots and their children only', () {
      expect(routeFromPush({'route': '/dining'}), '/dining');
      expect(
        routeFromPush({'route': '/dining/hall/chase'}),
        '/dining/hall/chase',
      );
      expect(routeFromPush({'route': '/me'}), '/me');
      expect(routeFromPush({'route': '/welcome'}), isNull);
      expect(routeFromPush({'route': '/diningx'}), isNull);
      expect(routeFromPush({'route': '//evil.example/dining'}), isNull);
      expect(routeFromPush({'route': 'myapp://dining'}), isNull);
      expect(routeFromPush({'route': 3}), isNull);
      expect(routeFromPush({}), isNull);
    });
  });
}

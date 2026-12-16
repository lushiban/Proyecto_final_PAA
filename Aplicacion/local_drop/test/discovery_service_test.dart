import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/app_runtime.dart';
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/discovery_service.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_host.dart';
import 'package:local_drop/infrastructure/v2_client.dart';

import 'support/tls_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'F3 Windows publication is ephemeral and withdrawal errors remain visible',
    () async {
      const channel = MethodChannel('localdrop/discovery');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final announcements = <Map<dynamic, dynamic>>[];
      var refuseWithdrawal = true;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'publish') {
          announcements.add(call.arguments as Map);
          return {'published': true};
        }
        if (refuseWithdrawal) throw PlatformException(code: 'dns');
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final service = DiscoveryService(
        platform: DiscoveryPlatform.windows,
        channel: channel,
      );
      await service.publish(ip: '192.168.1.5', port: 45455, name: 'Equipo');
      expect(service.published, isTrue);
      expect(announcements.single.keys.toSet(), {
        'ip',
        'port',
        'name',
        'id',
        'caps',
      });
      await service.withdraw();
      expect(service.status, DiscoveryStatus.unavailable);
      expect(
        service.published,
        isTrue,
      ); // Do not pretend a failed withdrawal succeeded.
      refuseWithdrawal = false;
      await service.withdraw();
      expect(service.published, isFalse);
      await service.publish(ip: '192.168.1.5', port: 45455, name: 'Equipo');
      expect(announcements.first['id'], isNot(announcements.last['id']));
      await service.withdraw();
      service.dispose();
    },
  );
  test('F3 selection clears earlier trust and denied LAN prevents creating a transport', () async {
    const channel = MethodChannel('localdrop/discovery');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => {'granted': false},
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final root = await Directory.systemTemp.createTemp('localdrop-discovery-');
    var transports = 0;
    final runtime = await AppRuntime.open(
      root: root,
      isWindows: false,
      discovery: DiscoveryService(
        platform: DiscoveryPlatform.android,
        channel: channel,
        eventStream: const Stream.empty(),
      ),
      v2ClientFactory:
          (host, port, certificate, token, files, history, name, now) {
            transports++;
            throw StateError('Must not connect');
          },
    );
    try {
      runtime.connection.trustedCertificate = [1];
      runtime.connection.confirmFingerprint(true);
      runtime.connection.selectDiscovered(
        const DiscoveredHost('a', 'Equipo', '192.168.1.2', 45455, []),
      );
      expect(runtime.connection.trustedCertificate, isNull);
      expect(runtime.connection.fingerprintConfirmed, isFalse);
      runtime.connection.trustedCertificate = [1];
      runtime.connection.confirmFingerprint(true);
      await expectLater(
        runtime.connection.connect('192.168.1.2', 45455, 'token'),
        throwsA(isA<Exception>()),
      );
      expect(transports, 0);
    } finally {
      runtime.dispose();
      await root.delete(recursive: true);
    }
  });
  Map<String, Object?> announcement(String id, {String ip = '192.168.1.2'}) => {
    'type': 'found',
    'id': id,
    'name': 'Equipo',
    'ip': ip,
    'port': 45455,
    'version': 2,
    'caps': 'content50,events,receipts',
  };
  test('F3 announcements with equal names remain distinct and never establish trust', () {
    final a = DiscoveredHost.parse(announcement('a' * 32));
    final b = DiscoveredHost.parse(announcement('b' * 32));
    expect(a.name, b.name);
    expect(a.id, isNot(b.id));
    expect(a.trusted, isFalse);
    for (final invalid in [
      announcement('x'),
      announcement('a' * 32, ip: '127.0.0.1'),
      {...announcement('a' * 32), 'port': 0},
      {...announcement('a' * 32), 'version': 99},
      {...announcement('a' * 32), 'name': 'bad\nname'},
    ]) {
      expect(() => DiscoveredHost.parse(invalid), throwsFormatException);
    }
  });
  test(
    'F3 bounded discovery clears lost and changed-network services',
    () async {
      const channel = MethodChannel('localdrop/discovery');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'permission' ? {'granted': true} : true,
      );
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final events = StreamController<dynamic>.broadcast();
      final service = DiscoveryService(
        platform: DiscoveryPlatform.android,
        channel: channel,
        eventStream: events.stream,
      );
      try {
        await service.start();
        for (var i = 0; i < 110; i++) {
          events.add(announcement(i.toRadixString(16).padLeft(32, '0')));
        }
        await Future<void>.delayed(Duration.zero);
        expect(service.hosts.length, 100);
        events.add({'type': 'lost', 'id': '0' * 32});
        await Future<void>.delayed(Duration.zero);
        expect(service.hosts.length, 99);
        events.add({'type': 'reset'});
        await Future<void>.delayed(Duration.zero);
        expect(service.hosts, isEmpty);
      } finally {
        await service.stop();
        service.dispose();
        await events.close();
      }
    },
  );
  test(
    'F3 denied LAN permission explains fallback without starting discovery',
    () async {
      const channel = MethodChannel('localdrop/discovery');
      final calls = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return {'granted': false};
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final service = DiscoveryService(
        platform: DiscoveryPlatform.android,
        channel: channel,
        eventStream: const Stream.empty(),
      );
      await service.start();
      expect(calls, ['permission']);
      expect(service.status, DiscoveryStatus.permissionDenied);
      service.dispose();
    },
  );
  test('selectDiscovered clears stale trust and expired client when sessionExpired is true', () async {
    const channel = MethodChannel('localdrop/discovery');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'permission' ? {'granted': true} : null,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final root = await Directory.systemTemp.createTemp('localdrop-sel-exp-');
    final fixture = generateSelfSignedLoopbackFixture();
    final identity = fixture.writeTo(root);
    final hostRoot = await Directory('${root.path}/host').create();
    final clientRoot = await Directory('${root.path}/client').create();
    final hostDb = '${hostRoot.path}/host.sqlite3';
    await HistoryStore(hostDb).initialize();
    final host = LiteHost(LocalFileStore(hostRoot), HistoryStore(hostDb));
    await HttpOverrides.runWithHttpOverrides(() async {
      await host.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );
      final runtime = await AppRuntime.open(
        root: clientRoot,
        isWindows: false,
        discovery: DiscoveryService(
          platform: DiscoveryPlatform.android,
          channel: channel,
          eventStream: const Stream.empty(),
        ),
      );
      try {
        runtime.connection.trustedCertificate = fixture.certificatePem;
        runtime.connection.certificateFingerprint = 'old-fp';
        runtime.connection.confirmFingerprint(true);
        await runtime.connection.connect('127.0.0.1', host.port!, host.token!);
        final v2 = runtime.connection.client as V2Client;
        v2.sessionExpired = true;
        expect(runtime.connection.paired, isFalse);
        expect(runtime.connection.client, isNotNull);

        runtime.connection.selectDiscovered(
          const DiscoveredHost(
            'b1b2b3b4b5b6b7b8b9b0c1c2c3c4c5c6',
            'Nuevo PC',
            '192.168.100.40',
            45455,
            ['content50', 'events', 'receipts'],
          ),
        );
        expect(runtime.connection.client, isNull);
        expect(runtime.connection.trustedCertificate, isNull);
        expect(runtime.connection.certificateFingerprint, isNull);
        expect(runtime.connection.fingerprintConfirmed, isFalse);
        expect(runtime.connection.status, contains('Nuevo PC'));
      } finally {
        await runtime.close();
        await host.stop();
        await DatabaseWorker.closePath(hostDb);
        await root.delete(recursive: true);
      }
    }, _RealHttp());
  });
}

class _RealHttp extends HttpOverrides {}

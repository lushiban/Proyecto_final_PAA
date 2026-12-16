import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/pairing_code.dart' as pairing;
import 'package:local_drop/infrastructure/connection_diagnostics.dart';
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/discovery_service.dart';
import 'package:local_drop/infrastructure/event_client.dart';
import 'package:local_drop/infrastructure/event_hub.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_client.dart';
import 'package:local_drop/infrastructure/lite_host.dart';
import 'package:local_drop/infrastructure/v2_client.dart';
import 'package:local_drop/presentation/controllers/connection_controller.dart';
import 'package:local_drop/presentation/pages/devices_page.dart';

import 'support/tls_fixtures.dart';

class _RealLoopbackHttp extends HttpOverrides {}

Future<void> _waitFor(
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      throw TimeoutException('Condition not met within $timeout');
    }
    await Future<void>.delayed(const Duration(milliseconds: 15));
  }
}

Future<int> _pickFreeLoopbackPort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}

void _mockWindowsPairing(TestTlsFixture fixture) {
  const channel = MethodChannel('localdrop/windows_pairing');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    if (call.method == 'connectedProfiles') {
      return Uint8List.fromList([1, 2, 3, 4]);
    }
    if (call.method == 'certificateExpiry') {
      return DateTime.now()
          .toUtc()
          .add(const Duration(days: 30))
          .millisecondsSinceEpoch;
    }
    if (call.method == 'hostIdentity') {
      return {
        'certificate': pairing.publicCertificateDer(fixture.certificatePem),
        'privateKey': fixture.privateKeyPkcs8Der,
        'expires': DateTime.now()
            .toUtc()
            .add(const Duration(days: 30))
            .millisecondsSinceEpoch,
      };
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Liveness tracks disconnect, automatic recovery and host restart across both controllers', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-liveness-');
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final hostDb = '${hostRoot.path}/host.db';
      final clientDb = '${clientRoot.path}/client.db';
      await HistoryStore(hostDb).initialize();
      await HistoryStore(clientDb).initialize();

      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);
      _mockWindowsPairing(fixture);

      final winCtrl = ConnectionController(
        files: LocalFileStore(hostRoot),
        history: HistoryStore(hostDb),
        now: DateTime.now,
        isWindows: true,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
        listAddresses: () async => [InternetAddress.loopbackIPv4],
        clientFactory: (_, _, _, _, _, _, _) => throw UnimplementedError(),
        hostFactory: (f, h, c) => LiteHost(f, h, now: c),
        v2ClientFactory: (_, _, _, _, _, _, _, _) => throw UnimplementedError(),
        onTransferChanged: () {},
      );

      final androidCtrl = ConnectionController(
        files: LocalFileStore(clientRoot),
        history: HistoryStore(clientDb),
        now: DateTime.now,
        isWindows: false,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
        clientFactory: (ip, port, cert, token, files, hist, pin) => LiteClient(
          host: ip,
          port: port,
          trustedCertificate: cert,
          token: token,
          files: files,
          history: hist,
          pinnedCertificateDer: pin,
        ),
        hostFactory: (f, h, c) => LiteHost(f, h, now: c),
        v2ClientFactory: (ip, port, cert, token, files, hist, name, clock) =>
            V2Client(
              host: ip,
              port: port,
              trustedCertificate: cert,
              token: token,
              files: files,
              history: hist,
              deviceName: name,
              clock: clock,
              heartbeatInterval: const Duration(milliseconds: 80),
              heartbeatTimeout: const Duration(milliseconds: 240),
              initialRetryDelay: const Duration(milliseconds: 60),
              maxRetryDelay: const Duration(milliseconds: 200),
            ),
        onTransferChanged: () {},
      );

      try {
        await winCtrl.initialize();
        winCtrl.hostCertificatePath = identity.certificatePath;
        winCtrl.hostKeyPath = identity.keyPath;
        final port = await _pickFreeLoopbackPort();
        await winCtrl.startHost(port, manual: true);

        await androidCtrl.initialize();
        await androidCtrl.rename('Celular-Test');
        androidCtrl.trustedCertificate = fixture.certificatePem;
        androidCtrl.confirmFingerprint(true);

        // 1. Connect -> both sides show online & linked.
        await androidCtrl.connect('127.0.0.1', port, winCtrl.token!);
        await _waitFor(() => androidCtrl.connected && winCtrl.peerConnected);
        expect(androidCtrl.paired, isTrue);
        expect(androidCtrl.connected, isTrue);
        expect(
          androidCtrl.status,
          'Conectado en línea · solicitudes automáticas',
        );
        expect(winCtrl.peerName, 'Celular-Test');
        expect(winCtrl.peerConnected, isTrue);
        expect(winCtrl.canOffer, isTrue);

        // 2. Simulate temporary WSS network drop -> transitions offline, then recovers automatically.
        var winSawOffline = false;
        void trackWinOffline() {
          if (!winCtrl.peerConnected && winCtrl.peerName == 'Celular-Test') {
            winSawOffline = true;
          }
        }

        winCtrl.addListener(trackWinOffline);
        await winCtrl.host!.v2!.events.disconnect();
        await _waitFor(() => winCtrl.peerConnected && androidCtrl.connected);
        winCtrl.removeListener(trackWinOffline);
        expect(winSawOffline, isTrue);
        expect(winCtrl.canOffer, isTrue);
        expect(
          androidCtrl.status,
          'Conectado en línea · solicitudes automáticas',
        );

        // 3. Simulate host stop + restart on same port -> old session becomes invalid (401).
        await winCtrl.stopHost(interrupt: true);
        await _waitFor(() => !androidCtrl.connected);
        expect(androidCtrl.paired, isTrue);
        expect(
          androidCtrl.status,
          'Vinculado · sin conexión con el anfitrión (reintentando...)',
        );

        await winCtrl.startHost(port, manual: true);
        await _waitFor(() => !androidCtrl.paired);
        expect(androidCtrl.connected, isFalse);
        expect(
          androidCtrl.status,
          contains('caducó o el anfitrión se reinició'),
        );

        // User can re-pair immediately with the new host token without stale blocks.
        await androidCtrl.connect('127.0.0.1', port, winCtrl.token!);
        await _waitFor(() => androidCtrl.connected && winCtrl.peerConnected);
        expect(androidCtrl.paired, isTrue);
        expect(androidCtrl.connected, isTrue);
      } finally {
        winCtrl.dispose();
        androidCtrl.dispose();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test(
    'Heartbeat timeout detects silent peer loss on EventHub and EventClient',
    () async {
      await HttpOverrides.runWithHttpOverrides(() async {
        final cert = generateSelfSignedLoopbackFixture();
        final root = await Directory.systemTemp.createTemp('localdrop-hb-');
        final id = cert.writeTo(root);
        final server = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          SecurityContext()
            ..useCertificateChain(id.certificatePath)
            ..usePrivateKey(id.keyPath),
        );
        var authorized = true;
        var hubChanges = 0;
        final hub = EventHub(
          DateTime.now,
          () => authorized,
          onConnectionChanged: () => hubChanges++,
          heartbeatInterval: const Duration(milliseconds: 50),
          heartbeatTimeout: const Duration(milliseconds: 150),
        );
        server.listen((req) {
          if (req.uri.path == '/events') {
            unawaited(hub.attach(req));
          } else {
            req.response.statusCode = 404;
            unawaited(req.response.close());
          }
        });

        final http = HttpClient(
          context: SecurityContext(withTrustedRoots: false)
            ..setTrustedCertificatesBytes(cert.certificatePem),
        );
        final silentServer = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          SecurityContext()
            ..useCertificateChain(id.certificatePath)
            ..usePrivateKey(id.keyPath),
        );
        final silentSockets = <WebSocket>[];
        silentServer.listen((req) async {
          final ws = await WebSocketTransformer.upgrade(req);
          silentSockets.add(ws);
        });

        var clientChanges = 0;
        late EventClient eventClient;
        eventClient = EventClient(
          now: DateTime.now,
          refresh: () async {},
          onConnectionChanged: () => clientChanges++,
          heartbeatInterval: const Duration(milliseconds: 50),
          heartbeatTimeout: const Duration(milliseconds: 160),
          initialRetryDelay: const Duration(milliseconds: 80),
          maxRetryDelay: const Duration(milliseconds: 120),
          connect: () async {
            final req = await http.openUrl(
              'GET',
              Uri.parse('https://127.0.0.1:${silentServer.port}/events'),
            );
            req.headers.set('Connection', 'Upgrade');
            req.headers.set('Upgrade', 'websocket');
            req.headers.set('Sec-WebSocket-Version', '13');
            req.headers.set('Sec-WebSocket-Key', 'dGhlIHNhbXBsZSBub25jZQ==');
            final res = await req.close();
            return WebSocket.fromUpgradedSocket(
              await res.detachSocket(),
              serverSide: false,
            );
          },
        );

        try {
          await eventClient.start();
          expect(eventClient.connected, isTrue);
          await _waitFor(() => !eventClient.connected);
          expect(clientChanges, greaterThanOrEqualTo(2));
          eventClient.close();

          final req = await http.openUrl(
            'GET',
            Uri.parse('https://127.0.0.1:${server.port}/events'),
          );
          req.persistentConnection = false;
          req.headers.set('Connection', 'Upgrade');
          req.headers.set('Upgrade', 'websocket');
          req.headers.set('Sec-WebSocket-Version', '13');
          req.headers.set('Sec-WebSocket-Key', 'dGhlIHNhbXBsZSBub25jZQ==');
          final res = await req.close();
          final rawWs = WebSocket.fromUpgradedSocket(
            await res.detachSocket(),
            serverSide: false,
          );
          final rawSub = rawWs.listen((_) {});
          await _waitFor(() => hub.peerConnected);
          await _waitFor(() => !hub.peerConnected);
          expect(hubChanges, greaterThanOrEqualTo(2));
          await rawSub.cancel();
          await rawWs.close();
        } finally {
          eventClient.close();
          for (final s in silentSockets) {
            await s.close();
          }
          await hub.disconnect();
          http.close(force: true);
          await server.close(force: true);
          await silentServer.close(force: true);
          await root.delete(recursive: true);
        }
      }, _RealLoopbackHttp());
    },
  );

  testWidgets(
    'DevicesPage updates Windows and Android live status automatically without manual reload',
    (tester) async {
      await HttpOverrides.runWithHttpOverrides(() async {
        late Directory root;
        late String hostDb;
        late String clientDb;
        late ConnectionController winCtrl;
        late ConnectionController androidCtrl;
        final fixture = generateSelfSignedLoopbackFixture();
        _mockWindowsPairing(fixture);

        await tester.runAsync(() async {
          root = await Directory.systemTemp.createTemp('localdrop-live-ui-');
          final hostRoot = await Directory('${root.path}/host').create();
          final clientRoot = await Directory('${root.path}/client').create();
          hostDb = '${hostRoot.path}/host.db';
          clientDb = '${clientRoot.path}/client.db';
          await HistoryStore(hostDb).initialize();
          await HistoryStore(clientDb).initialize();
          final identity = fixture.writeTo(root);

          winCtrl = ConnectionController(
            files: LocalFileStore(hostRoot),
            history: HistoryStore(hostDb),
            now: DateTime.now,
            isWindows: true,
            discovery: DiscoveryService(
              platform: DiscoveryPlatform.unsupported,
            ),
            listAddresses: () async => [InternetAddress.loopbackIPv4],
            clientFactory: (_, _, _, _, _, _, _) => throw UnimplementedError(),
            hostFactory: (f, h, c) => LiteHost(f, h, now: c),
            v2ClientFactory: (_, _, _, _, _, _, _, _) =>
                throw UnimplementedError(),
            onTransferChanged: () {},
          );
          await winCtrl.initialize();
          winCtrl.hostCertificatePath = identity.certificatePath;
          winCtrl.hostKeyPath = identity.keyPath;
          final port = await _pickFreeLoopbackPort();
          await winCtrl.startHost(port, manual: true);

          androidCtrl = ConnectionController(
            files: LocalFileStore(clientRoot),
            history: HistoryStore(clientDb),
            now: DateTime.now,
            isWindows: false,
            discovery: DiscoveryService(
              platform: DiscoveryPlatform.unsupported,
            ),
            clientFactory: (_, _, _, _, _, _, _) => throw UnimplementedError(),
            hostFactory: (f, h, c) => LiteHost(f, h, now: c),
            v2ClientFactory:
                (ip, port, cert, token, files, hist, name, clock) => V2Client(
                  host: ip,
                  port: port,
                  trustedCertificate: cert,
                  token: token,
                  files: files,
                  history: hist,
                  deviceName: name,
                  clock: clock,
                  initialRetryDelay: const Duration(milliseconds: 60),
                  maxRetryDelay: const Duration(milliseconds: 120),
                ),
            onTransferChanged: () {},
          );
          await androidCtrl.initialize();
          await androidCtrl.rename('Pixel-UI');
          androidCtrl.trustedCertificate = fixture.certificatePem;
          androidCtrl.confirmFingerprint(true);
          await androidCtrl.connect('127.0.0.1', port, winCtrl.token!);
          await _waitFor(() => winCtrl.peerConnected && androidCtrl.connected);
        });

        addTearDown(() async {
          await tester.runAsync(() async {
            androidCtrl.dispose();
            winCtrl.dispose();
            await DatabaseWorker.closePath(hostDb);
            await DatabaseWorker.closePath(clientDb);
            await root.delete(recursive: true);
          });
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  Expanded(child: DevicesPage(controller: winCtrl)),
                  Expanded(child: DevicesPage(controller: androidCtrl)),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Conectado en línea: Pixel-UI'), findsOneWidget);
        expect(
          find.text('Conectado en línea · solicitudes automáticas'),
          findsOneWidget,
        );

        // Client disconnects -> Windows updates automatically to linked-offline.
        await tester.runAsync(() async {
          androidCtrl.disconnect();
          await _waitFor(() => !winCtrl.peerConnected);
        });
        await tester.pump();
        expect(find.text('Vinculado (sin conexión): Pixel-UI'), findsOneWidget);
        expect(find.text('Desconectado'), findsOneWidget);
      }, _RealLoopbackHttp());
    },
  );

  test('Compatibility mode (/lite/v1) probe detects offline host and session invalidation', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-v1-live-');
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final hostDb = '${hostRoot.path}/host.db';
      final clientDb = '${clientRoot.path}/client.db';
      await HistoryStore(hostDb).initialize();
      await HistoryStore(clientDb).initialize();
      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);
      _mockWindowsPairing(fixture);

      final winCtrl = ConnectionController(
        files: LocalFileStore(hostRoot),
        history: HistoryStore(hostDb),
        now: DateTime.now,
        isWindows: true,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
        listAddresses: () async => [InternetAddress.loopbackIPv4],
        clientFactory: (_, _, _, _, _, _, _) => throw UnimplementedError(),
        hostFactory: (f, h, c) => LiteHost(f, h, now: c),
        v2ClientFactory: (_, _, _, _, _, _, _, _) => throw UnimplementedError(),
        onTransferChanged: () {},
      );
      final androidCtrl = ConnectionController(
        files: LocalFileStore(clientRoot),
        history: HistoryStore(clientDb),
        now: DateTime.now,
        isWindows: false,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
        v1ProbeInterval: const Duration(milliseconds: 60),
        clientFactory: (ip, port, cert, token, files, hist, pin) => LiteClient(
          host: ip,
          port: port,
          trustedCertificate: cert,
          token: token,
          files: files,
          history: hist,
          pinnedCertificateDer: pin,
        ),
        hostFactory: (f, h, c) => LiteHost(f, h, now: c),
        v2ClientFactory: (_, _, _, _, _, _, _, _) => throw UnimplementedError(),
        onTransferChanged: () {},
      );

      try {
        winCtrl.setCompatibility(true);
        await winCtrl.initialize();
        winCtrl.hostCertificatePath = identity.certificatePath;
        winCtrl.hostKeyPath = identity.keyPath;
        final port = await _pickFreeLoopbackPort();
        await winCtrl.startHost(port, manual: true);

        androidCtrl.setCompatibility(true);
        await androidCtrl.initialize();
        androidCtrl.trustedCertificate = fixture.certificatePem;
        androidCtrl.confirmFingerprint(true);
        await androidCtrl.connect('127.0.0.1', port, winCtrl.token!);
        expect(androidCtrl.paired, isTrue);
        expect(androidCtrl.connected, isTrue);

        await winCtrl.stopHost(interrupt: true);
        await _waitFor(() => !androidCtrl.connected);
        expect(androidCtrl.paired, isTrue);
        expect(
          androidCtrl.status,
          'Vinculado · sin conexión con el anfitrión (reintentando...)',
        );

        await winCtrl.startHost(port, manual: true);
        await _waitFor(() => !androidCtrl.paired);
        expect(
          androidCtrl.status,
          contains('caducó o el anfitrión se reinició'),
        );
      } finally {
        winCtrl.dispose();
        androidCtrl.dispose();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('EventClient exposes initial failure, prevents concurrent starts and recovers immediately on poke()', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final cert = generateSelfSignedLoopbackFixture();
      final root = await Directory.systemTemp.createTemp('localdrop-poke-');
      final id = cert.writeTo(root);
      final server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        SecurityContext()
          ..useCertificateChain(id.certificatePath)
          ..usePrivateKey(id.keyPath),
      );
      final sockets = <WebSocket>[];
      var allowUpgrade = false;
      server.listen((req) async {
        if (req.uri.path == '/events' && allowUpgrade) {
          final ws = await WebSocketTransformer.upgrade(req);
          sockets.add(ws);
        } else {
          req.response.statusCode = HttpStatus.serviceUnavailable;
          await req.response.close();
        }
      });

      final http = HttpClient(
        context: SecurityContext(withTrustedRoots: false)
          ..setTrustedCertificatesBytes(cert.certificatePem),
      );
      var connectCalls = 0;
      final diag = ConnectionDiagnostics(platform: 'test', emitToLog: false);
      late EventClient client;
      client = EventClient(
        now: DateTime.now,
        refresh: () async {},
        onConnectionChanged: () {},
        diagnostics: diag,
        initialRetryDelay: const Duration(seconds: 30),
        maxRetryDelay: const Duration(seconds: 30),
        connect: () async {
          connectCalls++;
          final req = await http.openUrl(
            'GET',
            Uri.parse('https://127.0.0.1:${server.port}/events'),
          );
          req.persistentConnection = false;
          req.headers.set('Connection', 'Upgrade');
          req.headers.set('Upgrade', 'websocket');
          req.headers.set('Sec-WebSocket-Version', '13');
          req.headers.set('Sec-WebSocket-Key', 'dGhlIHNhbXBsZSBub25jZQ==');
          final res = await req.close();
          if (res.statusCode != 101) {
            await res.drain<void>();
            throw const WebSocketException('upgrade rejected');
          }
          return WebSocket.fromUpgradedSocket(
            await res.detachSocket(),
            serverSide: false,
          );
        },
      );

      try {
        // Initial start fails on WSS -> error must be visible, not silently lost.
        await client.start();
        expect(client.connected, isFalse);
        expect(client.everConnected, isFalse);
        expect(client.lastError?.code, 'websocket_failed');
        expect(connectCalls, 1);

        // Now allow upgrade and invoke poke() twice concurrently -> single connect, fast recovery.
        allowUpgrade = true;
        client.poke();
        client.poke();
        try {
          await _waitFor(
            () => client.connected,
            timeout: const Duration(seconds: 2),
          );
        } on TimeoutException {
          fail(
            'Did not connect: calls=$connectCalls lastError=${client.lastError?.code} phase=${client.lastErrorPhase} diag=${diag.recent.map((e) => e.toJson()).toList()}',
          );
        }
        expect(client.everConnected, isTrue);
        expect(client.lastError, isNull);
        expect(connectCalls, 2);
      } finally {
        client.close();
        for (final s in sockets) {
          await s.close();
        }
        http.close(force: true);
        await server.close(force: true);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('Windows resetPairing revokes orphaned session, rotates pairToken and re-pairs without restarting host', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-unlink-');
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final hostDb = '${hostRoot.path}/host.db';
      final clientDb = '${clientRoot.path}/client.db';
      await HistoryStore(hostDb).initialize();
      await HistoryStore(clientDb).initialize();

      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);
      _mockWindowsPairing(fixture);

      final winCtrl = ConnectionController(
        files: LocalFileStore(hostRoot),
        history: HistoryStore(hostDb),
        now: DateTime.now,
        isWindows: true,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
        listAddresses: () async => [InternetAddress.loopbackIPv4],
        clientFactory: (_, _, _, _, _, _, _) => throw UnimplementedError(),
        hostFactory: (f, h, c) => LiteHost(f, h, now: c),
        v2ClientFactory: (_, _, _, _, _, _, _, _) => throw UnimplementedError(),
        onTransferChanged: () {},
      );
      ConnectionController makeAndroid() => ConnectionController(
        files: LocalFileStore(clientRoot),
        history: HistoryStore(clientDb),
        now: DateTime.now,
        isWindows: false,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
        clientFactory: (_, _, _, _, _, _, _) => throw UnimplementedError(),
        hostFactory: (f, h, c) => LiteHost(f, h, now: c),
        v2ClientFactory: (ip, port, cert, token, files, hist, name, clock) =>
            V2Client(
              host: ip,
              port: port,
              trustedCertificate: cert,
              token: token,
              files: files,
              history: hist,
              deviceName: name,
              clock: clock,
              heartbeatInterval: const Duration(milliseconds: 80),
              heartbeatTimeout: const Duration(milliseconds: 240),
              initialRetryDelay: const Duration(milliseconds: 60),
              maxRetryDelay: const Duration(milliseconds: 120),
            ),
        onTransferChanged: () {},
      );
      final android1 = makeAndroid();
      final android2 = makeAndroid();

      try {
        await winCtrl.initialize();
        winCtrl.hostCertificatePath = identity.certificatePath;
        winCtrl.hostKeyPath = identity.keyPath;
        final port = await _pickFreeLoopbackPort();
        await winCtrl.startHost(port, manual: true);
        final oldPairToken = winCtrl.token!;

        await android1.initialize();
        await android1.rename('Android-1');
        android1.trustedCertificate = fixture.certificatePem;
        android1.confirmFingerprint(true);
        await android1.connect('127.0.0.1', port, oldPairToken);
        await _waitFor(() => android1.connected && winCtrl.peerConnected);
        final oldSessionToken =
            (android1.client as V2Client).authorizationToken;

        // Simulate Android app killed (loses RAM session); Windows retains orphan.
        android1.dispose();
        await _waitFor(() => !winCtrl.peerConnected);
        expect(winCtrl.peerName, 'Android-1');
        expect(winCtrl.canShowHostQr, isFalse);

        // Unlink safely without stopping HttpServer.
        await winCtrl.resetPairing();
        expect(winCtrl.host!.running, isTrue);
        expect(winCtrl.host!.port, port);
        expect(winCtrl.peerName, isNull);
        expect(winCtrl.canShowHostQr, isTrue);
        expect(winCtrl.token, isNot(oldPairToken));

        // Both old session token and old pairToken must be rejected with 401.
        final probe = HttpClient(
          context: SecurityContext(withTrustedRoots: false)
            ..setTrustedCertificatesBytes(fixture.certificatePem),
        );
        try {
          final r1 = await probe.openUrl(
            'GET',
            Uri.parse('https://127.0.0.1:$port/localdrop/v2/state'),
          );
          r1.headers.set('Authorization', 'Bearer $oldSessionToken');
          final res1 = await r1.close();
          await res1.drain<void>();
          expect(res1.statusCode, 401);

          final r2 = await probe.openUrl(
            'POST',
            Uri.parse('https://127.0.0.1:$port/localdrop/v2/sessions'),
          );
          r2.headers.set('Authorization', 'Bearer $oldPairToken');
          r2.headers.contentType = ContentType.json;
          const body = '{"deviceName":"Replay","version":2}';
          r2.contentLength = body.length;
          r2.write(body);
          final res2 = await r2.close();
          await res2.drain<void>();
          expect(res2.statusCode, 401);
        } finally {
          probe.close(force: true);
        }

        // New client pairs cleanly with the rotated token on the same host.
        await android2.initialize();
        await android2.rename('Android-2');
        android2.trustedCertificate = fixture.certificatePem;
        android2.confirmFingerprint(true);
        await android2.connect('127.0.0.1', port, winCtrl.token!);
        await _waitFor(() => android2.connected && winCtrl.peerConnected);
        expect(winCtrl.peerName, 'Android-2');
      } finally {
        android2.dispose();
        winCtrl.dispose();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('Interface prioritization prefers physical Wi-Fi/Ethernet LAN over virtual/VPN adapters', () {
    final ordered = ConnectionController.prioritizeInterfaces([
      (name: 'vEthernet (WSL)', address: InternetAddress('172.24.16.1')),
      (
        name: 'VirtualBox Host-Only Network',
        address: InternetAddress('192.168.56.1'),
      ),
      (name: 'Tailscale', address: InternetAddress('100.80.1.5')),
      (name: 'Wi-Fi', address: InternetAddress('192.168.100.34')),
    ]);
    expect(ordered.first.address.address, '192.168.100.34');
    expect(ordered.first.name, 'Wi-Fi');
    expect(ordered, hasLength(4));
  });

  test('onAppResumed triggers immediate reconnect when Android returns from background', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-resume-');
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final hostDb = '${hostRoot.path}/host.db';
      final clientDb = '${clientRoot.path}/client.db';
      await HistoryStore(hostDb).initialize();
      await HistoryStore(clientDb).initialize();
      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);
      _mockWindowsPairing(fixture);

      final winCtrl = ConnectionController(
        files: LocalFileStore(hostRoot),
        history: HistoryStore(hostDb),
        now: DateTime.now,
        isWindows: true,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
        listAddresses: () async => [InternetAddress.loopbackIPv4],
        clientFactory: (_, _, _, _, _, _, _) => throw UnimplementedError(),
        hostFactory: (f, h, c) => LiteHost(f, h, now: c),
        v2ClientFactory: (_, _, _, _, _, _, _, _) => throw UnimplementedError(),
        onTransferChanged: () {},
      );
      final androidCtrl = ConnectionController(
        files: LocalFileStore(clientRoot),
        history: HistoryStore(clientDb),
        now: DateTime.now,
        isWindows: false,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
        clientFactory: (_, _, _, _, _, _, _) => throw UnimplementedError(),
        hostFactory: (f, h, c) => LiteHost(f, h, now: c),
        v2ClientFactory: (ip, port, cert, token, files, hist, name, clock) =>
            V2Client(
              host: ip,
              port: port,
              trustedCertificate: cert,
              token: token,
              files: files,
              history: hist,
              deviceName: name,
              clock: clock,
              // Long backoff proves recovery comes from onAppResumed(), not timer.
              initialRetryDelay: const Duration(seconds: 30),
              maxRetryDelay: const Duration(seconds: 30),
            ),
        onTransferChanged: () {},
      );

      try {
        await winCtrl.initialize();
        winCtrl.hostCertificatePath = identity.certificatePath;
        winCtrl.hostKeyPath = identity.keyPath;
        final port = await _pickFreeLoopbackPort();
        await winCtrl.startHost(port, manual: true);

        await androidCtrl.initialize();
        androidCtrl.trustedCertificate = fixture.certificatePem;
        androidCtrl.confirmFingerprint(true);
        await androidCtrl.connect('127.0.0.1', port, winCtrl.token!);
        await _waitFor(() => androidCtrl.connected && winCtrl.peerConnected);

        // Drop WSS; backoff is 30 s so without onAppResumed() it would stay offline.
        await winCtrl.host!.v2!.events.disconnect();
        await _waitFor(() => !androidCtrl.connected);

        androidCtrl.onAppResumed();
        await _waitFor(
          () => androidCtrl.connected && winCtrl.peerConnected,
          timeout: const Duration(seconds: 3),
        );
      } finally {
        androidCtrl.dispose();
        winCtrl.dispose();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('Compatibility mode (/lite/v1) probe does not false-offline during a slow transfer and still detects real loss', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-v1-slow-');
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final clientDb = '${clientRoot.path}/client.db';
      await HistoryStore(clientDb).initialize();
      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);

      final server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        SecurityContext()
          ..useCertificateChain(identity.certificatePath)
          ..usePrivateKey(identity.keyPath),
      );
      const token =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      var releaseSlowTransfer = Completer<void>();
      server.listen((req) async {
        if (req.uri.path == '/lite/v1/session') {
          req.response.headers.contentType = ContentType.json;
          req.response.write('{"version":1}');
          await req.response.close();
        } else if (req.uri.path == '/lite/v1/transfers/slow/content') {
          req.response.headers.contentType = ContentType.binary;
          req.response.contentLength = 4;
          req.response.add([1, 2]);
          await req.response.flush();
          await releaseSlowTransfer.future;
          req.response.add([3, 4]);
          await req.response.close();
        } else {
          req.response.statusCode = 404;
          await req.response.close();
        }
      });

      final androidCtrl = ConnectionController(
        files: LocalFileStore(clientRoot),
        history: HistoryStore(clientDb),
        now: DateTime.now,
        isWindows: false,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
        v1ProbeInterval: const Duration(milliseconds: 50),
        v1ProbeTimeout: const Duration(milliseconds: 120),
        clientFactory: (ip, port, cert, tok, files, hist, pin) => LiteClient(
          host: ip,
          port: port,
          trustedCertificate: cert,
          token: tok,
          files: files,
          history: hist,
          pinnedCertificateDer: pin,
        ),
        hostFactory: (f, h, c) => LiteHost(f, h, now: c),
        v2ClientFactory: (_, _, _, _, _, _, _, _) => throw UnimplementedError(),
        onTransferChanged: () {},
      );

      try {
        androidCtrl.setCompatibility(true);
        await androidCtrl.initialize();
        androidCtrl.trustedCertificate = fixture.certificatePem;
        androidCtrl.confirmFingerprint(true);
        await androidCtrl.connect('127.0.0.1', server.port, token);
        expect(androidCtrl.connected, isTrue);

        var sawFalseOffline = false;
        void monitor() {
          if (!androidCtrl.connected) sawFalseOffline = true;
        }

        androidCtrl.addListener(monitor);
        // Occupy one HTTP connection with a slow v1 content download (~350ms > 120ms probe timeout).
        final slowReq = await androidCtrl.client!.openRequest(
          'GET',
          '/lite/v1/transfers/slow/content',
        );
        final slowRes = await slowReq.close();
        final slowDone = slowRes.drain<void>();
        await Future<void>.delayed(const Duration(milliseconds: 350));
        releaseSlowTransfer.complete();
        await slowDone;
        androidCtrl.removeListener(monitor);

        expect(
          sawFalseOffline,
          isFalse,
          reason: 'Slow v1 transfer must not starve the liveness probe',
        );
        expect(androidCtrl.connected, isTrue);

        // Now close the server -> real disconnect MUST still be detected.
        await server.close(force: true);
        await _waitFor(() => !androidCtrl.connected);
        expect(androidCtrl.connected, isFalse);
      } finally {
        if (!releaseSlowTransfer.isCompleted) releaseSlowTransfer.complete();
        androidCtrl.dispose();
        await server.close(force: true);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });
}

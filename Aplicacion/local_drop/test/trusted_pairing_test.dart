import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/app_failure.dart';
import 'package:local_drop/domain/pairing_code.dart' as pairing;
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/discovery_service.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_client.dart';
import 'package:local_drop/infrastructure/lite_host.dart';
import 'package:local_drop/infrastructure/secure_recovery_store.dart';
import 'package:local_drop/infrastructure/trusted_device_store.dart';
import 'package:local_drop/infrastructure/v2_client.dart';
import 'package:local_drop/presentation/controllers/connection_controller.dart';
import 'package:local_drop/protocol/v2/protocol_error.dart';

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

void _mockSecureStorage() {
  const channel = MethodChannel('localdrop/storage');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    final args = call.arguments as Map<Object?, Object?>;
    final id = args['id'] as String;
    final data = args['data'] as Uint8List;
    final tag = id.codeUnits;
    if (call.method == 'seal') {
      return Uint8List.fromList([
        ...tag,
        for (var i = 0; i < data.length; i++) data[i] ^ 0x5a,
      ]);
    }
    if (call.method == 'open') {
      if (data.length != tag.length + 32) {
        throw PlatformException(code: 'corrupt');
      }
      for (var i = 0; i < tag.length; i++) {
        if (data[i] != tag[i]) throw PlatformException(code: 'aad_mismatch');
      }
      return Uint8List.fromList([
        for (var i = 0; i < 32; i++) data[tag.length + i] ^ 0x5a,
      ]).asUnmodifiableView();
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

Future<
  ({
    ConnectionController controller,
    TrustedDeviceStore trust,
    SecureRecoveryStore secrets,
    String dbPath,
  })
>
_openController({
  required Directory root,
  required bool isWindows,
  required String name,
  DateTime Function()? clock,
}) async {
  final now = clock ?? DateTime.now;
  final dbPath = '${root.path}${Platform.pathSeparator}db.sqlite3';
  final history = HistoryStore(dbPath);
  await history.initialize();
  await history.setDisplayName(name);
  final secrets = SecureRecoveryStore(root);
  final trust = TrustedDeviceStore(dbPath, secrets: secrets);
  final files = LocalFileStore(root);
  final controller = ConnectionController(
    files: files,
    history: history,
    now: now,
    isWindows: isWindows,
    trustedStore: trust,
    discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
    listAddresses: isWindows
        ? () async => [InternetAddress.loopbackIPv4]
        : null,
    clientFactory: (host, port, cert, token, files, history, pin) => LiteClient(
      host: host,
      port: port,
      trustedCertificate: cert,
      token: token,
      files: files,
      history: history,
      pinnedCertificateDer: pin,
    ),
    hostFactory: (files, history, clock) =>
        LiteHost(files, history, now: clock, trustedDevices: trust),
    v2ClientFactory: (host, port, cert, token, files, history, name, now) =>
        V2Client(
          host: host,
          port: port,
          trustedCertificate: cert,
          token: token,
          files: files,
          history: history,
          deviceName: name,
          clock: now,
          secrets: secrets,
        ),
    onTransferChanged: () {},
  );
  await controller.initialize();
  return (
    controller: controller,
    trust: trust,
    secrets: secrets,
    dbPath: dbPath,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'computeSasCode binds 6-digit code to exact DER certificate and nonces',
    () {
      final certA = Uint8List.fromList(List<int>.generate(64, (i) => i + 1));
      final certMitm = Uint8List.fromList(certA)..[17] ^= 0x01;
      final code1 = computeSasCode(
        hostCertificateDer: certA,
        clientNonce: '0123456789abcdef0123456789abcdef',
        hostNonce: 'fedcba9876543210fedcba9876543210',
      );
      final code2 = computeSasCode(
        hostCertificateDer: certA,
        clientNonce: '0123456789abcdef0123456789abcdef',
        hostNonce: 'fedcba9876543210fedcba9876543210',
      );
      final codeMitm = computeSasCode(
        hostCertificateDer: certMitm,
        clientNonce: '0123456789abcdef0123456789abcdef',
        hostNonce: 'fedcba9876543210fedcba9876543210',
      );
      final codeDifferentNonce = computeSasCode(
        hostCertificateDer: certA,
        clientNonce: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        hostNonce: 'fedcba9876543210fedcba9876543210',
      );

      expect(code1, matches(RegExp(r'^\d{3} \d{3}$')));
      expect(code1, equals(code2));
      expect(codeMitm, isNot(equals(code1)));
      expect(codeDifferentNonce, isNot(equals(code1)));
    },
  );

  test('1-tap SAS verification remembers both peers and reconnects directly after client restart', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-sas-');
      final hostDir = await Directory('${root.path}/host').create();
      final clientDir = await Directory('${root.path}/client').create();
      final fixture = generateSelfSignedLoopbackFixture();
      _mockWindowsPairing(fixture);
      _mockSecureStorage();

      final hostEnv = await _openController(
        root: hostDir,
        isWindows: true,
        name: 'PC-Oficina',
      );
      final clientEnv = await _openController(
        root: clientDir,
        isWindows: false,
        name: 'Telefono-Eduardo',
      );
      ConnectionController? restartedClient;

      try {
        final port = await _pickFreeLoopbackPort();
        await hostEnv.controller.startHost(port);
        final discovered = DiscoveredHost(
          'host-1',
          'PC-Oficina',
          '127.0.0.1',
          port,
          const ['content50', 'events'],
        );

        // Step 1: Android taps discovered host -> starts 6-digit SAS verification.
        final pairFuture = clientEnv.controller.connectToDiscovered(discovered);
        await _waitFor(
          () =>
              hostEnv.controller.pendingPairRequest != null &&
              clientEnv.controller.pendingClientPairing != null,
        );
        final hostCode =
            hostEnv.controller.pendingPairRequest!.verificationCode;
        final clientCode =
            clientEnv.controller.pendingClientPairing!.verificationCode;
        expect(hostCode, matches(RegExp(r'^\d{3} \d{3}$')));
        expect(clientCode, equals(hostCode));

        // Step 2: Windows confirms -> both peers connect and persist trust.
        await hostEnv.controller.decidePairRequest(true);
        await pairFuture;
        await _waitFor(
          () =>
              clientEnv.controller.connected &&
              hostEnv.controller.peerConnected,
        );
        expect(hostEnv.controller.trustedDevices, hasLength(1));
        expect(
          hostEnv.controller.trustedDevices.single.deviceName,
          'Telefono-Eduardo',
        );
        expect(clientEnv.controller.trustedHosts, hasLength(1));
        expect(clientEnv.controller.trustedHosts.single.hostName, 'PC-Oficina');
        expect(clientEnv.controller.matchedTrustedHost(discovered), isNotNull);

        // Step 3: Simulate Android app kill & restart (Windows still holds old session).
        await clientEnv.controller.close();
        clientEnv.controller.dispose();
        final restartedEnv = await _openController(
          root: clientDir,
          isWindows: false,
          name: 'Telefono-Eduardo',
        );
        restartedClient = restartedEnv.controller;
        expect(restartedClient.trustedHosts, hasLength(1));

        // Step 4: 1-tap reconnect on discovered host succeeds WITHOUT code or QR,
        // replacing its own orphaned session cleanly.
        await restartedClient.connectToDiscovered(discovered);
        await _waitFor(
          () => restartedClient!.connected && hostEnv.controller.peerConnected,
        );
        expect(hostEnv.controller.pendingPairRequest, isNull);
        expect(restartedClient.pendingClientPairing, isNull);
      } finally {
        if (restartedClient != null) {
          await restartedClient.close();
          restartedClient.dispose();
        } else {
          await clientEnv.controller.close();
          clientEnv.controller.dispose();
        }
        await hostEnv.controller.close();
        hostEnv.controller.dispose();
        await DatabaseWorker.closePath(hostEnv.dbPath);
        await DatabaseWorker.closePath(clientEnv.dbPath);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test(
    'Interactive pairing handles host rejection and client cancellation',
    () async {
      await HttpOverrides.runWithHttpOverrides(() async {
        final root = await Directory.systemTemp.createTemp(
          'localdrop-sas-rej-',
        );
        final hostDir = await Directory('${root.path}/host').create();
        final clientDir = await Directory('${root.path}/client').create();
        final fixture = generateSelfSignedLoopbackFixture();
        _mockWindowsPairing(fixture);
        _mockSecureStorage();

        final hostEnv = await _openController(
          root: hostDir,
          isWindows: true,
          name: 'PC-Host',
        );
        final clientEnv = await _openController(
          root: clientDir,
          isWindows: false,
          name: 'Android-Client',
        );

        try {
          final port = await _pickFreeLoopbackPort();
          await hostEnv.controller.startHost(port);
          final discovered = DiscoveredHost(
            'host-2',
            'PC-Host',
            '127.0.0.1',
            port,
            const ['content50', 'events'],
          );

          // Rejection path
          final rejectedFuture = clientEnv.controller.connectToDiscovered(
            discovered,
          );
          final rejectionCheck = expectLater(
            rejectedFuture,
            throwsA(
              isA<AppFailure>().having((e) => e.code, 'code', 'pair_rejected'),
            ),
          );
          await _waitFor(() => hostEnv.controller.pendingPairRequest != null);
          await hostEnv.controller.decidePairRequest(false);
          await rejectionCheck;
          expect(hostEnv.controller.trustedDevices, isEmpty);
          expect(clientEnv.controller.trustedHosts, isEmpty);

          // Cancellation path
          final cancelFuture = clientEnv.controller.connectToDiscovered(
            discovered,
          );
          await _waitFor(
            () =>
                hostEnv.controller.pendingPairRequest != null &&
                clientEnv.controller.pendingClientPairing != null,
          );
          await clientEnv.controller.cancelInteractivePairing();
          await cancelFuture;
          await _waitFor(() => hostEnv.controller.pendingPairRequest == null);
          expect(clientEnv.controller.paired, isFalse);
        } finally {
          await clientEnv.controller.close();
          clientEnv.controller.dispose();
          await hostEnv.controller.close();
          hostEnv.controller.dispose();
          await DatabaseWorker.closePath(hostEnv.dbPath);
          await DatabaseWorker.closePath(clientEnv.dbPath);
          await root.delete(recursive: true);
        }
      }, _RealLoopbackHttp());
    },
  );

  test('Windows forgetTrustedDevice revokes active session, rejects trusted reconnect (401), and cert rotation blocks token transmission', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-revoke-');
      final hostDir = await Directory('${root.path}/host').create();
      final clientDir = await Directory('${root.path}/client').create();
      final fixture1 = generateSelfSignedLoopbackFixture();
      _mockWindowsPairing(fixture1);
      _mockSecureStorage();

      final hostEnv = await _openController(
        root: hostDir,
        isWindows: true,
        name: 'PC-Revoke',
      );
      final clientEnv = await _openController(
        root: clientDir,
        isWindows: false,
        name: 'Phone-Revoke',
      );
      HttpServer? rogueServer;

      try {
        final port = await _pickFreeLoopbackPort();
        await hostEnv.controller.startHost(port);
        final discovered = DiscoveredHost(
          'host-3',
          'PC-Revoke',
          '127.0.0.1',
          port,
          const ['content50', 'events'],
        );

        // Pair and remember via SAS.
        final pairFuture = clientEnv.controller.connectToDiscovered(discovered);
        await _waitFor(() => hostEnv.controller.pendingPairRequest != null);
        await hostEnv.controller.decidePairRequest(true);
        await pairFuture;
        await _waitFor(
          () =>
              clientEnv.controller.connected &&
              hostEnv.controller.peerConnected,
        );
        final savedHost = clientEnv.controller.trustedHosts.single;
        final savedDeviceId = hostEnv.controller.trustedDevices.single.deviceId;

        // Revoke on Windows -> invalidates active session immediately.
        await hostEnv.controller.forgetTrustedDevice(savedDeviceId);
        expect(hostEnv.controller.trustedDevices, isEmpty);
        expect(hostEnv.controller.peerConnected, isFalse);
        clientEnv.controller.disconnect();

        // Direct trusted reconnect must fail with 401 unauthorized.
        await expectLater(
          clientEnv.controller.connectTrustedHost(savedHost),
          throwsA(isA<ProtocolError>().having((e) => e.status, 'status', 401)),
        );

        // Stop legitimate host and start a rogue HTTPS server with a DIFFERENT cert.
        await hostEnv.controller.stopHost();
        final fixture2 = generateSelfSignedLoopbackFixture();
        final rogueContext = SecurityContext()
          ..useCertificateChainBytes(fixture2.certificatePem)
          ..usePrivateKeyBytes(fixture2.privateKeyPem);
        rogueServer = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          port,
          rogueContext,
        );
        var rogueHttpRequests = 0;
        rogueServer.listen((req) async {
          rogueHttpRequests++;
          req.response.statusCode = 200;
          await req.response.close();
        });

        // Client MUST abort during TLS pinning BEFORE sending deviceToken!
        await expectLater(
          clientEnv.controller.connectTrustedHost(savedHost),
          throwsA(isA<HandshakeException>()),
        );
        expect(rogueHttpRequests, 0);

        // Restart legitimate host and verify tapping discovered host after
        // Windows revocation clears stale trust and starts a fresh 6-digit SAS code.
        await rogueServer.close(force: true);
        rogueServer = null;
        await hostEnv.controller.startHost(port);
        final rePairFuture = clientEnv.controller.connectToDiscovered(
          discovered,
        );
        await _waitFor(
          () =>
              hostEnv.controller.pendingPairRequest != null &&
              clientEnv.controller.pendingClientPairing != null,
        );
        expect(
          clientEnv.controller.pendingClientPairing!.verificationCode,
          equals(hostEnv.controller.pendingPairRequest!.verificationCode),
        );
        await clientEnv.controller.cancelInteractivePairing();
        await rePairFuture;
        await _waitFor(() => hostEnv.controller.pendingPairRequest == null);
      } finally {
        await rogueServer?.close(force: true);
        await clientEnv.controller.close();
        clientEnv.controller.dispose();
        await hostEnv.controller.close();
        hostEnv.controller.dispose();
        await DatabaseWorker.closePath(hostEnv.dbPath);
        await DatabaseWorker.closePath(clientEnv.dbPath);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('QR pairing with v2 also remembers trusted host for future 1-tap reconnects', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-qr-trust-');
      final hostDir = await Directory('${root.path}/host').create();
      final clientDir = await Directory('${root.path}/client').create();
      final fixture = generateSelfSignedLoopbackFixture();
      _mockWindowsPairing(fixture);
      _mockSecureStorage();

      final hostEnv = await _openController(
        root: hostDir,
        isWindows: true,
        name: 'PC-QR',
      );
      final clientEnv = await _openController(
        root: clientDir,
        isWindows: false,
        name: 'Phone-QR',
      );

      try {
        final port = await _pickFreeLoopbackPort();
        await hostEnv.controller.startHost(port);
        clientEnv.controller.trustedCertificate = fixture.certificatePem;
        clientEnv.controller.fingerprintConfirmed = true;
        await clientEnv.controller.connect(
          '127.0.0.1',
          port,
          hostEnv.controller.token!,
        );
        await _waitFor(
          () =>
              clientEnv.controller.connected &&
              hostEnv.controller.peerConnected,
        );
        await _waitFor(() => hostEnv.controller.trustedDevices.isNotEmpty);
        expect(clientEnv.controller.trustedHosts, hasLength(1));

        // Disconnect and reconnect 1-tap via remembered host without QR.
        clientEnv.controller.disconnect();
        await clientEnv.controller.connectTrustedHost(
          clientEnv.controller.trustedHosts.single,
        );
        await _waitFor(
          () =>
              clientEnv.controller.connected &&
              hostEnv.controller.peerConnected,
        );
      } finally {
        await clientEnv.controller.close();
        clientEnv.controller.dispose();
        await hostEnv.controller.close();
        hostEnv.controller.dispose();
        await DatabaseWorker.closePath(hostEnv.dbPath);
        await DatabaseWorker.closePath(clientEnv.dbPath);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('cancelConnection immediately unlocks connecting state and aborts pending handshake', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-cancel-');
      final clientDir = await Directory('${root.path}/client').create();
      final stalledServer = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      final accepted = <Socket>[];
      stalledServer.listen(accepted.add);
      final clientEnv = await _openController(
        root: clientDir,
        isWindows: false,
        name: 'Phone-Cancel',
      );
      try {
        final attempt = clientEnv.controller.startInteractivePairing(
          '127.0.0.1',
          stalledServer.port,
          fallbackName: 'PC-Lenta',
        );
        await _waitFor(() => clientEnv.controller.connecting);
        await clientEnv.controller.cancelConnection();
        expect(clientEnv.controller.connecting, isFalse);
        expect(clientEnv.controller.pendingClientPairing, isNull);
        expect(clientEnv.controller.status, 'Conexión cancelada');
        await attempt;
        expect(clientEnv.controller.connecting, isFalse);
      } finally {
        for (final s in accepted) {
          s.destroy();
        }
        await stalledServer.close();
        await clientEnv.controller.close();
        clientEnv.controller.dispose();
        await DatabaseWorker.closePath(clientEnv.dbPath);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });
}

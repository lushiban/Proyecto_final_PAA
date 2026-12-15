// L-AC-02 / L-AC-03: real loopback HTTPS negatives against LiteHost.
//
// The TLS identities are minted on every run by `support/tls_fixtures.dart`
// in pure Dart: two unrelated self-signed certificates (the one the host
// uses and a distinct "unexpected" one) plus their keys, written into an
// isolated temporary directory and deleted afterwards. Nothing is read from
// `.test_fixtures/`, no certificate is committed and no OpenSSL binary is
// required, so the negatives below run identically on Windows and Ubuntu CI.
// Fixture generation failures surface as test failures, never as skips.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/pairing_code.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_client.dart';
import 'package:local_drop/infrastructure/lite_host.dart';

import 'support/tls_fixtures.dart';

Future<HttpClientResponse> _request(
  HttpClient client,
  String method,
  int port,
  String path, {
  required String token,
  List<int>? body,
}) async {
  final request = await client.openUrl(
    method,
    Uri.parse('https://127.0.0.1:$port$path'),
  );
  request.followRedirects = false;
  request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
  if (body != null) {
    request.contentLength = body.length;
    request.add(body);
  }
  final response = await request.close();
  await response.drain<void>();
  return response;
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

Future<void> _waitFor(bool Function() predicate) async {
  final deadline = DateTime.now().add(const Duration(seconds: 8));
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      throw TimeoutException('State wait failed');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  // Host identity and an unrelated second identity, minted per run.
  final hostFixture = generateSelfSignedLoopbackFixture(
    commonName: 'LocalDrop Test Host',
  );
  final otherFixture = generateSelfSignedLoopbackFixture(
    commonName: 'LocalDrop Test Unexpected',
  );
  if (hostFixture.certificatePem.length == otherFixture.certificatePem.length &&
      _sameBytes(hostFixture.certificatePem, otherFixture.certificatePem)) {
    throw StateError('the two generated TLS identities must be unrelated');
  }

  late Directory fixtureDir;
  late String hostCertPath;
  late String hostKeyPath;

  late Directory root;
  late Directory winDir;
  late Directory androidDir;
  late LocalFileStore winStore;
  late LocalFileStore androidStore;
  late HistoryStore winDb;
  late HistoryStore androidDb;
  LiteHost? host;
  LiteClient? client;
  HttpClient? direct;
  final created = <PreparedFile>[];

  setUpAll(() {
    fixtureDir = Directory.systemTemp.createTempSync('ld-ac02-fixtures-');
    final hostPaths = hostFixture.writeTo(fixtureDir);
    hostCertPath = hostPaths.certificatePath;
    hostKeyPath = hostPaths.keyPath;
  });

  tearDownAll(() {
    if (fixtureDir.existsSync()) fixtureDir.deleteSync(recursive: true);
  });

  Future<PreparedFile> source(String name, List<int> bytes) async {
    final prepared = await winStore.prepareSource(
      name,
      Stream<List<int>>.value(bytes),
    );
    created.add(prepared);
    return prepared;
  }

  HttpClient rawClient(SecurityContext context) {
    final http = HttpClient(context: context);
    http.findProxy = (_) => 'DIRECT';
    http.connectionTimeout = const Duration(seconds: 5);
    return http;
  }

  SecurityContext trustedHostContext() =>
      SecurityContext(withTrustedRoots: false)
        ..setTrustedCertificatesBytes(hostFixture.certificatePem);

  SecurityContext untrustedContext() =>
      SecurityContext(withTrustedRoots: false)
        ..setTrustedCertificatesBytes(otherFixture.certificatePem);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('ld-ac02-test-');
    winDir = Directory('${root.path}/win')..createSync();
    androidDir = Directory('${root.path}/android')..createSync();
    winStore = LocalFileStore(winDir);
    androidStore = LocalFileStore(androidDir);
    winDb = HistoryStore('${winDir.path}/history.db');
    androidDb = HistoryStore('${androidDir.path}/history.db');
    await winDb.initialize();
    await androidDb.initialize();
  });

  tearDown(() async {
    client?.close();
    client = null;
    direct?.close(force: true);
    direct = null;
    await host?.stop();
    host = null;
    for (final prepared in created) {
      await prepared.dispose();
    }
    created.clear();
    if (root.existsSync()) await root.delete(recursive: true);
  });

  Future<LiteHost> startHost() async {
    final running = LiteHost(winStore, winDb);
    await running.start(
      address: InternetAddress.loopbackIPv4,
      port: 0,
      certificatePath: hostCertPath,
      keyPath: hostKeyPath,
    );
    host = running;
    return running;
  }

  group('L-AC-02: token', () {
    test(
      'F0 lost download receipt releases the host after sixty seconds',
      () async {
        var now = DateTime.utc(2026, 12, 14);
        final running = LiteHost(winStore, winDb, now: () => now);
        host = running;
        await running.start(
          address: InternetAddress.loopbackIPv4,
          port: 0,
          certificatePath: hostCertPath,
          keyPath: hostKeyPath,
        );
        await running.offerDownload(await source('receipt.bin', [1, 2, 3]));
        final id = running.coordinator.id!;
        direct = rawClient(trustedHostContext());
        await _request(
          direct!,
          'POST',
          running.port!,
          '/lite/v1/transfers/$id/decision',
          token: running.token!,
          body: utf8.encode('{"accept":true}'),
        );
        await _request(
          direct!,
          'GET',
          running.port!,
          '/lite/v1/transfers/$id/content',
          token: running.token!,
        );
        await _waitFor(
          () => running.coordinator.state == TransferState.verifying,
        );
        now = now.add(const Duration(seconds: 61));
        await _request(
          direct!,
          'GET',
          running.port!,
          '/lite/v1/session',
          token: running.token!,
        );
        expect(running.coordinator.busy, isFalse);
        expect(running.coordinator.state, TransferState.unconfirmed);
        expect((await winDb.recent()).single.status, 'unconfirmed');
        await running.offerDownload(await source('next.bin', [4]));
        expect(running.coordinator.state, TransferState.pending);
      },
    );

    test('F0 v1 expiry during upload rejects publication and clears client activity', () async {
      var now = DateTime.utc(2026, 12, 14);
      final running = LiteHost(winStore, winDb, now: () => now);
      host = running;
      await running.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: hostCertPath,
        keyPath: hostKeyPath,
      );
      final prepared = await source('expire.bin', [1, 2, 3]);
      client = LiteClient(
        host: '127.0.0.1',
        port: running.port!,
        trustedCertificate: hostFixture.certificatePem,
        token: running.token!,
        files: androidStore,
        history: androidDb,
      );
      final sending = client!.send(prepared, (_, _) {
        now = now.add(const Duration(minutes: 11));
      });
      final failed = expectLater(sending, throwsA(isA<StateError>()));
      await _waitFor(() => running.coordinator.state == TransferState.pending);
      running.acceptCurrent();
      await failed;
      expect(await winDb.recent(), isEmpty);
      expect(await Directory('${winDir.path}/received').exists(), isFalse);
      expect(client!.activeId, isNull);
      expect((await androidDb.recent()).single.status, 'unconfirmed');
    });

    test(
      'F0 stop while awaiting consent terminates the client operation',
      () async {
        final running = await startHost();
        client = LiteClient(
          host: '127.0.0.1',
          port: running.port!,
          trustedCertificate: hostFixture.certificatePem,
          token: running.token!,
          files: androidStore,
          history: androidDb,
        );
        final sending = client!.send(await source('stop.bin', [1]), (_, _) {});
        final failed = expectLater(sending, throwsA(anything));
        await _waitFor(
          () => running.coordinator.state == TransferState.pending,
        );
        await running.stop();
        await failed.timeout(const Duration(seconds: 8));
        expect(running.coordinator.state, TransferState.interrupted);
        expect(client!.activeId, isNull);
        expect(await winDb.recent(), isEmpty);
      },
    );

    test('F0 cancellation before consent never publishes content', () async {
      final running = await startHost();
      client = LiteClient(
        host: '127.0.0.1',
        port: running.port!,
        trustedCertificate: hostFixture.certificatePem,
        token: running.token!,
        files: androidStore,
        history: androidDb,
      );
      final sending = client!.send(await source('cancel.bin', [1]), (_, _) {});
      final failed = expectLater(sending, throwsA(isA<StateError>()));
      await _waitFor(() => running.coordinator.state == TransferState.pending);
      await client!.cancel(running.coordinator.id!);
      await failed;
      expect(running.coordinator.state, TransferState.cancelled);
      expect(client!.activeId, isNull);
      expect(await winDb.recent(), isEmpty);
    });

    test('F0 small file downloads over real HTTPS with confirmation', () async {
      final running = await startHost();
      await running.offerDownload(await source('download.bin', [8, 9, 10]));
      client = LiteClient(
        host: '127.0.0.1',
        port: running.port!,
        trustedCertificate: hostFixture.certificatePem,
        token: running.token!,
        files: androidStore,
        history: androidDb,
      );
      final saved = await client!.download(
        (await client!.current())!,
        (_, _) {},
      );
      expect(await saved.readAsBytes(), [8, 9, 10]);
      expect((await winDb.recent()).single.status, 'completed');
      expect((await androidDb.recent()).single.localPath, saved.path);
    });

    test(
      'incorrect token is rejected and no sensitive request succeeds',
      () async {
        final running = await startHost();
        direct = rawClient(trustedHostContext());
        final denied = await _request(
          direct!,
          'GET',
          running.port!,
          '/lite/v1/session',
          token: 'wrong-token',
        );
        expect(denied.statusCode, HttpStatus.unauthorized);

        // A well-formed upload offer with a wrong token must not create state.
        final offer = await _request(
          direct!,
          'POST',
          running.port!,
          '/lite/v1/transfers',
          token: 'wrong-token',
          body: utf8.encode(
            jsonEncode({'name': 'x.bin', 'size': 0, 'sha256': '0' * 64}),
          ),
        );
        expect(offer.statusCode, HttpStatus.unauthorized);
        expect(running.coordinator.id, isNull);

        final ok = await _request(
          direct!,
          'GET',
          running.port!,
          '/lite/v1/session',
          token: running.token!,
        );
        expect(ok.statusCode, HttpStatus.ok);
      },
    );

    test('restart invalidates the previous token', () async {
      final running = await startHost();
      final oldToken = running.token!;
      expect(oldToken, hasLength(64));
      await running.stop(); // discard _token and close the socket
      await startHost();
      expect(host!.token, isNot(oldToken));
      direct = rawClient(trustedHostContext());
      final stale = await _request(
        direct!,
        'GET',
        host!.port!,
        '/lite/v1/session',
        token: oldToken,
      );
      expect(stale.statusCode, HttpStatus.unauthorized);

      final current = await _request(
        direct!,
        'GET',
        host!.port!,
        '/lite/v1/session',
        token: host!.token!,
      );
      expect(current.statusCode, HttpStatus.ok);
    });

    test('token expires after ten minutes without restarting host', () async {
      var now = DateTime.utc(2026, 1, 1);
      final running = LiteHost(winStore, winDb, now: () => now);
      await running.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: hostCertPath,
        keyPath: hostKeyPath,
      );
      host = running;
      direct = rawClient(trustedHostContext());
      final token = running.token!;
      now = now.add(const Duration(minutes: 10) - Duration(microseconds: 1));
      final valid = await _request(
        direct!,
        'GET',
        running.port!,
        '/lite/v1/session',
        token: token,
      );
      expect(valid.statusCode, HttpStatus.ok);
      now = now.add(const Duration(microseconds: 1));
      final expired = await _request(
        direct!,
        'GET',
        running.port!,
        '/lite/v1/session',
        token: token,
      );
      expect(expired.statusCode, HttpStatus.unauthorized);
    });
  });

  group('L-AC-02: TLS peer identity', () {
    test(
      'a valid TLS connection with the wrong QR pin sends no HTTP request',
      () async {
        final server = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          SecurityContext()
            ..useCertificateChain(hostCertPath)
            ..usePrivateKey(hostKeyPath),
        );
        var requests = 0;
        server.listen((request) async {
          requests++;
          request.response.write('{"version":1}');
          await request.response.close();
        });
        LiteClient probe(List<int> certificatePem) => LiteClient(
          host: '127.0.0.1',
          port: server.port,
          trustedCertificate: hostFixture.certificatePem,
          pinnedCertificateDer: publicCertificateDer(certificatePem),
          token: 'ab' * 32,
          files: androidStore,
          history: androidDb,
        );
        final wrong = probe(otherFixture.certificatePem);
        final right = probe(hostFixture.certificatePem);
        try {
          await expectLater(
            wrong.checkSession(),
            throwsA(isA<HandshakeException>()),
          );
          expect(requests, 0);
          await right.checkSession();
          expect(requests, 1);
        } finally {
          wrong.close();
          right.close();
          await server.close(force: true);
        }
      },
    );

    test('client rejects a certificate it was not configured with', () async {
      final running = await startHost();
      final probe = LiteClient(
        host: '127.0.0.1',
        port: running.port!,
        trustedCertificate: otherFixture.certificatePem,
        token: running.token!,
        files: androidStore,
        history: androidDb,
      );
      try {
        await expectLater(
          probe.checkSession(),
          throwsA(isA<HandshakeException>()),
        );
      } finally {
        probe.close();
      }
      expect(running.coordinator.id, isNull);
    });

    test('raw HttpClient trusting another cert fails the handshake', () async {
      final running = await startHost();
      direct = rawClient(untrustedContext());
      await expectLater(
        _request(
          direct!,
          'GET',
          running.port!,
          '/lite/v1/session',
          token: running.token!,
        ),
        throwsA(isA<HandshakeException>()),
      );
    });
  });

  group('L-AC-03: content before consent', () {
    test(
      'a network change blocks new pairing and preserves the admitted upload',
      () async {
        final running = await startHost();
        final prepared = await source('before-change.bin', [5, 6, 7]);
        client = LiteClient(
          host: '127.0.0.1',
          port: running.port!,
          trustedCertificate: hostFixture.certificatePem,
          token: running.token!,
          files: androidStore,
          history: androidDb,
        );
        final sending = client!.send(prepared, (_, _) {});
        await _waitFor(
          () => running.coordinator.state == TransferState.pending,
        );
        running.suspendPairing();
        expect(running.running, isTrue);
        expect(running.coordinator.state, TransferState.pending);
        direct = rawClient(trustedHostContext());
        final stale = await _request(
          direct!,
          'GET',
          running.port!,
          '/lite/v1/session',
          token: running.token!,
        );
        expect(stale.statusCode, HttpStatus.serviceUnavailable);
        final newOffer = await _request(
          direct!,
          'POST',
          running.port!,
          '/lite/v1/transfers',
          token: running.token!,
          body: utf8.encode(
            '{"name":"new.bin","size":0,"sha256":"${'0' * 64}"}',
          ),
        );
        expect(newOffer.statusCode, HttpStatus.serviceUnavailable);
        running.acceptCurrent();
        await sending;
        final record = (await winDb.recent()).single;
        expect(record.status, 'completed');
        expect(await File(record.localPath!).readAsBytes(), [5, 6, 7]);
      },
    );

    test(
      'upload content before decision is refused and file kept intact',
      () async {
        final running = await startHost();
        final prepared = await source('pending.bin', [1, 2, 3]);
        client = LiteClient(
          host: '127.0.0.1',
          port: running.port!,
          trustedCertificate: hostFixture.certificatePem,
          token: running.token!,
          files: androidStore,
          history: androidDb,
        );
        final sending = client!.send(prepared, (_, _) {});
        await _waitFor(
          () => running.coordinator.state == TransferState.pending,
        );
        final id = running.coordinator.id;

        direct = rawClient(trustedHostContext());
        final premature = await _request(
          direct!,
          'PUT',
          running.port!,
          '/lite/v1/transfers/$id/content',
          token: running.token!,
          body: [7, 8, 9],
        );
        expect(premature.statusCode, HttpStatus.conflict);
        expect(running.coordinator.state, TransferState.pending);
        expect(await winDb.recent(), isEmpty);
        expect(await Directory('${winDir.path}/received').exists(), isFalse);

        // After explicit consent the exact offered file is published.
        running.acceptCurrent();
        await sending;
        final rows = await winDb.recent();
        expect(rows, hasLength(1));
        expect(rows.single.status, 'completed');
        expect(await File(rows.single.localPath!).readAsBytes(), [1, 2, 3]);
      },
    );

    test('download content before decision is refused', () async {
      final running = await startHost();
      await running.offerDownload(await source('pending-dl.bin', [4, 5]));
      final id = running.coordinator.id;
      direct = rawClient(trustedHostContext());
      final premature = await _request(
        direct!,
        'GET',
        running.port!,
        '/lite/v1/transfers/$id/content',
        token: running.token!,
      );
      expect(premature.statusCode, HttpStatus.conflict);
      expect(running.coordinator.state, TransferState.pending);
      expect(await winDb.recent(), isEmpty);
    });

    test('rejected offer cannot then be downloaded', () async {
      final running = await startHost();
      await running.offerDownload(await source('rejected.bin', [4, 5]));
      final id = running.coordinator.id;
      direct = rawClient(trustedHostContext());
      final reject = await _request(
        direct!,
        'POST',
        running.port!,
        '/lite/v1/transfers/$id/decision',
        token: running.token!,
        body: utf8.encode(jsonEncode({'accept': false})),
      );
      expect(reject.statusCode, HttpStatus.noContent);
      final content = await _request(
        direct!,
        'GET',
        running.port!,
        '/lite/v1/transfers/$id/content',
        token: running.token!,
      );
      expect(content.statusCode, HttpStatus.conflict);
      expect(await winDb.recent(), isEmpty);
    });
  });
}

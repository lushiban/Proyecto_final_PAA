import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_host.dart';
import 'package:local_drop/infrastructure/v2_client.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:crypto/crypto.dart';

import 'dart:async';

import 'support/tls_fixtures.dart';

class FailingHistory extends HistoryStore {
  FailingHistory(super.path);
  bool fail = false;
  @override
  Future<void> upsert(TransferRecord record) {
    if (fail) throw const FileSystemException('injected write failure');
    return super.upsert(record);
  }
}

void main() {
  late Directory root;
  late LiteHost host;
  late HttpClient http;
  late DateTime now;
  final fixture = generateSelfSignedLoopbackFixture();
  setUp(() async {
    now = DateTime.utc(2026, 12, 15);
    root = await Directory.systemTemp.createTemp('localdrop-v2-contract-');
    final identity = fixture.writeTo(root);
    final history = HistoryStore('${root.path}/history.db');
    await history.initialize();
    host = LiteHost(LocalFileStore(root), history, now: () => now);
    await host.start(
      address: InternetAddress.loopbackIPv4,
      port: 0,
      certificatePath: identity.certificatePath,
      keyPath: identity.keyPath,
    );
    http = HttpClient(
      context: SecurityContext(withTrustedRoots: false)
        ..setTrustedCertificatesBytes(fixture.certificatePem),
    );
    http.findProxy = (_) => 'DIRECT';
  });
  tearDown(() async {
    http.close(force: true);
    await host.stop();
    await root.delete(recursive: true);
  });

  Future<(int, Map<String, dynamic>)> request(
    String method,
    String path,
    String token, [
    Map<String, Object?>? body,
  ]) async {
    final req = await http.openUrl(
      method,
      Uri.parse('https://127.0.0.1:${host.port}/localdrop/v2$path'),
    );
    req.followRedirects = false;
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    if (body != null) {
      final bytes = utf8.encode(jsonEncode(body));
      req.contentLength = bytes.length;
      req.add(bytes);
    }
    final res = await req.close();
    final text = await utf8.decoder.bind(res).join();
    return (
      res.statusCode,
      text.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(text) as Map<String, dynamic>,
    );
  }

  Future<String> pair() async {
    final response = await request('POST', '/sessions', host.token!, {
      'deviceName': 'Test Android',
      'version': 2,
    });
    expect(response.$1, 201);
    expect(response.$2['token'], matches(RegExp(r'^[0-9a-f]{64}$')));
    return response.$2['token'] as String;
  }

  test(
    'F2 QR is consumed atomically and the session outlives the QR',
    () async {
      final qr = host.token!;
      final results = await Future.wait(
        List.generate(
          2,
          (_) => request('POST', '/sessions', qr, {
            'deviceName': 'Test',
            'version': 2,
          }),
        ),
      );
      expect(results.map((r) => r.$1).toList()..sort(), [201, 401]);
      final session =
          results.firstWhere((r) => r.$1 == 201).$2['token'] as String;
      now = now.add(const Duration(minutes: 11));
      expect((await request('GET', '/state', session)).$1, 200);
      expect(
        (await request('POST', '/sessions', qr, {
          'deviceName': 'Test',
          'version': 2,
        })).$1,
        401,
      );
    },
  );
  test(
    'F2 polling does not extend idle expiry and restart rejects sessions',
    () async {
      final token = await pair();
      now = now.add(const Duration(minutes: 29));
      expect((await request('GET', '/state', token)).$1, 200);
      now = now.add(const Duration(minutes: 1));
      expect((await request('GET', '/state', token)).$1, 401);
    },
  );
  test(
    'F2 request body and version are validated before issuing a session',
    () async {
      expect(
        (await request('POST', '/sessions', host.token!, {
          'deviceName': 'Test',
          'version': 99,
        })).$1,
        426,
      );
      final token = await pair();
      expect((await request('GET', '/state', token)).$2['version'], 2);
      expect((await request('GET', '/state', 'bad-token')).$1, 401);
    },
  );

  test(
    'F2 pinned HTTPS/WSS delivers automatic offers and both file directions',
    () async {
      final clientRoot = await Directory('${root.path}/client').create();
      final history = HistoryStore('${clientRoot.path}/history.db');
      await history.initialize();
      final client = V2Client(
        host: '127.0.0.1',
        port: host.port!,
        trustedCertificate: fixture.certificatePem,
        token: host.token!,
        files: LocalFileStore(clientRoot),
        history: history,
        deviceName: 'Test Android',
      );
      try {
        await client.checkSession();
        expect(client.events!.connected, isTrue);
        await host.v2!.offerDownload(
          await host.files.prepareSource('offer.bin', Stream.value([2, 4, 6])),
        );
        final deadline = DateTime.now().add(const Duration(seconds: 5));
        while (client.offeredDownload == null) {
          if (DateTime.now().isAfter(deadline)) {
            throw TimeoutException('automatic offer');
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        final received = await client.download(
          client.offeredDownload!,
          (_, _) {},
        );
        expect(await received.readAsBytes(), [2, 4, 6]);
        expect((await history.recent()).single.status, 'completed');
        expect(host.v2!.current!.state, TransferState.completed);
        final prepared = await client.files.prepareSource(
          'upload.bin',
          Stream.value([1, 3, 5]),
        );
        try {
          final sending = client.send(prepared, (_, _) {});
          while (host.v2!.current!.direction !=
              TransferDirection.androidToWindows) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            if (DateTime.now().isAfter(deadline)) {
              throw TimeoutException('upload offer');
            }
          }
          expect(host.v2!.current!.state, TransferState.pending);
          await host.v2!.decideUpload(true);
          await sending;
          expect(host.v2!.current!.localSaved, isTrue);
          expect(await File(host.v2!.current!.localPath!).readAsBytes(), [
            1,
            3,
            5,
          ]);
          expect((await history.recent()).length, 2);
        } finally {
          await prepared.dispose();
        }
      } finally {
        client.close();
      }
    },
  );

  test('F2 lost receipt frees slot and late duplicate receipts update one history row', () async {
    final token = await pair();
    final bytes = [1, 2, 3];
    final hash = sha256.convert(bytes).toString();
    await host.v2!.offerDownload(
      await host.files.prepareSource('late.bin', Stream.value(bytes)),
    );
    final id = host.v2!.current!.id;
    Future<int> post(
      String action,
      Map<String, Object?> body,
      String key,
    ) async {
      final req = await http.postUrl(
        Uri.parse(
          'https://127.0.0.1:${host.port}/localdrop/v2/transfers/$id/$action',
        ),
      );
      req.headers.set('Authorization', 'Bearer $token');
      req.headers.set('Idempotency-Key', key);
      final content = utf8.encode(jsonEncode(body));
      req.contentLength = content.length;
      req.add(content);
      final response = await req.close();
      await response.drain<void>();
      return response.statusCode;
    }

    expect(await post('decision', {'accept': true}, 'decision_123456789'), 200);
    final req = await http.getUrl(
      Uri.parse(
        'https://127.0.0.1:${host.port}/localdrop/v2/transfers/$id/content',
      ),
    );
    req.headers.set('Authorization', 'Bearer $token');
    final response = await req.close();
    final saved = await response.fold<List<int>>([], (a, b) => a..addAll(b));
    expect(saved, bytes);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    now = now.add(const Duration(seconds: 61));
    await host.v2!.sweep();
    expect(host.v2!.busy, isFalse);
    expect((await host.history.recent()).single.status, 'confirmationPending');
    expect(
      await post('receipt', {
        'status': 'saved',
        'sha256': hash,
      }, 'receipt_123456789'),
      200,
    );
    expect(
      await post('receipt', {
        'status': 'saved',
        'sha256': hash,
      }, 'receipt_123456789'),
      200,
    );
    expect(
      await post('receipt', {
        'status': 'saved',
        'sha256': hash,
      }, 'receipt_987654321'),
      200,
    );
    expect((await host.history.recent()).single.status, 'completed');
    expect(
      await post('receipt', {
        'status': 'saved',
        'sha256': '0' * 64,
      }, 'receipt_123456789'),
      409,
    );
  });

  test(
    'F2 WSS authenticates before upgrade and bounds unacknowledged events',
    () async {
      final token = await pair();
      final url = 'wss://127.0.0.1:${host.port}/localdrop/v2/events';
      await expectLater(
        WebSocket.connect(
          url,
          customClient: http,
          headers: {'Authorization': 'Bearer ${'c' * 64}'},
        ),
        throwsA(isA<WebSocketException>()),
      );
      final socket = await WebSocket.connect(
        url,
        customClient: http,
        headers: {'Authorization': 'Bearer $token'},
        compression: CompressionOptions.compressionOff,
      );
      final done = Completer<void>();
      socket.listen((_) {}, onDone: () => done.complete());
      for (var i = 0; i < 101; i++) {
        host.v2!.events.publish('state', transferId: 'test', revision: i);
      }
      await done.future.timeout(const Duration(seconds: 5));
      expect(socket.closeCode, 4008);
      expect((await request('GET', '/state', token)).$1, 200);
    },
  );

  test('F2 event reconnect retrieves a missed offer over HTTPS', () async {
    final clientRoot = await Directory('${root.path}/client-reconnect')
        .create();
    final history = HistoryStore('${clientRoot.path}/history.db');
    await history.initialize();
    final client = V2Client(
      host: '127.0.0.1',
      port: host.port!,
      trustedCertificate: fixture.certificatePem,
      token: host.token!,
      files: LocalFileStore(clientRoot),
      history: history,
      deviceName: 'Reconnect',
    );
    try {
      await client.checkSession();
      await host.v2!.events.disconnect();
      await host.v2!.offerDownload(
        await host.files.prepareSource('missed.bin', Stream.value([7])),
      );
      final deadline = DateTime.now().add(const Duration(seconds: 8));
      while (client.offeredDownload?.metadata.name != 'missed.bin' ||
          !client.events!.connected) {
        if (DateTime.now().isAfter(deadline)) {
          throw TimeoutException('reconnect snapshot');
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(client.offeredDownload!.state, TransferState.pending);
    } finally {
      client.close();
    }
  });

  test('F2 restart invalidates the previous session', () async {
    final token = await pair();
    await host.stop();
    final identity = fixture.writeTo(root);
    await host.start(
      address: InternetAddress.loopbackIPv4,
      port: 0,
      certificatePath: identity.certificatePath,
      keyPath: identity.keyPath,
    );
    expect((await request('GET', '/state', token)).$1, 401);
  });

  test(
    'F2 stopping closes HTTPS even if terminal history cannot be written',
    () async {
      await host.stop();
      final history = FailingHistory('${root.path}/failing.db');
      await history.initialize();
      host = LiteHost(LocalFileStore(root), history, now: () => now);
      final identity = fixture.writeTo(root);
      await host.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );
      await pair();
      await host.v2!.offerDownload(
        await host.files.prepareSource('stop-fail.bin', Stream.value([1])),
      );
      history.fail = true;
      await host.stop();
      expect(host.running, isFalse);
      expect(host.historyWriteFailed, isTrue);
      history.fail = false;
    },
  );
}

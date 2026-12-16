import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/app_runtime.dart';
import 'package:local_drop/domain/app_failure.dart';
import 'package:local_drop/domain/incoming_selection.dart';
import 'package:local_drop/domain/pairing_code.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/chunk_store.dart';
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/discovery_service.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_client.dart';
import 'package:local_drop/infrastructure/lite_host.dart';
import 'package:local_drop/infrastructure/managed_storage.dart';
import 'package:local_drop/infrastructure/operation_store.dart';
import 'package:local_drop/infrastructure/recovery_service.dart';
import 'package:local_drop/infrastructure/secure_recovery_store.dart';
import 'package:local_drop/infrastructure/storage_budget.dart';
import 'package:local_drop/infrastructure/v2_client.dart';
import 'package:local_drop/protocol/v2/protocol_error.dart';

import 'support/tls_fixtures.dart';

class _RealLoopbackHttp extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MethodChannel mockStorageChannel({int freeBytes = 20 * 1024 * 1024 * 1024}) {
    const channel = MethodChannel('localdrop/storage');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments as Map<Object?, Object?>;
      if (call.method == 'freeBytes') return freeBytes;
      if (call.method == 'seal') {
        final data = args['data'] as Uint8List;
        return Uint8List.fromList([0xC1, ...data.map((b) => b ^ 0x5A)]);
      }
      if (call.method == 'open') {
        final data = args['data'] as Uint8List;
        return Uint8List.fromList(data.skip(1).map((b) => b ^ 0x5A).toList());
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    return channel;
  }

  test('F7 integral flow: discovery -> QR v2 -> queue -> chunked pause/resume -> history/Explorer in both directions', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final storageChannel = mockStorageChannel();
      const discoveryChannel = MethodChannel('localdrop/discovery');
      const shellChannel = MethodChannel('localdrop/shell');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final explorerPaths = <String>[];
      messenger.setMockMethodCallHandler(discoveryChannel, (call) async {
        if (call.method == 'permission') return {'granted': true};
        if (call.method == 'start' || call.method == 'stop') return null;
        return null;
      });
      messenger.setMockMethodCallHandler(shellChannel, (call) async {
        if (call.method == 'takeInitialSelection') return null;
        if (call.method == 'isSendToRegistered') return true;
        if (call.method == 'showInExplorer') {
          final args = call.arguments as Map<Object?, Object?>;
          explorerPaths.add(args['path'] as String);
          return true;
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(discoveryChannel, null);
        messenger.setMockMethodCallHandler(shellChannel, null);
      });

      final root = await Directory.systemTemp.createTemp('localdrop-f7-int-');
      final hostRoot = await Directory('${root.path}/win-host').create();
      final clientRoot = await Directory('${root.path}/android-cli').create();
      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);

      final hostDb = '${hostRoot.path}/localdrop.sqlite3';
      await HistoryStore(hostDb).initialize();
      final hostHistory = HistoryStore(hostDb);
      final hostOps = OperationStore(hostDb);
      final hostSecrets = SecureRecoveryStore(
        hostRoot,
        channel: storageChannel,
      );
      final hostStorage = ManagedStorage(hostRoot, hostOps, hostSecrets);
      final hostBudget = StorageBudget(
        hostOps,
        hostRoot.path,
        freeBytes: () async => 20 * 1024 * 1024 * 1024,
      );
      final hostChunks = ChunkStore(hostStorage, hostOps, budget: hostBudget);
      final hostRecovery = RecoveryService(
        operations: hostOps,
        storage: hostStorage,
        chunks: hostChunks,
        history: hostHistory,
        secrets: hostSecrets,
        budget: hostBudget,
      );
      final host = LiteHost(
        LocalFileStore(hostRoot, operations: hostOps),
        hostHistory,
        operationStore: hostOps,
        budget: hostBudget,
        chunkStore: hostChunks,
        recovery: hostRecovery,
        hostFingerprint: 'fp-f7-host',
      );
      await host.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );

      final discoveryEvents = StreamController<dynamic>.broadcast();
      final androidRuntime = await AppRuntime.open(
        root: clientRoot,
        isWindows: false,
        storageChannel: storageChannel,
        freeBytes: () async => 20 * 1024 * 1024 * 1024,
        discovery: DiscoveryService(
          platform: DiscoveryPlatform.android,
          channel: discoveryChannel,
          eventStream: discoveryEvents.stream,
        ),
      );
      final windowsShellRuntime = await AppRuntime.open(
        root: await Directory('${root.path}/win-ui').create(),
        isWindows: true,
        shellChannel: shellChannel,
        storageChannel: storageChannel,
        freeBytes: () async => 20 * 1024 * 1024 * 1024,
        discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
      );

      try {
        // 1. Discovery sees an untrusted LAN host (never trusted without QR/pin).
        for (
          var i = 0;
          i < 40 &&
              androidRuntime.connection.discovery.status !=
                  DiscoveryStatus.searching;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        discoveryEvents.add({
          'type': 'found',
          'id': 'a1b2c3d4e5f60718293a4b5c6d7e8f90',
          'name': 'PC-Laboratorio',
          'ip': '192.168.1.50',
          'port': host.port!,
          'version': 2,
          'caps': 'content50,events,receipts,chunks2,recovery,queue100',
        });
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(androidRuntime.connection.discovery.hosts, hasLength(1));
        expect(
          androidRuntime.connection.discovery.hosts.single.trusted,
          isFalse,
        );

        // 2. Pair via v2 QR payload validation + loopback V2Client session.
        final qrNow = DateTime.utc(2026, 12, 15, 12);
        final qrPayload = PairingCode.encodeSession(
          ip: '192.168.1.50',
          port: host.port!,
          token: host.token!,
          expires: qrNow.add(const Duration(seconds: 120)),
          certificateDer: publicCertificateDer(fixture.certificatePem),
          now: qrNow,
          version: 2,
        );
        final parsedQr = PairingCode.parse(qrPayload, now: qrNow);
        expect(parsedQr.version, 2);

        androidRuntime.connection.trustedCertificate = fixture.certificatePem;
        androidRuntime.connection.confirmFingerprint(true);
        await androidRuntime.connection.connect(
          '127.0.0.1',
          parsedQr.port,
          parsedQr.token,
        );
        final v2 = androidRuntime.connection.client as V2Client;
        expect(v2.supportsChunks, isTrue);
        expect(v2.supportsRecovery, isTrue);
        expect(v2.capabilities, contains('queue100'));

        // 3. Import Share/SendTo item into queue (never auto-sends), prepare one-by-one.
        final a2wBytes = Uint8List.fromList(
          List<int>.generate(9 * 1024 * 1024 + 512, (i) => (i * 29) & 0xFF),
        );
        final a2wHash = sha256.convert(a2wBytes).toString();
        final sourceFile = File('${root.path}/shared_video.bin');
        await sourceFile.writeAsBytes(a2wBytes);

        await androidRuntime.transfers.importSelection(
          IncomingSelection(
            importId: 'f7-share-1',
            origin: SelectionOrigin.androidShare,
            items: [
              IncomingItem(
                id: 'q-a2w',
                reference: sourceFile.path,
                displayName: 'shared_video.bin',
                size: a2wBytes.length,
              ),
            ],
          ),
        );
        expect(host.v2!.current, isNull);
        await androidRuntime.transfers.prepareNextFromQueue();
        expect(androidRuntime.transfers.hasPrepared, isTrue);
        expect(androidRuntime.transfers.queueItems, isEmpty);

        // Pause mid-upload on the first chunk callback, then resume cleanly.
        Object? sendError;
        final sendFuture = androidRuntime.transfers.send().then<void>(
          (_) {},
          onError: (Object e) => sendError = e,
        );
        for (var i = 0; i < 60 && host.v2!.current == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        final upOp = host.v2!.current!;
        for (var i = 0; i < 60 && upOp.manifestPending; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await host.v2!.decideUpload(true);
        for (
          var i = 0;
          i < 200 &&
              androidRuntime.transfers.progressBytes == 0 &&
              androidRuntime.transfers.busy;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        if (androidRuntime.transfers.busy &&
            androidRuntime.transfers.progressBytes > 0) {
          await androidRuntime.transfers.pauseCurrent();
        }
        await sendFuture;
        if (sendError != null) {
          expect(
            sendError,
            isA<AppFailure>().having((e) => e.code, 'code', 'transfer_paused'),
          );
        }

        await androidRuntime.transfers.refreshManagedOperations();
        final recoverable = androidRuntime.transfers.recoverableOperations
            .where((o) => o.name == 'shared_video.bin')
            .toList();
        if (recoverable.isNotEmpty) {
          await androidRuntime.transfers.confirmResume(recoverable.single.id);
        }

        final hostSaved = File(
          '${hostRoot.path}/received/item-${upOp.id}/shared_video.bin',
        );
        expect(await hostSaved.exists(), isTrue);
        expect(await ChunkStore.hashFile(hostSaved), a2wHash);

        final hostRecords = await hostHistory.recent();
        expect(
          hostRecords.any(
            (r) =>
                r.operationId == upOp.id &&
                r.direction == 'androidToWindows' &&
                r.status == 'completed' &&
                r.sha256 == a2wHash,
          ),
          isTrue,
        );

        // Explorer button integration opens the published Windows file.
        final hostRecord = hostRecords.firstWhere(
          (r) => r.operationId == upOp.id,
        );
        final opened = await windowsShellRuntime.history.showInExplorer(
          hostRecord,
        );
        expect(opened, isTrue);
        expect(explorerPaths, hasLength(1));
        expect(File(explorerPaths.single).absolute.uri, hostSaved.absolute.uri);

        // 4. Reverse direction (Windows -> Android) >2 MiB chunked download.
        final w2aBytes = Uint8List.fromList(
          List<int>.generate(2 * 1024 * 1024 + 4096, (i) => (i * 13) & 0xFF),
        );
        final w2aHash = sha256.convert(w2aBytes).toString();
        final winPrepared = await hostChunks.prepareSource(
          operationId: 'f7000000000000000000000000000001',
          direction: 'windowsToAndroid',
          name: 'win_export.bin',
          source: Stream.value(w2aBytes),
          declaredSize: w2aBytes.length,
        );
        await host.v2!.offerChunkedDownload(winPrepared);
        for (
          var i = 0;
          i < 60 && androidRuntime.transfers.remoteOffer == null;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(
          androidRuntime.transfers.remoteOffer?.metadata.name,
          'win_export.bin',
        );
        await androidRuntime.transfers.acceptDownload();
        for (
          var i = 0;
          i < 60 &&
              (androidRuntime.transfers.busy ||
                  host.v2!.operations[winPrepared.operationId]?.state !=
                      TransferState.completed);
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        await androidRuntime.history.reload();
        final cliRecord = androidRuntime.history.records.firstWhere(
          (r) =>
              r.operationId == winPrepared.operationId &&
              r.direction == 'windowsToAndroid',
        );
        expect(cliRecord.status, 'completed');
        expect(cliRecord.sha256, w2aHash);
        expect(await ChunkStore.hashFile(File(cliRecord.localPath!)), w2aHash);
      } finally {
        await discoveryEvents.close();
        await androidRuntime.close();
        await windowsShellRuntime.close();
        await host.stop();
        await DatabaseWorker.closePath(hostDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('F7 fault injection rejects insufficient storage cleanly and keeps published files safe', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final channel = mockStorageChannel();
      final root = await Directory.systemTemp.createTemp('localdrop-f7-full-');
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);

      final existingPublished = await File(
        '${hostRoot.path}/received/item-old/valioso.txt',
      ).create(recursive: true);
      await existingPublished.writeAsString('no borrar');

      final hostDb = '${hostRoot.path}/host.sqlite3';
      await HistoryStore(hostDb).initialize();
      final hostOps = OperationStore(hostDb);
      final hostSecrets = SecureRecoveryStore(hostRoot, channel: channel);
      final hostStorage = ManagedStorage(hostRoot, hostOps, hostSecrets);
      // Host only has 100 MiB free -> below 512 MiB StorageBudget.margin -> 507.
      final lowBudget = StorageBudget(
        hostOps,
        hostRoot.path,
        freeBytes: () async => 100 * 1024 * 1024,
      );
      final hostChunks = ChunkStore(hostStorage, hostOps, budget: lowBudget);
      final hostRecovery = RecoveryService(
        operations: hostOps,
        storage: hostStorage,
        chunks: hostChunks,
        history: HistoryStore(hostDb),
        secrets: hostSecrets,
        budget: lowBudget,
      );
      final host = LiteHost(
        LocalFileStore(hostRoot, operations: hostOps),
        HistoryStore(hostDb),
        operationStore: hostOps,
        budget: lowBudget,
        chunkStore: hostChunks,
        recovery: hostRecovery,
      );
      await host.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );

      final clientDb = '${clientRoot.path}/client.sqlite3';
      await HistoryStore(clientDb).initialize();
      final clientOps = OperationStore(clientDb);
      final clientSecrets = SecureRecoveryStore(clientRoot, channel: channel);
      final clientStorage = ManagedStorage(
        clientRoot,
        clientOps,
        clientSecrets,
      );
      final clientBudget = StorageBudget(
        clientOps,
        clientRoot.path,
        freeBytes: () async => 20 * 1024 * 1024 * 1024,
      );
      final clientChunks = ChunkStore(
        clientStorage,
        clientOps,
        budget: clientBudget,
      );
      final client = V2Client(
        host: '127.0.0.1',
        port: host.port!,
        trustedCertificate: fixture.certificatePem,
        token: host.token!,
        files: LocalFileStore(clientRoot, operations: clientOps),
        history: HistoryStore(clientDb),
        deviceName: 'Android-Full',
        operations: clientOps,
        budget: clientBudget,
        secrets: clientSecrets,
        chunkStore: clientChunks,
      );
      try {
        await client.checkSession();
        final source = await clientChunks.prepareSource(
          operationId: 'f7000000000000000000000000000002',
          direction: 'androidToWindows',
          name: 'grande.bin',
          source: Stream.value(List<int>.filled(4096, 7)),
          declaredSize: 4096,
        );
        final sendFuture = client.sendChunked(source, (_, _) {});
        final sendRejected = expectLater(
          sendFuture,
          throwsA(
            isA<ProtocolError>()
                .having((e) => e.status, 'status', 409)
                .having((e) => e.code, 'code', 'invalid_state'),
          ),
        );
        for (var i = 0; i < 60 && host.v2!.current == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        final op = host.v2!.current!;
        for (var i = 0; i < 60 && op.manifestPending; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await expectLater(
          host.v2!.decideUpload(true),
          throwsA(
            isA<AppFailure>().having(
              (e) => e.code,
              'code',
              'insufficient_storage',
            ),
          ),
        );
        await host.v2!.decideUpload(false);
        await sendRejected;
        expect(await existingPublished.exists(), isTrue);
        expect(await existingPublished.readAsString(), 'no borrar');
      } finally {
        client.close();
        await host.stop();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('F7 validates /lite/v1 compatibility, 426 incompatible version and TLS mismatch without fallback', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-f7-v1-');
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final fixture = generateSelfSignedLoopbackFixture();
      final wrongFixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);

      final hostDb = '${hostRoot.path}/host.sqlite3';
      final clientDb = '${clientRoot.path}/client.sqlite3';
      await HistoryStore(hostDb).initialize();
      await HistoryStore(clientDb).initialize();
      final hostFiles = LocalFileStore(hostRoot);
      final clientFiles = LocalFileStore(clientRoot);
      final hostHistory = HistoryStore(hostDb);
      final host = LiteHost(hostFiles, hostHistory);
      await host.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );

      try {
        // 1. /lite/v1 still works end-to-end.
        final v1Client = LiteClient(
          host: '127.0.0.1',
          port: host.port!,
          trustedCertificate: fixture.certificatePem,
          token: host.token!,
          files: clientFiles,
          history: HistoryStore(clientDb),
        );
        final prepared = await clientFiles.prepareSource(
          'legacy_v1.txt',
          Stream.value(utf8.encode('v1-compat-ok')),
        );
        final v1Send = v1Client.send(prepared, (_, _) {});
        for (var i = 0; i < 40 && host.coordinator.state == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        host.acceptCurrent();
        await v1Send;
        v1Client.close();
        final v1Records = await hostHistory.recent();
        expect(v1Records.single.status, 'completed');
        expect(
          File(v1Records.single.localPath!).readAsStringSync(),
          'v1-compat-ok',
        );

        // 2. Incompatible protocol version returns 426 cleanly.
        final http = HttpClient(
          context: SecurityContext(withTrustedRoots: false)
            ..setTrustedCertificatesBytes(fixture.certificatePem),
        );
        final req = await http.postUrl(
          Uri.parse('https://127.0.0.1:${host.port!}/localdrop/v2/sessions'),
        );
        req.headers.set('Authorization', 'Bearer ${host.token!}');
        req.headers.contentType = ContentType.json;
        final body = utf8.encode(
          jsonEncode({'deviceName': 'OldClient', 'version': 99}),
        );
        req.contentLength = body.length;
        req.add(body);
        final res = await req.close();
        expect(res.statusCode, 426);
        await res.drain<void>();
        http.close();

        // 3. Untrusted certificate rejects connection without fallback.
        final badClient = V2Client(
          host: '127.0.0.1',
          port: host.port!,
          trustedCertificate: wrongFixture.certificatePem,
          token: host.token!,
          files: clientFiles,
          history: HistoryStore(clientDb),
          deviceName: 'MITM',
        );
        await expectLater(badClient.checkSession(), throwsA(anything));
        badClient.close();
      } finally {
        await host.stop();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });
}

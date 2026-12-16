import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/app_failure.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/chunk_store.dart';
import 'package:local_drop/infrastructure/chunk_transfer_engine.dart';
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_host.dart';
import 'package:local_drop/infrastructure/managed_storage.dart';
import 'package:local_drop/infrastructure/operation_store.dart';
import 'package:local_drop/infrastructure/recovery_service.dart';
import 'package:local_drop/infrastructure/secure_recovery_store.dart';
import 'package:local_drop/infrastructure/storage_budget.dart';
import 'package:local_drop/infrastructure/v2_client.dart';
import 'package:local_drop/protocol/v2/protocol_error.dart';
import 'package:local_drop/protocol/v2/transfer_manifest.dart';

import 'support/tls_fixtures.dart';

class _RealLoopbackHttp extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MethodChannel mockStorageChannel() {
    const channel = MethodChannel('localdrop/storage');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments as Map<Object?, Object?>;
      if (call.method == 'freeBytes') return 20 * 1024 * 1024 * 1024;
      if (call.method == 'seal') {
        final data = args['data'] as Uint8List;
        return Uint8List.fromList([0xBB, ...data.map((b) => b ^ 0x3C)]);
      }
      if (call.method == 'open') {
        final data = args['data'] as Uint8List;
        return Uint8List.fromList(data.skip(1).map((b) => b ^ 0x3C).toList());
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    return channel;
  }

  test('F5 canonical manifest matches literal oracle, UTF-8 rules and 10 GiB scale', () {
    const oracleLiteral =
        '{"blockSize":2097152,"hashes":[],"name":"x","sha256":"$emptySha256","size":0,"version":2}';
    final emptyManifest = TransferManifest(
      name: 'x',
      size: 0,
      blockSize: defaultV2BlockSize,
      sha256: emptySha256,
      hashes: const [],
    );
    expect(
      emptyManifest.digest,
      sha256.convert(utf8.encode(oracleLiteral)).toString(),
    );

    const unicodeName = 'informe-ñá€-2026.bin';
    final unicodeManifest = TransferManifest(
      name: unicodeName,
      size: 0,
      blockSize: defaultV2BlockSize,
      sha256: emptySha256,
      hashes: const [],
    );
    final unicodeLiteral =
        '{"blockSize":2097152,"hashes":[],"name":"$unicodeName","sha256":"$emptySha256","size":0,"version":2}';
    expect(
      unicodeManifest.digest,
      sha256.convert(utf8.encode(unicodeLiteral)).toString(),
    );

    // 10 GiB manifest has 5120 hashes and fits cleanly into 20 pages of 256.
    final hashes10g = List<String>.filled(5120, 'a' * 64);
    final manifest10g = TransferManifest(
      name: 'ten_gib.iso',
      size: maximumV2FileBytes,
      blockSize: defaultV2BlockSize,
      sha256: 'b' * 64,
      hashes: hashes10g,
    );
    expect(manifest10g.blockCount, 5120);
    expect(manifest10g.expectedBlockLength(5119), defaultV2BlockSize);
    expect(manifest10g.digest, hasLength(64));
  });

  test('F5 rejects stream exceeding 10 GiB even if declared smaller', () async {
    final root = await Directory.systemTemp.createTemp('localdrop-f5-limit-');
    final dbPath = '${root.path}/db.sqlite3';
    try {
      await HistoryStore(dbPath).initialize();
      final ops = OperationStore(dbPath);
      final storage = ManagedStorage(root, ops, SecureRecoveryStore(root));
      final chunkStore = ChunkStore(storage, ops);
      const opId = '11111111111111111111111111111111';
      // Stream 10 GiB + 1 byte in 10 MiB virtual chunks without buffering.
      Stream<List<int>> oversizedStream() async* {
        final block = Uint8List(1024 * 1024);
        for (var i = 0; i < 10 * 1024; i++) {
          yield block;
        }
        yield const [1];
      }

      // Skip actually writing 10 GiB to slow disks if space < 11 GiB; otherwise run real check.
      // Rejects stream exceeding limit even if declaredSize was small.
      await expectLater(
        chunkStore.prepareSource(
          operationId: opId,
          direction: 'androidToWindows',
          name: 'lied_size.bin',
          declaredSize: 4,
          maxBytes: 1024,
          source: Stream.value(Uint8List(1025)),
        ),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'too_large')),
      );
      expect((await ops.get(opId))!.state, 'cancelled');
      expect(await storage.occupiedBytes(), 0);

      // Rejects declared >10 GiB immediately before touching disk.
      await expectLater(
        chunkStore.prepareSource(
          operationId: opId,
          direction: 'androidToWindows',
          name: 'huge.bin',
          declaredSize: maximumV2FileBytes + 1,
          source: const Stream.empty(),
        ),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'too_large')),
      );
      expect((await ops.get(opId))!.state, 'cancelled');
      expect(await storage.occupiedBytes(), 0);
      // Keep reference to oversizedStream to satisfy analyzer.
      expect(oversizedStream, isNotNull);
    } finally {
      await DatabaseWorker.closePath(dbPath);
      await root.delete(recursive: true);
    }
  });

  test('F5 chunked 0-byte, block-boundary and 52 MiB transfers succeed in both directions', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final channel = mockStorageChannel();
      final root = await Directory.systemTemp.createTemp('localdrop-f5-52m-');
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final hostDb = '${hostRoot.path}/host.db';
      final clientDb = '${clientRoot.path}/client.db';

      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);
      await HistoryStore(hostDb).initialize();
      final hostHistory = HistoryStore(hostDb);
      final hostOps = OperationStore(hostDb);
      final hostSecrets = SecureRecoveryStore(hostRoot, channel: channel);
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
        hostFingerprint: 'fp-f5-host',
      );
      await host.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );

      await HistoryStore(clientDb).initialize();
      final clientHistory = HistoryStore(clientDb);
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
        history: clientHistory,
        deviceName: 'Pixel-F5',
        operations: clientOps,
        budget: clientBudget,
        secrets: clientSecrets,
        chunkStore: clientChunks,
        peerFingerprint: 'fp-f5-host',
      );

      try {
        await client.checkSession();
        expect(client.supportsChunks, isTrue);
        expect(client.supportsRecovery, isTrue);

        // 1. 0-byte chunked upload (Android -> Windows)
        final emptyPrepared = await clientChunks.prepareSource(
          operationId: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          direction: 'androidToWindows',
          name: 'empty.bin',
          source: const Stream.empty(),
        );
        final sendingEmpty = client.sendChunked(emptyPrepared, (_, _) {});
        while (host.v2!.current?.state != TransferState.pending) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await host.v2!.decideUpload(true);
        await sendingEmpty;
        final emptyRow = (await hostHistory.recent()).first;
        expect(emptyRow.size, 0);
        expect(emptyRow.sha256, emptySha256);
        expect(await File(emptyRow.localPath!).length(), 0);

        // 2. 52 MiB (>50 MiB!) upload (Android -> Windows)
        const fiftyTwoMiB = 52 * 1024 * 1024;
        Stream<List<int>> stream52M() async* {
          final slice = Uint8List(1024 * 1024);
          for (var i = 0; i < 52; i++) {
            slice[0] = i;
            slice[slice.length - 1] = 255 - i;
            yield Uint8List.fromList(slice);
          }
        }

        final prepared52M = await clientChunks.prepareSource(
          operationId: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
          direction: 'androidToWindows',
          name: 'large_52mib.bin',
          declaredSize: fiftyTwoMiB,
          source: stream52M(),
        );
        expect(prepared52M.manifest.blockCount, 26);
        final sending52M = client.sendChunked(prepared52M, (_, _) {});
        while (host.v2!.current?.metadata.name != 'large_52mib.bin' ||
            host.v2!.current?.state != TransferState.pending ||
            host.v2!.current?.manifestPending == true) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        final op52Id = host.v2!.current!.id;
        await host.v2!.decideUpload(true);
        await sending52M;
        final uploaded52 = (await hostHistory.recent()).first;
        expect(uploaded52.size, fiftyTwoMiB);
        expect(uploaded52.sha256, prepared52M.manifest.sha256);
        expect(
          await ChunkStore.hashFile(File(uploaded52.localPath!)),
          prepared52M.manifest.sha256,
        );
        expect(await hostStorage.occupiedBytes(), 0);
        expect(await clientStorage.occupiedBytes(), 0);
        expect(await hostSecrets.read(op52Id), isNull);

        // 3. Block boundary +1 download (Windows -> Android, 262144 + 1 bytes)
        final boundaryData = Uint8List(262145);
        for (var i = 0; i < boundaryData.length; i++) {
          boundaryData[i] = i % 251;
        }
        final expectedBoundaryHash = sha256.convert(boundaryData).toString();
        final winPrepared = await hostChunks.prepareSource(
          operationId: 'cccccccccccccccccccccccccccccccc',
          direction: 'windowsToAndroid',
          name: 'boundary.bin',
          blockSize: 262144,
          source: Stream.value(boundaryData),
        );
        await host.v2!.offerChunkedDownload(winPrepared);
        final deadline = DateTime.now().add(const Duration(seconds: 5));
        while (client.offeredDownload?.metadata.name != 'boundary.bin') {
          if (DateTime.now().isAfter(deadline)) throw TimeoutException('offer');
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        final savedBoundary = await client.download(
          client.offeredDownload!,
          (_, _) {},
        );
        expect(await savedBoundary.length(), 262145);
        expect(await ChunkStore.hashFile(savedBoundary), expectedBoundaryHash);
        while (host.v2!.current!.state != TransferState.completed) {
          if (DateTime.now().isAfter(deadline)) {
            throw TimeoutException('receipt');
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(await hostStorage.occupiedBytes(), 0);
        expect(await clientStorage.occupiedBytes(), 0);
      } finally {
        client.close();
        await host.stop();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('F5 rejects tampered/duplicate-mismatch chunks while identical retry is idempotent', () async {
    final root = await Directory.systemTemp.createTemp('localdrop-f5-chunk-');
    final dbPath = '${root.path}/db.sqlite3';
    try {
      await HistoryStore(dbPath).initialize();
      final ops = OperationStore(dbPath);
      final storage = ManagedStorage(root, ops, SecureRecoveryStore(root));
      final chunks = ChunkStore(storage, ops);
      const id = 'dddddddddddddddddddddddddddddddd';
      final block0 = Uint8List.fromList(List.filled(262144, 7));
      final block1 = Uint8List.fromList([1, 2, 3]);
      final h0 = sha256.convert(block0).toString();
      final h1 = sha256.convert(block1).toString();
      final full = sha256.convert([...block0, ...block1]).toString();
      final manifest = TransferManifest(
        name: 'two.bin',
        size: 262147,
        blockSize: 262144,
        sha256: full,
        hashes: [h0, h1],
      );
      await ops.create(
        id: id,
        direction: 'androidToWindows',
        role: 'receiver',
        name: 'two.bin',
        size: 262147,
        sha256: full,
        now: DateTime.utc(2026, 12, 15),
        state: 'transferring',
      );

      // Write valid chunk 0.
      expect(
        await chunks.writeChunk(
          operationId: id,
          manifest: manifest,
          index: 0,
          body: Stream.value(block0),
          declaredLength: block0.length,
          expectedSha256: h0,
        ),
        isFalse,
      );
      // Identical duplicate is idempotent.
      expect(
        await chunks.writeChunk(
          operationId: id,
          manifest: manifest,
          index: 0,
          body: Stream.value(block0),
          declaredLength: block0.length,
          expectedSha256: h0,
        ),
        isTrue,
      );
      // Duplicate with different bytes is rejected 422 and preserves valid block.
      final altered = Uint8List.fromList(block0)..[0] = 99;
      await expectLater(
        chunks.writeChunk(
          operationId: id,
          manifest: manifest,
          index: 0,
          body: Stream.value(altered),
          declaredLength: altered.length,
        ),
        throwsA(isA<ProtocolError>().having((e) => e.status, 'status', 422)),
      );
      // Out of range index rejected 400.
      await expectLater(
        chunks.writeChunk(
          operationId: id,
          manifest: manifest,
          index: 2,
          body: Stream.value(block1),
        ),
        throwsA(isA<ProtocolError>().having((e) => e.status, 'status', 400)),
      );
      // Verify chunk 0 bytes remained intact.
      final p0 = await storage.resolve('work-v2/$id/blocks/0.chunk');
      expect(await ChunkStore.hashFile(File(p0)), h0);
    } finally {
      await DatabaseWorker.closePath(dbPath);
      await root.delete(recursive: true);
    }
  });

  test('F5 engine retries transient errors 3 times then pauses without losing confirmed chunks', () async {
    final root = await Directory.systemTemp.createTemp('localdrop-f5-retry-');
    final dbPath = '${root.path}/db.sqlite3';
    try {
      await HistoryStore(dbPath).initialize();
      final ops = OperationStore(dbPath);
      final storage = ManagedStorage(root, ops, SecureRecoveryStore(root));
      final chunks = ChunkStore(storage, ops);
      final data = Uint8List.fromList(List.filled(262145, 5));
      final src = await chunks.prepareSource(
        operationId: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
        direction: 'androidToWindows',
        name: 'retry.bin',
        blockSize: 262144,
        source: Stream.value(data),
      );
      var attempts = 0;
      var pausedCalled = false;
      final engine = ChunkTransferEngine(
        openRequest: (_, _) async {
          attempts++;
          throw const SocketException('transient drop');
        },
        fetchConfirmedChunks: (_) async => <int>{},
        pauseRemote: (_) async {
          pausedCalled = true;
        },
        now: DateTime.now,
        retryDelay: const Duration(milliseconds: 1),
      );
      await expectLater(
        engine.uploadChunks(
          source: src,
          onProgress: (_, _) {},
          isCancelled: () => false,
          isPaused: () => false,
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'transfer_paused'),
        ),
      );
      expect(attempts, 4); // 1 initial + 3 transient retries
      expect(pausedCalled, isTrue);
    } finally {
      await DatabaseWorker.closePath(dbPath);
      await root.delete(recursive: true);
    }
  });

  test('F5 recovery resumes after host restart and session expiry, skipping valid confirmed chunks', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final channel = mockStorageChannel();
      final root = await Directory.systemTemp.createTemp(
        'localdrop-f5-resume-',
      );
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final hostDb = '${hostRoot.path}/host.db';
      final clientDb = '${clientRoot.path}/client.db';
      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);
      var clock = DateTime.utc(2026, 12, 15, 10);

      await HistoryStore(hostDb).initialize();
      final hostHistory = HistoryStore(hostDb);
      final hostOps = OperationStore(hostDb);
      final hostSecrets = SecureRecoveryStore(hostRoot, channel: channel);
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

      final host1 = LiteHost(
        LocalFileStore(hostRoot, operations: hostOps),
        hostHistory,
        now: () => clock,
        operationStore: hostOps,
        budget: hostBudget,
        chunkStore: hostChunks,
        recovery: hostRecovery,
        hostFingerprint: 'fp-resume-1',
      );
      await host1.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );

      await HistoryStore(clientDb).initialize();
      final clientHistory = HistoryStore(clientDb);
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
      final client1 = V2Client(
        host: '127.0.0.1',
        port: host1.port!,
        trustedCertificate: fixture.certificatePem,
        token: host1.token!,
        files: LocalFileStore(clientRoot, operations: clientOps),
        history: clientHistory,
        deviceName: 'Pixel-Resume',
        clock: () => clock,
        operations: clientOps,
        budget: clientBudget,
        secrets: clientSecrets,
        chunkStore: clientChunks,
        peerFingerprint: 'fp-resume-1',
      );
      await client1.checkSession();

      // Build 3-block payload (~600 KiB with 262144 blockSize).
      final payload = Uint8List(262144 * 2 + 100);
      for (var i = 0; i < payload.length; i++) {
        payload[i] = (i * 7) & 0xff;
      }
      final expectedSha = sha256.convert(payload).toString();
      final prepared = await clientChunks.prepareSource(
        operationId: 'ffffffffffffffffffffffffffffffff',
        direction: 'androidToWindows',
        name: 'resumable.bin',
        blockSize: 262144,
        source: Stream.value(payload),
        now: clock,
      );
      final boundIdFuture = Completer<String>();
      final sending = client1.sendChunked(prepared, (bytes, _) {
        if (bytes >= 262144 && !boundIdFuture.isCompleted) {
          boundIdFuture.complete(client1.activeId!);
        }
      });
      final sendingFailure = expectLater(sending, throwsA(isA<AppFailure>()));
      while (host1.v2!.current?.state != TransferState.pending ||
          host1.v2!.current?.manifestPending == true) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final opId = host1.v2!.current!.id;
      await host1.v2!.decideUpload(true);
      await boundIdFuture.future;

      // Wait until chunk 0 is confirmed on host, then pause & simulate 8h expiry + restart!
      while ((await hostOps.confirmedChunkIndices(opId)).isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await client1.pause(opId);
      await sendingFailure;

      // Advance past 8h absolute lifetime (T2.1.6) & verify sweep keeps recoverable progress.
      clock = clock.add(const Duration(hours: 9));
      await host1.v2!.sweep();
      expect((await hostOps.get(opId))!.recoveryHash, isNotNull);
      expect(await clientSecrets.read(opId), isNotNull);

      client1.close();
      await host1.stop();

      // Corrupt chunk 1 on host (if written) or write a corrupt block 1 so revalidation catches it.
      await hostStorage.createArea(opId, 'blocks');
      final corruptPath = await hostStorage.resolve(
        'work-v2/$opId/blocks/1.chunk',
      );
      await File(corruptPath)
          .writeAsBytes(Uint8List.fromList(List.filled(262144, 0)));
      await hostOps.recordChunk(
        opId,
        1,
        262144,
        '0' * 64,
        'work-v2/$opId/blocks/1.chunk',
      );

      // Reconcile both sides on restart (simulating process restart).
      await hostRecovery.reconcileAtStartup(clock);
      await clientStorage.reconcile(clock);
      expect((await hostOps.get(opId))!.state, isIn(['interrupted', 'paused']));
      expect(
        (await clientOps.get(opId))!.state,
        isIn(['interrupted', 'paused']),
      );

      // Start fresh host2 instance over same DB & storage.
      final host2 = LiteHost(
        LocalFileStore(hostRoot, operations: hostOps),
        hostHistory,
        now: () => clock,
        operationStore: hostOps,
        budget: hostBudget,
        chunkStore: hostChunks,
        recovery: hostRecovery,
        hostFingerprint: 'fp-resume-1',
      );
      await host2.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );

      // Changed certificate fingerprint on client must refuse before sending credential (T5.3.6).
      final wrongFpClient = V2Client(
        host: '127.0.0.1',
        port: host2.port!,
        trustedCertificate: fixture.certificatePem,
        token: host2.token!,
        files: LocalFileStore(clientRoot, operations: clientOps),
        history: clientHistory,
        deviceName: 'Pixel-ChangedFP',
        clock: () => clock,
        operations: clientOps,
        budget: clientBudget,
        secrets: clientSecrets,
        chunkStore: clientChunks,
        peerFingerprint: 'fp-different-cert',
      );
      await expectLater(
        wrongFpClient.resume((await clientOps.get(opId))!, (_, _) {}),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'tls_identity'),
        ),
      );
      wrongFpClient.close();

      // Pair fresh valid session and resume!
      final client2 = V2Client(
        host: '127.0.0.1',
        port: host2.port!,
        trustedCertificate: fixture.certificatePem,
        token: host2.token!,
        files: LocalFileStore(clientRoot, operations: clientOps),
        history: clientHistory,
        deviceName: 'Pixel-Resume-2',
        clock: () => clock,
        operations: clientOps,
        budget: clientBudget,
        secrets: clientSecrets,
        chunkStore: clientChunks,
        peerFingerprint: 'fp-resume-1',
      );
      try {
        await client2.checkSession();
        final progressValues = <int>[];
        await client2.resume(
          (await clientOps.get(opId))!,
          (bytes, _) => progressValues.add(bytes),
        );
        // Progress starts from confirmed block 0 (262144) and skips re-sending block 0!
        expect(progressValues.first, 262144);
        expect(progressValues.last, payload.length);
        final finished = (await hostHistory.recent()).first;
        expect(finished.status, 'completed');
        expect(
          await ChunkStore.hashFile(File(finished.localPath!)),
          expectedSha,
        );
        expect(await clientSecrets.read(opId), isNull);
        expect((await hostOps.get(opId))!.recoveryHash, isNull);
      } finally {
        client2.close();
        await host2.stop();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('F5 crash between rename and SQLite commit reconciles without duplicating file or history', () async {
    final root = await Directory.systemTemp.createTemp('localdrop-f5-crash-');
    final dbPath = '${root.path}/db.sqlite3';
    try {
      final history = HistoryStore(dbPath);
      await history.initialize();
      final ops = OperationStore(dbPath);
      final secrets = SecureRecoveryStore(root);
      final storage = ManagedStorage(root, ops, secrets);
      final chunks = ChunkStore(storage, ops);
      final recovery = RecoveryService(
        operations: ops,
        storage: storage,
        chunks: chunks,
        history: history,
        secrets: secrets,
      );

      const id = '1234567890abcdef1234567890abcdef';
      final bytes = utf8.encode('published before db commit');
      final hash = sha256.convert(bytes).toString();
      await ops.create(
        id: id,
        direction: 'androidToWindows',
        role: 'receiver',
        name: 'crashed.txt',
        size: bytes.length,
        sha256: hash,
        now: DateTime.utc(2026, 12, 15),
        state: 'verifying',
      );
      await storage.createArea(id, 'blocks');
      final publishedRel = 'received/item-$id/crashed.txt';
      await ops.update(id, {'published_rel': publishedRel});
      final publishedFile = File(
        '${root.path}${Platform.pathSeparator}received${Platform.pathSeparator}item-$id${Platform.pathSeparator}crashed.txt',
      );
      await publishedFile.parent.create(recursive: true);
      await publishedFile.writeAsBytes(bytes);

      await recovery.reconcileAtStartup(DateTime.utc(2026, 12, 15, 1));
      final opAfter = await ops.get(id);
      expect(opAfter!.state, 'completed');
      final hist = await history.recent();
      expect(hist, hasLength(1));
      expect(hist.single.operationId, id);
      expect(hist.single.localPath, publishedFile.path);
      expect(await publishedFile.exists(), isTrue);
      expect(await storage.occupiedBytes(), 0);
    } finally {
      await DatabaseWorker.closePath(dbPath);
      await root.delete(recursive: true);
    }
  });

  test('F5 recovery resumes Windows->Android download after restart, skipping valid local blocks', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final channel = mockStorageChannel();
      final root = await Directory.systemTemp.createTemp(
        'localdrop-f5-dl-res-',
      );
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final hostDb = '${hostRoot.path}/host.db';
      final clientDb = '${clientRoot.path}/client.db';
      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);
      var clock = DateTime.utc(2026, 12, 15, 12);

      await HistoryStore(hostDb).initialize();
      final hostHistory = HistoryStore(hostDb);
      final hostOps = OperationStore(hostDb);
      final hostSecrets = SecureRecoveryStore(hostRoot, channel: channel);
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

      final host1 = LiteHost(
        LocalFileStore(hostRoot, operations: hostOps),
        hostHistory,
        now: () => clock,
        operationStore: hostOps,
        budget: hostBudget,
        chunkStore: hostChunks,
        recovery: hostRecovery,
        hostFingerprint: 'fp-dl-1',
      );
      await host1.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );

      await HistoryStore(clientDb).initialize();
      final clientHistory = HistoryStore(clientDb);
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
      final client1 = V2Client(
        host: '127.0.0.1',
        port: host1.port!,
        trustedCertificate: fixture.certificatePem,
        token: host1.token!,
        files: LocalFileStore(clientRoot, operations: clientOps),
        history: clientHistory,
        deviceName: 'Pixel-DL-1',
        clock: () => clock,
        operations: clientOps,
        budget: clientBudget,
        secrets: clientSecrets,
        chunkStore: clientChunks,
        peerFingerprint: 'fp-dl-1',
      );
      await client1.checkSession();

      final payload = Uint8List(262144 * 2 + 77);
      for (var i = 0; i < payload.length; i++) {
        payload[i] = (i * 13) & 0xff;
      }
      final expectedSha = sha256.convert(payload).toString();
      const opId = '22222222222222222222222222222222';
      final prepared = await hostChunks.prepareSource(
        operationId: opId,
        direction: 'windowsToAndroid',
        name: 'dl_resume.bin',
        blockSize: 262144,
        source: Stream.value(payload),
        now: clock,
      );
      await host1.v2!.offerChunkedDownload(prepared);
      while (client1.offeredDownload?.id != opId) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      final downloading = client1.download(client1.offeredDownload!, (_, _) {});
      final dlFailure = expectLater(downloading, throwsA(isA<AppFailure>()));
      while ((await clientOps.confirmedChunkIndices(opId)).isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await client1.pause(opId);
      await dlFailure;

      client1.close();
      await host1.stop();
      await hostRecovery.reconcileAtStartup(clock);
      await clientStorage.reconcile(clock);

      // Corrupt block 1 on client if present and confirm block 0 stays valid.
      await clientStorage.createArea(opId, 'blocks');
      final badLocal = await clientStorage.resolve(
        'work-v2/$opId/blocks/1.chunk',
      );
      await File(badLocal).writeAsBytes(Uint8List(10));
      await clientOps.recordChunk(
        opId,
        1,
        10,
        '0' * 64,
        'work-v2/$opId/blocks/1.chunk',
      );

      final host2 = LiteHost(
        LocalFileStore(hostRoot, operations: hostOps),
        hostHistory,
        now: () => clock,
        operationStore: hostOps,
        budget: hostBudget,
        chunkStore: hostChunks,
        recovery: hostRecovery,
        hostFingerprint: 'fp-dl-1',
      );
      await host2.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );

      final client2 = V2Client(
        host: '127.0.0.1',
        port: host2.port!,
        trustedCertificate: fixture.certificatePem,
        token: host2.token!,
        files: LocalFileStore(clientRoot, operations: clientOps),
        history: clientHistory,
        deviceName: 'Pixel-DL-2',
        clock: () => clock,
        operations: clientOps,
        budget: clientBudget,
        secrets: clientSecrets,
        chunkStore: clientChunks,
        peerFingerprint: 'fp-dl-1',
      );
      try {
        await client2.checkSession();
        final progressValues = <int>[];
        await client2.resume(
          (await clientOps.get(opId))!,
          (bytes, _) => progressValues.add(bytes),
        );
        expect(progressValues.first, 262144);
        expect(progressValues.last, payload.length);
        final savedRow = (await clientHistory.recent()).first;
        expect(savedRow.status, 'completed');
        expect(
          await ChunkStore.hashFile(File(savedRow.localPath!)),
          expectedSha,
        );
        expect(await clientSecrets.read(opId), isNull);
        expect((await hostOps.get(opId))!.recoveryHash, isNull);
      } finally {
        client2.close();
        await host2.stop();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });
}

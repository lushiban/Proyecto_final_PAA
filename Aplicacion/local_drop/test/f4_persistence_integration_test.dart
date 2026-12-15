import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/app.dart';
import 'package:local_drop/app_runtime.dart';
import 'package:local_drop/domain/app_failure.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_host.dart';
import 'package:local_drop/infrastructure/managed_storage.dart';
import 'package:local_drop/infrastructure/operation_store.dart';
import 'package:local_drop/infrastructure/secure_recovery_store.dart';
import 'package:local_drop/infrastructure/storage_budget.dart';
import 'package:local_drop/infrastructure/v2_client.dart';
import 'package:local_drop/presentation/pages/transfers_page.dart';
import 'package:local_drop/protocol/v2/protocol_error.dart';
import 'package:sqlite3/sqlite3.dart';

import 'support/tls_fixtures.dart';

class _RealLoopbackHttp extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'F4 interrupted migration leaves v1 intact and recovers cleanly',
    () async {
      final root = await Directory.systemTemp.createTemp('localdrop-f4-mig-');
      final dbPath = '${root.path}/db.sqlite3';
      try {
        final v1 = sqlite3.open(dbPath);
        v1.execute(
          'CREATE TABLE settings(id INTEGER PRIMARY KEY CHECK(id=1), installation_id TEXT NOT NULL, display_name TEXT NOT NULL)',
        );
        v1.execute("INSERT INTO settings VALUES(1, 'inst-1', 'Equipo')");
        v1.execute(
          '''CREATE TABLE transfers(id INTEGER PRIMARY KEY AUTOINCREMENT,
        operation_id TEXT NOT NULL, direction TEXT NOT NULL, name TEXT NOT NULL,
        size INTEGER NOT NULL, sha256 TEXT NOT NULL, status TEXT NOT NULL,
        bytes INTEGER NOT NULL, started_at TEXT NOT NULL, finished_at TEXT NOT NULL,
        local_path TEXT, error TEXT)''',
        );
        v1.execute(
          "INSERT INTO transfers(operation_id,direction,name,size,sha256,status,bytes,started_at,finished_at) VALUES('op1','androidToWindows','a.bin',1,?,'completed',1,'2026-12-01','2026-12-01')",
          ['0' * 64],
        );
        v1.execute('PRAGMA user_version = 1');
        // Simulate an aborted partial transaction before closing.
        v1.execute('BEGIN IMMEDIATE');
        v1.execute('CREATE TABLE partial_should_rollback(id INTEGER)');
        v1.execute('ROLLBACK');
        v1.close();

        final check = sqlite3.open(dbPath);
        expect(check.select('PRAGMA user_version').single.columnAt(0), 1);
        check.close();

        final history = HistoryStore(dbPath);
        await history.initialize();
        expect((await history.settings()).installationId, 'inst-1');
        expect((await history.recent()).single.name, 'a.bin');
        final rows = await DatabaseWorker.forPath(dbPath)
            .query('PRAGMA user_version');
        expect(rows.single['user_version'], 2);
      } finally {
        await DatabaseWorker.closePath(dbPath);
        await root.delete(recursive: true);
      }
    },
  );

  test('F4 startup reconciles registered temp work while preserving recoverable work and unknown files', () async {
    final root = await Directory.systemTemp.createTemp('localdrop-f4-boot-');
    final dbPath = '${root.path}/localdrop.sqlite3';
    try {
      final history = HistoryStore(dbPath);
      await history.initialize();
      final ops = OperationStore(dbPath);
      final secrets = SecureRecoveryStore(root);
      final storage = ManagedStorage(root, ops, secrets);

      // Register an ephemeral temp dir (simulating interrupted v1 temp work)
      final tempDir = await Directory('${root.path}/temp/source-crash')
          .create(recursive: true);
      await File('${tempDir.path}/snapshot').writeAsBytes([1, 2, 3]);
      await ops.recordAsset('temp/source-crash', 'temp_source');

      // Register a recoverable v2 operation
      const opId = 'cccccccccccccccccccccccccccccccc';
      await ops.create(
        id: opId,
        direction: 'androidToWindows',
        role: 'receiver',
        name: 'keep.bin',
        size: 4,
        sha256: '0' * 64,
        now: DateTime.utc(2026, 12, 15),
        state: 'transferring',
      );
      final v2Area = await storage.createArea(opId, 'blocks');
      // Re-creating the same area is idempotent.
      await storage.createArea(opId, 'blocks');
      await File('${v2Area.path}/0.chunk').writeAsBytes([9, 8, 7, 6]);

      // Unregistered and published paths must survive.
      final published = await File('${root.path}/received/item-1/done.bin')
          .create(recursive: true);
      await published.writeAsBytes([42]);

      final runtime = await AppRuntime.open(
        root: root,
        isWindows: false,
        clock: () => DateTime.utc(2026, 12, 16),
      );
      try {
        expect(await tempDir.exists(), isFalse);
        expect(await File('${v2Area.path}/0.chunk').exists(), isTrue);
        expect(await published.exists(), isTrue);
        expect(runtime.transfers.managedBytes, 4);
        expect(runtime.transfers.recoverableOperations.single.id, opId);
        expect(
          runtime.transfers.recoverableOperations.single.state,
          'interrupted',
        );
      } finally {
        runtime.dispose();
      }
    } finally {
      await DatabaseWorker.closePath(dbPath);
      await root.delete(recursive: true);
    }
  });

  test('F4 budget enforcement, ENOSPC mapping and credential lifecycle across V2Host/V2Client', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final root = await Directory.systemTemp.createTemp('localdrop-f4-cred-');
      final hostRoot = await Directory('${root.path}/host').create();
      final clientRoot = await Directory('${root.path}/client').create();
      final hostDb = '${hostRoot.path}/host.db';
      final clientDb = '${clientRoot.path}/client.db';
      const storageChannel = MethodChannel('localdrop/storage');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var sealedCalls = 0;
      messenger.setMockMethodCallHandler(storageChannel, (call) async {
        final args = call.arguments as Map<Object?, Object?>;
        if (call.method == 'freeBytes') return 10 * 1024 * 1024 * 1024;
        if (call.method == 'seal') {
          sealedCalls++;
          final data = args['data'] as Uint8List;
          // Deterministic reversible test wrapper (distinct from plaintext).
          return Uint8List.fromList([0xAA, ...data.map((b) => b ^ 0x5A)]);
        }
        if (call.method == 'open') {
          final data = args['data'] as Uint8List;
          return Uint8List.fromList(data.skip(1).map((b) => b ^ 0x5A).toList());
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(storageChannel, null),
      );

      final fixture = generateSelfSignedLoopbackFixture();
      final identity = fixture.writeTo(root);
      final hostHistory = HistoryStore(hostDb);
      await hostHistory.initialize();
      final hostOps = OperationStore(hostDb);
      var hostFreeBytes = 10 * 1024 * 1024 * 1024;
      final hostBudget = StorageBudget(
        hostOps,
        hostRoot.path,
        freeBytes: () async => hostFreeBytes,
      );
      final host = LiteHost(
        LocalFileStore(hostRoot, operations: hostOps),
        hostHistory,
        operationStore: hostOps,
        budget: hostBudget,
        hostFingerprint: 'fp-host-1',
      );
      await host.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
        certificatePath: identity.certificatePath,
        keyPath: identity.keyPath,
      );

      final clientHistory = HistoryStore(clientDb);
      await clientHistory.initialize();
      final clientOps = OperationStore(clientDb);
      final clientSecrets = SecureRecoveryStore(
        clientRoot,
        channel: storageChannel,
      );
      final clientBudget = StorageBudget(
        clientOps,
        clientRoot.path,
        freeBytes: () async => 10 * 1024 * 1024 * 1024,
      );
      final client = V2Client(
        host: '127.0.0.1',
        port: host.port!,
        trustedCertificate: fixture.certificatePem,
        token: host.token!,
        files: LocalFileStore(clientRoot, operations: clientOps),
        history: clientHistory,
        deviceName: 'Pixel',
        operations: clientOps,
        budget: clientBudget,
        secrets: clientSecrets,
        peerFingerprint: 'fp-host-1',
      );
      try {
        await client.checkSession();
        final prepared = await client.files.prepareSource(
          'big.bin',
          Stream.value([1, 2, 3, 4]),
        );
        try {
          // Reject acceptance when host storage margin is insufficient.
          hostFreeBytes = StorageBudget.margin + 2;
          final sendLowSpace = client.send(prepared, (_, _) {});
          while (host.v2!.current == null) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          final rejectedOpId = host.v2!.current!.id;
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
          expect(host.v2!.current!.state, TransferState.pending);
          expect((await hostOps.get(rejectedOpId))!.recoveryHash, isNull);
          await host.v2!.decideUpload(false);
          await expectLater(sendLowSpace, throwsA(isA<ProtocolError>()));
          expect((await hostOps.get(rejectedOpId))!.state, 'rejected');
          expect(await clientSecrets.read(rejectedOpId), isNull);

          // Complete upload with sufficient space: credential issued, sealed, then invalidated.
          hostFreeBytes = 10 * 1024 * 1024 * 1024;
          final sendOk = client.send(prepared, (_, _) {});
          while (host.v2!.current?.id == rejectedOpId ||
              host.v2!.current?.state != TransferState.pending) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          final okId = host.v2!.current!.id;
          await host.v2!.decideUpload(true);
          final storedDuringAccept = await hostOps.get(okId);
          expect(storedDuringAccept!.recoveryHash, hasLength(64));
          await sendOk;
          expect(sealedCalls, greaterThanOrEqualTo(1));
          expect((await hostOps.get(okId))!.recoveryHash, isNull);
          expect(await clientSecrets.read(okId), isNull);
        } finally {
          await prepared.dispose();
        }

        // Check ENOSPC mapping never leaks paths.
        final enospc = AppFailure.from(
          const FileSystemException(
            'Write failed',
            'C:\\Users\\secret\\path.bin',
            OSError('No space left on device', 28),
          ),
        );
        expect(enospc.code, 'insufficient_storage');
        expect(enospc.message, isNot(contains('secret')));
      } finally {
        client.close();
        await host.stop();
        await DatabaseWorker.closePath(hostDb);
        await DatabaseWorker.closePath(clientDb);
        await root.delete(recursive: true);
      }
    }, _RealLoopbackHttp());
  });

  test('F4 interrupted credential verifies only with matching fingerprint and active expiry', () async {
    final root = await Directory.systemTemp.createTemp('localdrop-f4-verify-');
    final dbPath = '${root.path}/db.sqlite3';
    try {
      await HistoryStore(dbPath).initialize();
      final ops = OperationStore(dbPath);
      final cred = SecureRecoveryStore.generateCredential();
      final hash = SecureRecoveryStore.credentialHash(cred);
      final now = DateTime.utc(2026, 12, 15);
      const id = 'dddddddddddddddddddddddddddddddd';
      await ops.create(
        id: id,
        direction: 'androidToWindows',
        role: 'receiver',
        name: 'resume.bin',
        size: 1024,
        sha256: '0' * 64,
        now: now,
        state: 'transferring',
      );
      await ops.update(id, {
        'recovery_hash': hash,
        'peer_fingerprint': 'fp-expected',
      });
      await ops.interruptActive(now: now);
      final interrupted = await ops.get(id);
      expect(interrupted!.state, 'interrupted');
      expect(interrupted.consent, isFalse);

      expect(
        await ops.verifyCredential(
          id,
          cred,
          now: now.add(const Duration(days: 1)),
          expectedPeerFingerprint: 'fp-expected',
        ),
        isTrue,
      );
      expect(
        await ops.verifyCredential(
          id,
          cred,
          now: now.add(const Duration(days: 1)),
          expectedPeerFingerprint: 'fp-changed',
        ),
        isFalse,
      );
      expect(
        await ops.verifyCredential(
          id,
          Uint8List(32),
          now: now.add(const Duration(days: 1)),
          expectedPeerFingerprint: 'fp-expected',
        ),
        isFalse,
      );
      expect(
        await ops.verifyCredential(
          id,
          cred,
          now: now.add(const Duration(days: 7)),
          expectedPeerFingerprint: 'fp-expected',
        ),
        isFalse,
      );
    } finally {
      await DatabaseWorker.closePath(dbPath);
      await root.delete(recursive: true);
    }
  });

  testWidgets(
    'F4 TransfersPage displays occupied storage, requires pairing to resume and discards with consent',
    (tester) async {
      late Directory root;
      late AppRuntime runtime;
      const id = 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      await tester.runAsync(
        () => HttpOverrides.runWithHttpOverrides(() async {
          root = await Directory.systemTemp.createTemp('localdrop-f4-ui-');
          final dbPath = '${root.path}/localdrop.sqlite3';
          await HistoryStore(dbPath).initialize();
          final ops = OperationStore(dbPath);
          final storage = ManagedStorage(root, ops, SecureRecoveryStore(root));
          await ops.create(
            id: id,
            direction: 'androidToWindows',
            role: 'receiver',
            name: 'interrupted.bin',
            size: 512,
            sha256: '0' * 64,
            now: DateTime.utc(2026, 12, 15),
            state: 'transferring',
          );
          final area = await storage.createArea(id, 'blocks');
          await File('${area.path}/0.chunk').writeAsBytes(List.filled(128, 1));
          runtime = await AppRuntime.open(
            root: root,
            isWindows: false,
            clock: () => DateTime.utc(2026, 12, 16),
          );
        }, _RealLoopbackHttp()),
      );
      addTearDown(() async {
        await tester.runAsync(() async {
          runtime.dispose();
          await DatabaseWorker.closePath('${root.path}/localdrop.sqlite3');
          await root.delete(recursive: true);
        });
      });

      tester.view.physicalSize = const Size(360, 1000);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(LocalDropApp(runtime: runtime));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transferencias'));
      await tester.pumpAndSettle();

      final transfersScroll = find.descendant(
        of: find.byType(TransfersPage),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Descartar'),
        200,
        scrollable: transfersScroll,
      );
      await tester.ensureVisible(find.text('Operaciones y espacio temporal'));
      await tester.pumpAndSettle();
      expect(find.text('Espacio temporal ocupado: 128 B'), findsOneWidget);
      expect(find.textContaining('interrupted.bin'), findsOneWidget);
      expect(
        find.text(
          'Requiere nuevo emparejamiento y confirmación explícita para reanudar.',
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Confirmar reanudación'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar reanudación'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 40 && find.byType(SnackBar).evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(
        find.text(
          'Vuelve a emparejar los equipos antes de confirmar la reanudación.',
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Descartar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();
      expect(find.text('Descartar operación'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Descartar'));
      await tester.pumpAndSettle();
      for (
        var i = 0;
        i < 100 && runtime.transfers.recoverableOperations.isNotEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(runtime.transfers.recoverableOperations, isEmpty);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(runtime.transfers.recoverableOperations, isEmpty);
      expect(runtime.transfers.managedBytes, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

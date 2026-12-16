import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/app.dart';
import 'package:local_drop/app_runtime.dart';
import 'package:local_drop/domain/app_failure.dart';
import 'package:local_drop/domain/incoming_selection.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/discovery_service.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/operation_store.dart';
import 'package:local_drop/infrastructure/os_integration_bridge.dart';
import 'package:local_drop/infrastructure/selection_inbox.dart';
import 'package:local_drop/infrastructure/transfer_queue.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('F6 SelectionInbox validates per item, caps at 100, and deduplicates importId', () async {
    final root = await Directory.systemTemp.createTemp('localdrop-f6-inbox-');
    try {
      final validFile = File('${root.path}/documento ñá€.txt');
      await validFile.writeAsString('contenido');
      final subDir = await Directory('${root.path}/carpeta').create();
      final missing = File('${root.path}/no_existe.bin');

      final inbox = SelectionInbox();
      final raw = IncomingSelection(
        importId: 'imp-1',
        origin: SelectionOrigin.windowsDrop,
        items: [
          IncomingItem(
            id: 'i1',
            reference: validFile.path,
            displayName: 'documento ñá€.txt',
          ),
          IncomingItem(
            id: 'i2',
            reference: subDir.path,
            displayName: 'carpeta',
          ),
          IncomingItem(
            id: 'i3',
            reference: missing.path,
            displayName: 'no_existe.bin',
          ),
          IncomingItem(
            id: 'i4',
            reference: validFile.path,
            displayName: '../malicioso.txt',
          ),
        ],
      );

      final res = inbox.validateSelection(
        raw,
        maxFileBytes: maximumV2FileBytes,
      );
      expect(res.items, hasLength(4));
      expect(res.items[0].valid, isTrue);
      expect(res.items[0].size, 9);
      expect(res.items[1].valid, isFalse);
      expect(res.items[1].error, contains('carpetas'));
      expect(res.items[2].valid, isFalse);
      expect(res.items[3].valid, isFalse);

      // Re-importing the same importId returns empty list (no duplicate import).
      final dup = inbox.validateSelection(
        raw,
        maxFileBytes: maximumV2FileBytes,
      );
      expect(dup.items, isEmpty);

      // 105-item selection caps at 100 with overflowCount = 5.
      final many = IncomingSelection(
        importId: 'imp-many',
        origin: SelectionOrigin.androidShare,
        items: [
          for (var i = 0; i < 105; i++)
            IncomingItem(
              id: 'm$i',
              reference: 'content://media/item/$i',
              displayName: 'foto_$i.jpg',
              size: 100,
            ),
        ],
      );
      final capped = inbox.validateSelection(
        many,
        maxFileBytes: maximumV2FileBytes,
        inspectLocalFiles: false,
      );
      expect(capped.items, hasLength(100));
      expect(capped.overflowCount, 5);
    } finally {
      await root.delete(recursive: true);
    }
  });

  test('F6 TransferQueue persists, reorders, removes and requires confirmation after restart', () async {
    final root = await Directory.systemTemp.createTemp('localdrop-f6-queue-');
    final dbPath = '${root.path}/localdrop.sqlite3';
    try {
      await HistoryStore(dbPath).initialize();
      final ops = OperationStore(dbPath);
      final queue = TransferQueue(ops);
      final f1 = await File('${root.path}/uno.bin').writeAsBytes([1, 2]);
      final f2 = await File('${root.path}/dos.bin').writeAsBytes([3, 4, 5]);
      final staged = await File('${root.path}/staged.bin').writeAsBytes([6]);

      await queue.enqueueSelection(
        IncomingSelection(
          importId: 'q1',
          origin: SelectionOrigin.windowsSendTo,
          items: [
            IncomingItem(
              id: 'q-1',
              reference: f1.path,
              displayName: 'uno.bin',
              size: 2,
            ),
            IncomingItem(
              id: 'q-2',
              reference: f2.path,
              displayName: 'dos.bin',
              size: 3,
              stagedPath: staged.path,
            ),
          ],
        ),
      );
      expect((await queue.all()).map((e) => e.displayName), [
        'uno.bin',
        'dos.bin',
      ]);

      await queue.reorder(1, 0);
      expect((await queue.all()).map((e) => e.displayName), [
        'dos.bin',
        'uno.bin',
      ]);

      // Removing a staged item deletes only the private staged copy, not external files.
      await queue.remove('q-2');
      expect(await staged.exists(), isFalse);
      expect(await f2.exists(), isTrue);

      // Reopen via AppRuntime -> active queue items require explicit confirmation.
      final runtime = await AppRuntime.open(
        root: root,
        isWindows: false,
        freeBytes: () async => 2 * 1024 * 1024 * 1024,
      );
      try {
        expect(runtime.transfers.queueItems, hasLength(1));
        expect(runtime.transfers.queueNeedsConfirmation, isTrue);
        await expectLater(
          runtime.transfers.prepareNextFromQueue(),
          throwsA(
            isA<AppFailure>().having(
              (e) => e.code,
              'code',
              'queue_needs_confirmation',
            ),
          ),
        );

        await runtime.transfers.confirmQueueContinuation();
        expect(runtime.transfers.queueNeedsConfirmation, isFalse);
        await runtime.transfers.prepareNextFromQueue();
        expect(runtime.transfers.hasPrepared, isTrue);
        expect(runtime.transfers.preparedMetadata!.name, 'uno.bin');
        expect(runtime.transfers.queueItems, isEmpty);
      } finally {
        await runtime.close();
      }
    } finally {
      await DatabaseWorker.closePath(dbPath);
      await root.delete(recursive: true);
    }
  });

  testWidgets(
    'F6 Windows shell integration handles SendTo, Explorer and queue UI without auto-sending',
    (tester) async {
      late Directory root;
      late File sampleFile;
      late File savedFile;
      var sendToRegistered = false;
      String? explorerOpenedPath;
      const shellChannel = MethodChannel('localdrop/shell');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

      late AppRuntime runtime;
      await tester.runAsync(() async {
        root = await Directory.systemTemp.createTemp('localdrop-f6-win-');
        sampleFile = await File('${root.path}/espacio nombre ñ.txt')
            .writeAsString('hola');
        savedFile = await File('${root.path}/received/item-1/guardado.txt')
            .create(recursive: true);
        await savedFile.writeAsString('recibido');

        messenger.setMockMethodCallHandler(shellChannel, (call) async {
          switch (call.method) {
            case 'takeInitialSelection':
              return {
                'importId': 'win-init-1',
                'origin': 'windowsSendTo',
                'overflowCount': 0,
                'items': [
                  {
                    'id': 'w0',
                    'reference': sampleFile.path,
                    'name': 'espacio nombre ñ.txt',
                    'size': 4,
                    'valid': true,
                  },
                  {
                    'id': 'w1',
                    'reference': '${root.path}/carpeta',
                    'name': 'carpeta',
                    'valid': false,
                    'errorCode': 'directory_not_supported',
                  },
                ],
              };
            case 'isSendToRegistered':
              return sendToRegistered;
            case 'registerSendTo':
              sendToRegistered = true;
              return true;
            case 'unregisterSendTo':
              sendToRegistered = false;
              return true;
            case 'showInExplorer':
              final args = call.arguments as Map<Object?, Object?>;
              explorerOpenedPath = args['path'] as String?;
              return true;
          }
          return null;
        });

        final dbPath = '${root.path}/localdrop.sqlite3';
        final history = HistoryStore(dbPath);
        await history.initialize();
        await history.add(
          TransferRecord(
            operationId: 'op-win-1',
            direction: 'androidToWindows',
            name: 'guardado.txt',
            size: 8,
            sha256: '0' * 64,
            status: 'completed',
            bytes: 8,
            startedAt: DateTime.utc(2026, 12, 15),
            finishedAt: DateTime.utc(2026, 12, 15),
            localPath: savedFile.path,
            error: null,
          ),
        );
        runtime = await AppRuntime.open(
          root: root,
          isWindows: true,
          shellChannel: shellChannel,
          discovery: DiscoveryService(platform: DiscoveryPlatform.unsupported),
          freeBytes: () async => 2 * 1024 * 1024 * 1024,
        );
        // Let unawaited importSelection settle.
        for (var i = 0; i < 300 && runtime.transfers.queueItems.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      addTearDown(() async {
        messenger.setMockMethodCallHandler(shellChannel, null);
        await runtime.close();
        await root.delete(recursive: true);
      });

      await tester.pumpWidget(LocalDropApp(runtime: runtime));
      await tester.pumpAndSettle();

      // Banner surfaces queued items without sending automatically.
      expect(find.text('Revisar cola'), findsOneWidget);
      await tester.tap(find.text('Revisar cola'));
      await tester.pumpAndSettle();

      expect(find.text('Cola de envíos (2/100)'), findsOneWidget);
      expect(find.textContaining('espacio nombre ñ.txt'), findsOneWidget);
      expect(
        find.text('No se admiten carpetas en esta versión.'),
        findsOneWidget,
      );

      // Register & unregister SendTo shortcut on Windows.
      await tester.tap(find.text('Integrar en Enviar a de Windows'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 20 && !sendToRegistered; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(sendToRegistered, isTrue);

      await tester.tap(find.text('Integrar en Enviar a de Windows'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 20 && sendToRegistered; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(sendToRegistered, isFalse);
      final stillThere = await tester.runAsync(() => savedFile.exists());
      expect(stillThere, isTrue);

      // History -> Mostrar en el Explorador.
      await tester.tap(find.text('Historial'));
      await tester.pump();
      for (var i = 0; i < 300 && runtime.history.loading; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Mostrar en el Explorador'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mostrar en el Explorador'));
      await tester.pump();
      for (var i = 0; i < 20 && explorerOpenedPath == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(explorerOpenedPath, savedFile.path);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('F6 OsIntegrationBridge handles Android cold/warm share and interrupted notice', () async {
    const shareChannel = MethodChannel('localdrop/share');
    const shareEvents = EventChannel('localdrop/share_events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    messenger.setMockMethodCallHandler(shareChannel, (call) async {
      if (call.method == 'takeInterruptedNotice') return true;
      if (call.method == 'takeInitialSelection') {
        return {
          'importId': 'and-cold-1',
          'origin': 'androidShare',
          'overflowCount': 0,
          'items': [
            {
              'id': 'a0',
              'reference': 'content://media/external/file/42',
              'name': 'foto.jpg',
              'stagedPath': '/data/user/0/localdrop/files/share_inbox/a0.bin',
              'size': 2048,
              'valid': true,
            },
            {
              'id': 'a1',
              'reference': 'content://media/external/file/99',
              'name': 'bloqueado.pdf',
              'valid': false,
              'errorCode': 'provider_unavailable',
            },
          ],
        };
      }
      return null;
    });
    messenger.setMockStreamHandler(
      shareEvents,
      MockStreamHandler.inline(
        onListen: (args, events) {
          events.success({
            'importId': 'and-warm-2',
            'origin': 'androidShare',
            'overflowCount': 0,
            'items': [
              {
                'id': 'w0',
                'reference': 'content://media/external/file/100',
                'name': 'video.mp4',
                'size': 4096,
                'valid': true,
              },
            ],
          });
        },
      ),
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(shareChannel, null);
      messenger.setMockStreamHandler(shareEvents, null);
    });

    final received = <IncomingSelection>[];
    var interruptedNotice = false;
    final bridge = OsIntegrationBridge(
      isWindows: false,
      isAndroid: true,
      inbox: SelectionInbox(),
      shareChannel: shareChannel,
      shareEvents: shareEvents,
    );
    await bridge.start(
      onSelection: received.add,
      onInterruptedImport: () => interruptedNotice = true,
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    bridge.dispose();

    expect(interruptedNotice, isTrue);
    expect(received, hasLength(2));
    expect(received[0].items[0].valid, isTrue);
    expect(received[0].items[1].valid, isFalse);
    expect(received[0].items[1].error, contains('vuelve a compartirlo'));
    expect(received[1].items[0].displayName, 'video.mp4');
  });
}

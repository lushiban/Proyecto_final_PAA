import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/operation_store.dart';
import 'package:local_drop/infrastructure/managed_storage.dart';
import 'package:local_drop/infrastructure/secure_recovery_store.dart';
import 'package:local_drop/infrastructure/storage_budget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late OperationStore operations;
  late ManagedStorage storage;
  final now = DateTime.utc(2026, 12, 15);
  const id = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  setUp(() async {
    root = await Directory.systemTemp.createTemp('localdrop-managed-');
    final history = HistoryStore('${root.path}/db');
    await history.initialize();
    operations = OperationStore(history.path);
    storage = ManagedStorage(root, operations, SecureRecoveryStore(root));
    await operations.create(
      id: id,
      direction: 'androidToWindows',
      role: 'receiver',
      name: 'saved.bin',
      size: 3,
      sha256: '0' * 64,
      now: now,
    );
  });
  tearDown(() async {
    await DatabaseWorker.closePath(operations.path);
    await root.delete(recursive: true);
  });
  test('F4 registered partial survives restart, expires after seven days and keeps published/unregistered files', () async {
    final area = await storage.createArea(id, 'blocks');
    final partial = await File('${area.path}/0.chunk').writeAsBytes([1, 2, 3]);
    final published = await File('${root.path}/published.bin')
        .writeAsBytes([4]);
    final unknown = await Directory('${root.path}/work-v2/${'b' * 32}/blocks')
        .create(recursive: true);
    await File('${unknown.path}/unknown').writeAsBytes([5]);
    await operations.setState(id, 'transferring');
    await storage.reconcile(now.add(const Duration(days: 6)));
    expect((await operations.get(id))!.state, 'interrupted');
    expect(await partial.readAsBytes(), [1, 2, 3]);
    expect(await storage.occupiedBytes(), 3);
    await storage.reconcile(now.add(const Duration(days: 7)));
    expect((await operations.get(id))!.state, 'expired');
    expect(await partial.exists(), isFalse);
    expect(await published.readAsBytes(), [4]);
    expect(await unknown.exists(), isTrue);
  });
  test(
    'F4 missing files and malicious record paths cannot cause outside deletion',
    () async {
      await operations.recordAsset(
        'work-v2/$id/blocks',
        'blocks',
        operationId: id,
      );
      await storage.reconcile(now);
      await expectLater(
        storage.resolve('../outside'),
        throwsA(isA<FileSystemException>()),
      );
      await expectLater(
        storage.resolve('work-v2/$id/blocks/..'),
        throwsA(isA<FileSystemException>()),
      );
      await storage.discard(id);
      expect((await operations.get(id))!.state, 'cancelled');
    },
  );
  test('F4 reservations include double receiver bytes and 512 MiB without overbooking', () async {
    final budget = StorageBudget(
      operations,
      root.path,
      freeBytes: () async => StorageBudget.margin + 8,
    );
    await budget.reserve(id, 3);
    expect((await operations.get(id))!.reservedBytes, 6);
    final other = 'b' * 32;
    await operations.create(
      id: other,
      direction: 'androidToWindows',
      role: 'receiver',
      name: 'next',
      size: 3,
      sha256: '0' * 64,
      now: now,
    );
    await expectLater(budget.reserve(other, 3), throwsA(isA<Exception>()));
    await storage.discard(id);
    await budget.reserve(other, 3);
    expect((await operations.get(other))!.reservedBytes, 6);
  });
  test('F4 secure store fails closed when native key is unavailable and never writes plaintext', () async {
    const channel = MethodChannel('localdrop/storage');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => throw PlatformException(code: 'key_unavailable'),
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final secrets = SecureRecoveryStore(root, channel: channel);
    await expectLater(
      secrets.save(id, Uint8List(32)),
      throwsA(isA<PlatformException>()),
    );
    expect(await Directory('${root.path}/credentials').exists(), isFalse);
    expect(await secrets.read(id), isNull);
  });
}

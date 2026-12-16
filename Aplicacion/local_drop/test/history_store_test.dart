import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:local_drop/infrastructure/history_store.dart';

void main() {
  test('history waits for a concurrent receipt transaction instead of failing locked', () async {
    final root = await Directory.systemTemp.createTemp('history-lock-');
    final store = HistoryStore('${root.path}/history.db');
    await store.initialize();
    final writer = sqlite3.open(store.path);
    try {
      writer.execute('BEGIN EXCLUSIVE');
      final reading = store.recent();
      // Attach error handling before releasing the writer, retaining the failure.
      Object? failure;
      final completed = reading.then(
        (_) {},
        onError: (Object error) {
          failure = error;
        },
      );
      await Future<void>.delayed(const Duration(milliseconds: 500));
      writer.execute('COMMIT');
      await completed;
      expect(failure, isNull);
    } finally {
      writer.close();
      await root.delete(recursive: true);
    }
  });
  test('L-RF-10: average operation rate uses elapsed microseconds', () {
    TransferRecord record(DateTime end) => TransferRecord(
      operationId: 'rate',
      direction: 'androidToWindows',
      name: 'x',
      size: 1000,
      sha256: '0' * 64,
      status: 'completed',
      bytes: 1000,
      startedAt: DateTime.utc(2026),
      finishedAt: end,
      localPath: null,
      error: null,
    );
    expect(
      record(DateTime.utc(2026).add(const Duration(milliseconds: 1500)))
          .averageBytesPerSecond,
      closeTo(666.6667, 0.001),
    );
    expect(record(DateTime.utc(2026)).averageBytesPerSecond, isNull);
  });

  late Directory root;
  setUp(
    () async => root = await Directory.systemTemp.createTemp('ld-db-test-'),
  );
  tearDown(() async => root.delete(recursive: true));

  test('L-AC-01: settings and history persist after reopen', () async {
    final path = '${root.path}${Platform.pathSeparator}history.sqlite3';
    final first = HistoryStore(path);
    await first.initialize();
    final settings = await first.settings();
    expect(settings.installationId, isNotEmpty);
    await first.setDisplayName('Laboratorio');
    await first.add(
      TransferRecord(
        operationId: 'op-1',
        direction: 'androidToWindows',
        name: 'demo.bin',
        size: 3,
        sha256: '0' * 64,
        status: 'completed',
        bytes: 3,
        startedAt: DateTime.utc(2026, 12, 8),
        finishedAt: DateTime.utc(2026, 12, 8),
        localPath: 'private/example',
        error: null,
      ),
    );

    final reopened = HistoryStore(path);
    await reopened.initialize();
    final after = await reopened.settings();
    expect(after.installationId, settings.installationId);
    expect(after.displayName, 'Laboratorio');
    final rows = await reopened.recent();
    expect(rows, hasLength(1));
    expect(rows.single.operationId, 'op-1');
    expect(rows.single.status, 'completed');
  });
}

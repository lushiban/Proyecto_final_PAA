import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/operation_store.dart';
import 'package:local_drop/infrastructure/database_worker.dart';

void main() {
  late Directory root;
  late HistoryStore history;
  late OperationStore operations;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('localdrop-persist-');
    history = HistoryStore('${root.path}/db');
    operations = OperationStore(history.path);
  });
  tearDown(() async {
    await DatabaseWorker.closePath(history.path);
    await root.delete(recursive: true);
  });
  test(
    'F4 additive migration preserves v1 settings and duplicate history rows',
    () async {
      final db = sqlite3.open(history.path);
      db.execute(
        'CREATE TABLE settings(id INTEGER PRIMARY KEY,installation_id TEXT,display_name TEXT)',
      );
      db.execute("INSERT INTO settings VALUES(1,'original','Mi equipo')");
      db.execute(
        'CREATE TABLE transfers(id INTEGER PRIMARY KEY AUTOINCREMENT,operation_id TEXT,direction TEXT,name TEXT,size INTEGER,sha256 TEXT,status TEXT,bytes INTEGER,started_at TEXT,finished_at TEXT,local_path TEXT,error TEXT)',
      );
      for (var i = 0; i < 2; i++) {
        db.execute(
          "INSERT INTO transfers(operation_id,direction,name,size,sha256,status,bytes,started_at,finished_at) VALUES('same','androidToWindows','old',1,?,'completed',1,'2026-12-01','2026-12-01')",
          ['0' * 64],
        );
      }
      db.execute('PRAGMA user_version=1');
      db.close();
      await history.initialize();
      expect((await history.settings()).installationId, 'original');
      expect((await history.settings()).displayName, 'Mi equipo');
      expect((await history.recent()).length, 2);
      final rows = await DatabaseWorker.forPath(history.path)
          .query('PRAGMA user_version');
      expect(rows.single['user_version'], 3);
      expect(await operations.all(), isEmpty);
    },
  );
  test(
    'F4 operations survive reopening and active states become interrupted',
    () async {
      await history.initialize();
      await operations.create(
        id: 'a' * 32,
        direction: 'androidToWindows',
        role: 'receiver',
        name: 'file.bin',
        size: 3,
        sha256: '0' * 64,
        now: DateTime.utc(2026, 12, 15),
      );
      await operations.setState('a' * 32, 'transferring');
      await DatabaseWorker.closePath(history.path);
      await operations.interruptActive();
      final restored = (await operations.all()).single;
      expect(restored.state, 'interrupted');
      expect(restored.name, 'file.bin');
      expect(restored.expiresAt, DateTime.utc(2026, 12, 22));
    },
  );
  test('F4 transaction rolls back all statements and serializes concurrent receipts', () async {
    await history.initialize();
    final worker = DatabaseWorker.forPath(history.path);
    await expectLater(
      worker.transaction([
        DbStatement("UPDATE settings SET display_name='lost'"),
        DbStatement('INSERT INTO missing_table VALUES(1)'),
      ]),
      throwsA(isA<Exception>()),
    );
    expect((await history.settings()).displayName, 'LocalDrop');
    final record = TransferRecord(
      operationId: 'once',
      direction: 'androidToWindows',
      name: 'x',
      size: 0,
      sha256: '0' * 64,
      status: 'completed',
      bytes: 0,
      startedAt: DateTime.utc(2026),
      finishedAt: DateTime.utc(2026),
      localPath: null,
      error: null,
    );
    await Future.wait(List.generate(20, (_) => history.upsert(record)));
    expect((await history.recent()).length, 1);
  });
}

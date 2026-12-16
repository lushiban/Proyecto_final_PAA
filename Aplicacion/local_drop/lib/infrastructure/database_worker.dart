import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart';

class DbStatement {
  const DbStatement(
    this.sql, [
    this.parameters = const [],
    this.returnsRows = false,
  ]);
  final String sql;
  final List<Object?> parameters;
  final bool returnsRows;
}

class DatabaseFailure implements Exception {
  const DatabaseFailure(this.code);
  final int? code;
  @override
  String toString() => 'DatabaseFailure($code)';
}

/// One owner isolate per canonical database path. Each message is a complete,
/// synchronous SQLite transaction. No connection or statement crosses isolates.
/// Connections close between messages so an idle owner holds no filesystem lock.
class DatabaseWorker {
  DatabaseWorker._(this.path);
  final String path;
  static final Map<String, DatabaseWorker> _owners = {};
  static DatabaseWorker forPath(String path) {
    final key = File(path).absolute.uri.normalizePath().toFilePath();
    return _owners.putIfAbsent(key, () => DatabaseWorker._(key));
  }

  Future<SendPort>? _port;
  Future<void> _tail = Future<void>.value();
  bool _closed = false;

  Future<SendPort> _start() async {
    final ready = ReceivePort();
    try {
      await Isolate.spawn(_serve, (path, ready.sendPort));
      final port = await ready.first as SendPort;
      return port;
    } catch (_) {
      _port = null;
      rethrow;
    } finally {
      ready.close();
    }
  }

  Future<List<List<Map<String, Object?>>>> _send(
    List<DbStatement> statements, {
    bool transaction = false,
    String? migrateId,
  }) {
    final completer = Completer<List<List<Map<String, Object?>>>>();
    _tail = Zone.root.run(
      () => _tail.catchError((Object _) {}).then((_) async {
        try {
          if (_closed) throw const DatabaseFailure(null);
          final result = await _retryBusy(
            () => _sendOnce(
              statements,
              transaction: transaction,
              migrateId: migrateId,
            ),
          );
          completer.complete(result);
        } catch (error, stackTrace) {
          completer.completeError(error, stackTrace);
        }
      }),
    );
    return completer.future;
  }

  Future<List<List<Map<String, Object?>>>> _sendOnce(
    List<DbStatement> statements, {
    required bool transaction,
    required String? migrateId,
  }) async {
    final port = await (_port ??= _start());
    final reply = ReceivePort();
    try {
      port.send((reply.sendPort, statements, transaction, migrateId));
      final response = await reply.first;
      if (response is DatabaseFailure) throw response;
      return response as List<List<Map<String, Object?>>>;
    } finally {
      reply.close();
    }
  }

  static Future<T> _retryBusy<T>(Future<T> Function() action) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (true) {
      try {
        return await action();
      } on DatabaseFailure catch (error) {
        final code = error.code;
        if (code == null ||
            !{5, 6}.contains(code & 255) ||
            !DateTime.now().isBefore(deadline)) {
          rethrow;
        }
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    }
  }

  Future<void> initialize(String installationId) async {
    await _send([], migrateId: installationId);
  }

  Future<List<Map<String, Object?>>> query(
    String sql, [
    List<Object?> parameters = const [],
  ]) async => (await _send([DbStatement(sql, parameters, true)])).single;
  Future<void> execute(
    String sql, [
    List<Object?> parameters = const [],
  ]) async {
    await _send([DbStatement(sql, parameters)]);
  }

  Future<List<List<Map<String, Object?>>>> transaction(
    List<DbStatement> statements,
  ) => _send(statements, transaction: true);
  static Future<void> closePath(String path) async {
    final key = File(path).absolute.uri.normalizePath().toFilePath();
    final worker = _owners.remove(key);
    if (worker == null) return;
    worker._closed = true;
    await worker._tail.catchError((Object _) {});
    final pending = worker._port;
    if (pending != null) {
      final reply = ReceivePort();
      try {
        (await pending).send(reply.sendPort);
        await reply.first;
      } finally {
        reply.close();
      }
    }
  }

  static void _serve((String, SendPort) init) {
    final requests = ReceivePort();
    init.$2.send(requests.sendPort);
    requests.listen((dynamic message) {
      if (message is SendPort) {
        requests.close();
        message.send(true);
        return;
      }
      final (reply, statements, transaction, migrateId) =
          message as (SendPort, List<DbStatement>, bool, String?);
      Database? db;
      try {
        db = sqlite3.open(init.$1);
        db.execute('PRAGMA busy_timeout=0');
        db.execute('PRAGMA foreign_keys=ON');
        db.execute('PRAGMA synchronous=FULL');
        if (migrateId != null) _migrate(db, migrateId);
        if (transaction) db.execute('BEGIN IMMEDIATE');
        final output = <List<Map<String, Object?>>>[];
        for (final statement in statements) {
          if (statement.returnsRows) {
            output.add(
              db
                  .select(statement.sql, statement.parameters)
                  .map((row) => Map<String, Object?>.from(row))
                  .toList(),
            );
          } else {
            db.execute(statement.sql, statement.parameters);
            output.add([]);
          }
        }
        if (transaction) db.execute('COMMIT');
        db.close();
        db = null;
        reply.send(output);
      } catch (error) {
        try {
          db?.execute('ROLLBACK');
        } catch (_) {}
        db?.close();
        // No SQL, paths or bound values cross into user-facing errors/logs.
        reply.send(
          DatabaseFailure(error is SqliteException ? error.resultCode : null),
        );
      }
    });
  }

  static void _migrate(Database db, String id) {
    final version = db.select('PRAGMA user_version').single.columnAt(0) as int;
    if (version > 3) throw const DatabaseFailure(null);
    db.execute('BEGIN IMMEDIATE');
    if (version < 1) {
      db.execute(
        'CREATE TABLE settings(id INTEGER PRIMARY KEY CHECK(id=1),installation_id TEXT NOT NULL,display_name TEXT NOT NULL)',
      );
      db.execute(
        '''CREATE TABLE transfers(id INTEGER PRIMARY KEY AUTOINCREMENT,
        operation_id TEXT NOT NULL,direction TEXT NOT NULL,name TEXT NOT NULL,
        size INTEGER NOT NULL,sha256 TEXT NOT NULL,status TEXT NOT NULL,bytes INTEGER NOT NULL,
        started_at TEXT NOT NULL,finished_at TEXT NOT NULL,local_path TEXT,error TEXT)''',
      );
    }
    if (version < 2) {
      db.execute('''CREATE TABLE operations(id TEXT PRIMARY KEY,direction TEXT NOT NULL,role TEXT NOT NULL,
        name TEXT NOT NULL,size INTEGER NOT NULL CHECK(size>=0),sha256 TEXT NOT NULL,state TEXT NOT NULL,
        created_at INTEGER NOT NULL,updated_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,
        manifest TEXT,manifest_digest TEXT,source_rel TEXT,published_rel TEXT,recovery_hash TEXT,
        peer_fingerprint TEXT,reserved_bytes INTEGER NOT NULL DEFAULT 0 CHECK(reserved_bytes>=0),
        consent INTEGER NOT NULL DEFAULT 0,error TEXT)''');
      db.execute('''CREATE TABLE chunks(operation_id TEXT NOT NULL REFERENCES operations(id) ON DELETE CASCADE,
        idx INTEGER NOT NULL CHECK(idx>=0),size INTEGER NOT NULL,sha256 TEXT NOT NULL,path_rel TEXT NOT NULL,
        PRIMARY KEY(operation_id,idx))''');
      db.execute(
        '''CREATE TABLE queue(id TEXT PRIMARY KEY,position INTEGER NOT NULL,origin TEXT NOT NULL,
        reference TEXT NOT NULL,status TEXT NOT NULL,operation_id TEXT,metadata TEXT,error TEXT)''',
      );
      db.execute(
        '''CREATE TABLE receipts(operation_id TEXT NOT NULL,direction TEXT NOT NULL,
        history_id INTEGER NOT NULL REFERENCES transfers(id),PRIMARY KEY(operation_id,direction))''',
      );
      db.execute(
        'INSERT INTO receipts SELECT operation_id,direction,MAX(id) FROM transfers GROUP BY operation_id,direction',
      );
      db.execute(
        '''CREATE TABLE managed_assets(path_rel TEXT PRIMARY KEY,operation_id TEXT,
        kind TEXT NOT NULL,created_at INTEGER NOT NULL,bytes INTEGER NOT NULL DEFAULT 0)''',
      );
      db.execute('PRAGMA user_version=2');
    }
    if (version < 3) {
      db.execute('''CREATE TABLE trusted_devices(device_id TEXT PRIMARY KEY,
        device_name TEXT NOT NULL,token_hash TEXT NOT NULL,
        created_at INTEGER NOT NULL,last_seen_at INTEGER NOT NULL)''');
      db.execute(
        '''CREATE TABLE trusted_hosts(host_fingerprint TEXT PRIMARY KEY,
        device_id TEXT NOT NULL,host_name TEXT NOT NULL,
        certificate_der BLOB NOT NULL,last_ip TEXT NOT NULL,
        last_port INTEGER NOT NULL,updated_at INTEGER NOT NULL)''',
      );
      db.execute('PRAGMA user_version=3');
    }
    db.execute(
      'INSERT OR IGNORE INTO settings(id,installation_id,display_name) VALUES(1,?,?)',
      [id, 'LocalDrop'],
    );
    db.execute('COMMIT');
  }
}

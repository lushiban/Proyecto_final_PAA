import 'dart:isolate';
import 'dart:math';

import 'package:sqlite3/sqlite3.dart';

class LocalSettings {
  const LocalSettings(this.installationId, this.displayName);
  final String installationId;
  final String displayName;
}

class TransferRecord {
  const TransferRecord({
    required this.operationId,
    required this.direction,
    required this.name,
    required this.size,
    required this.sha256,
    required this.status,
    required this.bytes,
    required this.startedAt,
    required this.finishedAt,
    required this.localPath,
    required this.error,
  });

  final String operationId;
  final String direction;
  final String name;
  final int size;
  final String sha256;
  final String status;
  final int bytes;
  final DateTime startedAt;
  final DateTime finishedAt;
  final String? localPath;
  final String? error;

  /// Bytes observed locally divided by the full operation interval. This
  /// includes consent, transfer, integrity checks and confirmation as applicable.
  double? get averageBytesPerSecond {
    final elapsed = finishedAt.difference(startedAt).inMicroseconds;
    if (elapsed <= 0) return null;
    return bytes * Duration.microsecondsPerSecond / elapsed;
  }
}

class HistoryStore {
  const HistoryStore(this.path);
  final String path;

  Future<void> initialize() async {
    final id = List<int>.generate(
      16,
      (_) => Random.secure().nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    final databasePath = path;
    await _retryBusy(
      () => Isolate.run(() {
        final db = _openDatabase(databasePath);
        try {
          final version =
              db.select('PRAGMA user_version').single.columnAt(0) as int;
          if (version > 1) throw StateError('Unsupported database version');
          if (version == 0) {
            db.execute('''CREATE TABLE IF NOT EXISTS settings (
            id INTEGER PRIMARY KEY CHECK(id = 1),
            installation_id TEXT NOT NULL,
            display_name TEXT NOT NULL
          )''');
            db.execute('''CREATE TABLE IF NOT EXISTS transfers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            operation_id TEXT NOT NULL,
            direction TEXT NOT NULL,
            name TEXT NOT NULL,
            size INTEGER NOT NULL,
            sha256 TEXT NOT NULL,
            status TEXT NOT NULL,
            bytes INTEGER NOT NULL,
            started_at TEXT NOT NULL,
            finished_at TEXT NOT NULL,
            local_path TEXT,
            error TEXT
          )''');
            db.execute('PRAGMA user_version = 1');
          }
          db.execute(
            'INSERT OR IGNORE INTO settings (id, installation_id, display_name) VALUES (1, ?, ?)',
            [id, 'LocalDrop'],
          );
        } finally {
          db.close();
        }
      }),
    );
  }

  Future<LocalSettings> settings() async {
    final databasePath = path;
    return _retryBusy(
      () => Isolate.run(() {
        final db = _openDatabase(databasePath);
        try {
          final row = db
              .select(
                'SELECT installation_id, display_name FROM settings WHERE id = 1',
              )
              .single;
          return LocalSettings(
            row['installation_id'] as String,
            row['display_name'] as String,
          );
        } finally {
          db.close();
        }
      }),
    );
  }

  Future<void> setDisplayName(String name) async {
    if (name.trim() != name ||
        name.isEmpty ||
        name.length > 64 ||
        name.codeUnits.any((code) => code < 32)) {
      throw ArgumentError.value(name, 'name');
    }
    final databasePath = path;
    await _retryBusy(
      () => Isolate.run(() {
        final db = _openDatabase(databasePath);
        try {
          db.execute('UPDATE settings SET display_name = ? WHERE id = 1', [
            name,
          ]);
        } finally {
          db.close();
        }
      }),
    );
  }

  Future<void> add(TransferRecord record) async {
    final databasePath = path;
    await _retryBusy(
      () => Isolate.run(() {
        final db = _openDatabase(databasePath);
        try {
          db.execute(
            '''INSERT INTO transfers
          (operation_id, direction, name, size, sha256, status, bytes,
           started_at, finished_at, local_path, error)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
            [
              record.operationId,
              record.direction,
              record.name,
              record.size,
              record.sha256,
              record.status,
              record.bytes,
              record.startedAt.toUtc().toIso8601String(),
              record.finishedAt.toUtc().toIso8601String(),
              record.localPath,
              record.error,
            ],
          );
        } finally {
          db.close();
        }
      }),
    );
  }

  Future<List<TransferRecord>> recent() async {
    final databasePath = path;
    return _retryBusy(
      () => Isolate.run(() {
        final db = _openDatabase(databasePath);
        try {
          return db
              .select('''SELECT operation_id, direction, name, size, sha256,
          status, bytes, started_at, finished_at, local_path, error
          FROM transfers ORDER BY id DESC LIMIT 100''')
              .map(
                (row) => TransferRecord(
                  operationId: row['operation_id'] as String,
                  direction: row['direction'] as String,
                  name: row['name'] as String,
                  size: row['size'] as int,
                  sha256: row['sha256'] as String,
                  status: row['status'] as String,
                  bytes: row['bytes'] as int,
                  startedAt: DateTime.parse(row['started_at'] as String),
                  finishedAt: DateTime.parse(row['finished_at'] as String),
                  localPath: row['local_path'] as String?,
                  error: row['error'] as String?,
                ),
              )
              .toList();
        } finally {
          db.close();
        }
      }),
    );
  }

  /// Reconcile a v2 terminal result without inserting a second history entry.
  /// Legacy duplicate rows, if any, remain intact; only the latest matching row
  /// is updated. F4 adds the persistent operation/receipt constraints.
  Future<void> upsert(TransferRecord record) async {
    final databasePath = path;
    await _retryBusy(
      () => Isolate.run(() {
        final db = _openDatabase(databasePath);
        try {
          db.execute('PRAGMA busy_timeout = 0');
          db.execute('BEGIN IMMEDIATE');
          final existing = db.select(
            'SELECT id FROM transfers WHERE operation_id = ? AND direction = ? ORDER BY id DESC LIMIT 1',
            [record.operationId, record.direction],
          );
          final values = [
            record.name,
            record.size,
            record.sha256,
            record.status,
            record.bytes,
            record.startedAt.toUtc().toIso8601String(),
            record.finishedAt.toUtc().toIso8601String(),
            record.localPath,
            record.error,
          ];
          if (existing.isEmpty) {
            db.execute(
              '''INSERT INTO transfers (name,size,sha256,status,bytes,started_at,finished_at,local_path,error,operation_id,direction)
            VALUES (?,?,?,?,?,?,?,?,?,?,?)''',
              [...values, record.operationId, record.direction],
            );
          } else {
            db.execute(
              '''UPDATE transfers SET name=?,size=?,sha256=?,status=?,bytes=?,started_at=?,finished_at=?,local_path=?,error=? WHERE id=?''',
              [...values, existing.single['id']],
            );
          }
          db.execute('COMMIT');
        } catch (_) {
          try {
            db.execute('ROLLBACK');
          } catch (_) {}
          rethrow;
        } finally {
          db.close();
        }
      }),
    );
  }
}

// Reads and writes can overlap while a receipt is persisted. Every connection
// must honor the bounded lock wait, not only the receipt writer.
Database _openDatabase(String path) {
  final db = sqlite3.open(path);
  db.execute('PRAGMA busy_timeout = 0');
  return db;
}

// Some SQLite builds return BUSY even with busy_timeout. Retry the whole
// rolled-back operation asynchronously, keeping Dart timers responsive.
Future<T> _retryBusy<T>(Future<T> Function() action) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (true) {
    try {
      return await action();
    } on SqliteException catch (error) {
      if (!{5, 6}.contains(error.resultCode & 255) ||
          !DateTime.now().isBefore(deadline)) {
        rethrow;
      }
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
  }
}

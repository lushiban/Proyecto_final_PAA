import 'dart:math';

import 'database_worker.dart';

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
  DatabaseWorker get database => DatabaseWorker.forPath(path);
  Future<void> initialize() async {
    final id = List<int>.generate(
      16,
      (_) => Random.secure().nextInt(256),
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await database.initialize(id);
  }

  Future<LocalSettings> settings() async {
    final row = (await database.query(
      'SELECT installation_id,display_name FROM settings WHERE id=1',
    )).single;
    return LocalSettings(
      row['installation_id'] as String,
      row['display_name'] as String,
    );
  }

  Future<void> setDisplayName(String name) async {
    if (name.trim() != name ||
        name.isEmpty ||
        name.length > 64 ||
        name.codeUnits.any((c) => c < 32)) {
      throw ArgumentError('Invalid name');
    }
    await database.execute('UPDATE settings SET display_name=? WHERE id=1', [
      name,
    ]);
  }

  Future<void> add(TransferRecord record) => upsert(record);
  Future<List<TransferRecord>> recent() async =>
      (await database.query(
            'SELECT * FROM transfers ORDER BY id DESC LIMIT 100',
          ))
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
  Future<void> upsert(TransferRecord record) async {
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
    await database.transaction([
      DbStatement(
        '''INSERT INTO transfers(name,size,sha256,status,bytes,started_at,finished_at,local_path,error,operation_id,direction)
        SELECT ?,?,?,?,?,?,?,?,?,?,? WHERE NOT EXISTS(SELECT 1 FROM receipts WHERE operation_id=? AND direction=?)''',
        [
          ...values,
          record.operationId,
          record.direction,
          record.operationId,
          record.direction,
        ],
      ),
      DbStatement(
        '''INSERT OR IGNORE INTO receipts(operation_id,direction,history_id)
        SELECT operation_id,direction,id FROM transfers WHERE operation_id=? AND direction=? ORDER BY id DESC LIMIT 1''',
        [record.operationId, record.direction],
      ),
      DbStatement(
        '''UPDATE transfers SET name=?,size=?,sha256=?,status=?,bytes=?,started_at=?,finished_at=?,local_path=?,error=?
        WHERE id=(SELECT history_id FROM receipts WHERE operation_id=? AND direction=?)''',
        [...values, record.operationId, record.direction],
      ),
    ]);
  }
}

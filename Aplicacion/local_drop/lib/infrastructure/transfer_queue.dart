import 'dart:convert';
import 'dart:io';

import '../domain/app_failure.dart';
import '../domain/incoming_selection.dart';
import 'database_worker.dart';
import 'operation_store.dart';
import 'selection_inbox.dart';

class QueuedItem {
  const QueuedItem({
    required this.id,
    required this.position,
    required this.origin,
    required this.reference,
    required this.status,
    required this.displayName,
    this.size,
    this.stagedPath,
    this.importId,
    this.operationId,
    this.error,
  });

  final String id;
  final int position;
  final String origin;
  final String reference;
  final String status;
  final String displayName;
  final int? size;
  final String? stagedPath;
  final String? importId;
  final String? operationId;
  final String? error;

  bool get needsConfirmation => status == 'needsConfirmation';
  bool get isPending => status == 'pending';
  bool get isInvalid => status == 'invalid';
}

class TransferQueue {
  TransferQueue(this.operations);

  final OperationStore operations;
  DatabaseWorker get database => operations.database;

  Future<List<QueuedItem>> all() async {
    final rows = await database.query(
      "SELECT * FROM queue WHERE status NOT IN ('completed','cancelled') ORDER BY position ASC",
    );
    return rows.map(_fromRow).toList();
  }

  static QueuedItem _fromRow(Map<String, Object?> row) {
    final metaRaw = row['metadata'] as String?;
    final meta = metaRaw == null
        ? const <String, dynamic>{}
        : jsonDecode(metaRaw) as Map<String, dynamic>;
    return QueuedItem(
      id: row['id'] as String,
      position: row['position'] as int,
      origin: row['origin'] as String,
      reference: row['reference'] as String,
      status: row['status'] as String,
      displayName: meta['displayName'] as String? ?? 'archivo',
      size: meta['size'] as int?,
      stagedPath: meta['stagedPath'] as String?,
      importId: meta['importId'] as String?,
      operationId: row['operation_id'] as String?,
      error: row['error'] as String?,
    );
  }

  Future<int> enqueueSelection(IncomingSelection selection) async {
    if (selection.items.isEmpty) return 0;
    final existing = await all();
    final remaining = maximumQueueItems - existing.length;
    if (remaining <= 0) {
      throw const AppFailure(
        'queue_full',
        'La cola alcanzó el máximo de 100 elementos.',
      );
    }
    var nextPos = existing.isEmpty
        ? 0
        : existing.map((e) => e.position).reduce((a, b) => a > b ? a : b) + 1;
    final toInsert = selection.items.take(remaining).toList();
    final statements = <DbStatement>[];
    for (final item in toInsert) {
      final meta = jsonEncode({
        'displayName': item.displayName,
        if (item.size != null) 'size': item.size,
        if (item.stagedPath != null) 'stagedPath': item.stagedPath,
        'importId': selection.importId,
      });
      statements.add(
        DbStatement(
          '''INSERT OR IGNORE INTO queue(id,position,origin,reference,status,operation_id,metadata,error)
          VALUES(?,?,?,?,?,NULL,?,?)''',
          [
            item.id,
            nextPos++,
            selection.origin.name,
            item.reference,
            item.valid ? 'pending' : 'invalid',
            meta,
            item.error,
          ],
        ),
      );
    }
    await database.transaction(statements);
    if (selection.items.length > remaining || selection.overflowCount > 0) {
      throw const AppFailure(
        'queue_truncated',
        'Se importaron elementos hasta el límite máximo de 100 en cola.',
      );
    }
    return toInsert.length;
  }

  Future<void> remove(String id) async {
    final rows = await database.query('SELECT metadata FROM queue WHERE id=?', [
      id,
    ]);
    if (rows.isNotEmpty) {
      final metaRaw = rows.single['metadata'] as String?;
      if (metaRaw != null) {
        final meta = jsonDecode(metaRaw) as Map<String, dynamic>;
        final staged = meta['stagedPath'] as String?;
        if (staged != null && staged.isNotEmpty) {
          try {
            final file = File(staged);
            if (await file.exists()) await file.delete();
          } catch (_) {}
        }
      }
    }
    await database.execute('DELETE FROM queue WHERE id=?', [id]);
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    final items = await all();
    if (oldIndex < 0 ||
        oldIndex >= items.length ||
        newIndex < 0 ||
        newIndex >= items.length ||
        oldIndex == newIndex) {
      return;
    }
    final moved = items.removeAt(oldIndex);
    items.insert(newIndex, moved);
    await database.transaction([
      for (var i = 0; i < items.length; i++)
        DbStatement('UPDATE queue SET position=? WHERE id=?', [i, items[i].id]),
    ]);
  }

  Future<void> confirmRestartContinuation() => database.execute(
    "UPDATE queue SET status='pending' WHERE status='needsConfirmation'",
  );

  Future<QueuedItem?> nextPending() async {
    final items = await all();
    return items.where((item) => item.isPending).firstOrNull;
  }

  Future<void> markStatus(
    String id,
    String status, {
    String? operationId,
    String? error,
  }) async {
    await database.execute(
      'UPDATE queue SET status=?, operation_id=COALESCE(?, operation_id), error=? WHERE id=?',
      [status, operationId, error, id],
    );
  }
}

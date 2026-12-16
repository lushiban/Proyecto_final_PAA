import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'database_worker.dart';

const terminalOperationStates = {
  'completed',
  'cancelled',
  'expired',
  'rejected',
  'failed',
};

class StoredOperation {
  StoredOperation(this.values);
  final Map<String, Object?> values;
  String get id => values['id'] as String;
  String get name => values['name'] as String;
  int get size => values['size'] as int;
  String get sha256 => values['sha256'] as String;
  String get state => values['state'] as String;
  String get direction => values['direction'] as String;
  String get role => values['role'] as String;
  String? get manifestDigest => values['manifest_digest'] as String?;
  Map<String, dynamic>? get manifest => values['manifest'] == null
      ? null
      : jsonDecode(values['manifest'] as String) as Map<String, dynamic>;
  String? get sourceRel => values['source_rel'] as String?;
  String? get publishedRel => values['published_rel'] as String?;
  String? get recoveryHash => values['recovery_hash'] as String?;
  String? get peerFingerprint => values['peer_fingerprint'] as String?;
  bool get consent => values['consent'] == 1;
  int get reservedBytes => values['reserved_bytes'] as int;
  DateTime get expiresAt => DateTime.fromMillisecondsSinceEpoch(
    values['expires_at'] as int,
    isUtc: true,
  );
}

class OperationStore {
  const OperationStore(this.path);
  final String path;
  DatabaseWorker get database => DatabaseWorker.forPath(path);
  Future<void> create({
    required String id,
    required String direction,
    required String role,
    required String name,
    required int size,
    required String sha256,
    required DateTime now,
    String state = 'preparing',
  }) async {
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(id) ||
        size < 0 ||
        size > 10 * 1024 * 1024 * 1024 ||
        !{'sender', 'receiver'}.contains(role) ||
        !{'androidToWindows', 'windowsToAndroid'}.contains(direction)) {
      throw ArgumentError('Invalid operation');
    }
    await database.execute(
      '''INSERT INTO operations(id,direction,role,name,size,sha256,state,created_at,updated_at,expires_at)
      VALUES(?,?,?,?,?,?,?,?,?,?)''',
      [
        id,
        direction,
        role,
        name,
        size,
        sha256,
        state,
        now.millisecondsSinceEpoch,
        now.millisecondsSinceEpoch,
        now.add(const Duration(days: 7)).millisecondsSinceEpoch,
      ],
    );
  }

  Future<StoredOperation?> get(String id) async {
    final rows = await database.query('SELECT * FROM operations WHERE id=?', [
      id,
    ]);
    return rows.isEmpty ? null : StoredOperation(rows.single);
  }

  Future<List<StoredOperation>> all() async => (await database.query(
    'SELECT * FROM operations ORDER BY created_at DESC',
  )).map(StoredOperation.new).toList();
  Future<void> update(String id, Map<String, Object?> values) async {
    const allowed = {
      'state',
      'updated_at',
      'manifest',
      'manifest_digest',
      'source_rel',
      'published_rel',
      'recovery_hash',
      'peer_fingerprint',
      'reserved_bytes',
      'consent',
      'error',
      'size',
      'sha256',
    };
    if (values.isEmpty || values.keys.any((key) => !allowed.contains(key))) {
      throw ArgumentError('Invalid update');
    }
    await database.execute(
      'UPDATE operations SET ${values.keys.map((key) => '$key=?').join(',')} WHERE id=?',
      [...values.values, id],
    );
  }

  Future<void> setState(String id, String state, {DateTime? now}) =>
      update(id, {
        'state': state,
        'updated_at': (now ?? DateTime.now()).millisecondsSinceEpoch,
        if (state == 'interrupted' || state == 'paused') 'consent': 0,
        if (terminalOperationStates.contains(state) ||
            state == 'confirmationPending') ...{
          'recovery_hash': null,
          'reserved_bytes': 0,
          'consent': 0,
        },
      });
  Future<void> interruptActive({DateTime? now}) => database
      .transaction([
        DbStatement(
          "UPDATE operations SET state='interrupted',consent=0,updated_at=? WHERE state IN ('preparing','pending','accepted','transferring','verifying')",
          [(now ?? DateTime.now()).millisecondsSinceEpoch],
        ),
        const DbStatement(
          "UPDATE queue SET status='needsConfirmation' WHERE status NOT IN ('completed','invalid','cancelled')",
        ),
      ])
      .then((_) {});
  Future<List<StoredOperation>> recoverable() async => (await database.query(
    "SELECT * FROM operations WHERE state IN ('interrupted','paused','pending','accepted','preparing','transferring','verifying') ORDER BY created_at DESC",
  )).map(StoredOperation.new).toList();

  Future<bool> verifyCredential(
    String id,
    Uint8List credential, {
    required DateTime now,
    String? expectedPeerFingerprint,
  }) async {
    if (credential.length != 32) return false;
    final op = await get(id);
    if (op == null ||
        terminalOperationStates.contains(op.state) ||
        op.state == 'confirmationPending' ||
        !now.isBefore(op.expiresAt)) {
      return false;
    }
    final expected = op.recoveryHash;
    if (expected == null || expected.length != 64) return false;
    if (expectedPeerFingerprint != null &&
        op.peerFingerprint != null &&
        op.peerFingerprint != expectedPeerFingerprint) {
      return false;
    }
    final actual = sha256.convert(credential).toString();
    var diff = actual.length ^ expected.length;
    for (var i = 0; i < expected.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<void> recordAsset(
    String relative,
    String kind, {
    String? operationId,
    int bytes = 0,
    DateTime? now,
  }) => database.execute(
    'INSERT INTO managed_assets(path_rel,operation_id,kind,created_at,bytes) VALUES(?,?,?,?,?) ON CONFLICT(path_rel) DO UPDATE SET operation_id=excluded.operation_id,kind=excluded.kind,bytes=excluded.bytes',
    [
      relative,
      operationId,
      kind,
      (now ?? DateTime.now()).millisecondsSinceEpoch,
      bytes,
    ],
  );
  Future<List<Map<String, Object?>>> assets() =>
      database.query('SELECT * FROM managed_assets');
  Future<void> forgetAsset(String path) =>
      database.execute('DELETE FROM managed_assets WHERE path_rel=?', [path]);
  Future<List<Map<String, Object?>>> chunks(String id) => database.query(
    'SELECT * FROM chunks WHERE operation_id=? ORDER BY idx',
    [id],
  );
  Future<List<int>> confirmedChunkIndices(String id) async =>
      (await database.query(
        'SELECT idx FROM chunks WHERE operation_id=? ORDER BY idx',
        [id],
      )).map((row) => row['idx'] as int).toList();

  Future<int> confirmedChunkBytes(String id) async {
    final rows = await database.query(
      'SELECT COALESCE(SUM(size),0) AS total FROM chunks WHERE operation_id=?',
      [id],
    );
    return rows.single['total'] as int;
  }

  Future<void> deleteChunk(String id, int index) => database.execute(
    'DELETE FROM chunks WHERE operation_id=? AND idx=?',
    [id, index],
  );

  Future<void> recordChunk(
    String id,
    int index,
    int size,
    String hash,
    String path,
  ) => database.execute(
    'INSERT INTO chunks(operation_id,idx,size,sha256,path_rel) VALUES(?,?,?,?,?) ON CONFLICT(operation_id,idx) DO UPDATE SET size=excluded.size,sha256=excluded.sha256,path_rel=excluded.path_rel',
    [id, index, size, hash, path],
  );
}

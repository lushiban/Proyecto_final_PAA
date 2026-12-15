import 'dart:io';
import 'dart:typed_data';

import '../protocol/v2/protocol_error.dart';
import '../protocol/v2/transfer_manifest.dart';
import 'chunk_store.dart';
import 'history_store.dart';
import 'managed_storage.dart';
import 'operation_store.dart';
import 'secure_recovery_store.dart';
import 'storage_budget.dart';

class RecoveryService {
  RecoveryService({
    required this.operations,
    required this.storage,
    required this.chunks,
    required this.history,
    required this.secrets,
    this.budget,
  });

  final OperationStore operations;
  final ManagedStorage storage;
  final ChunkStore chunks;
  final HistoryStore history;
  final SecureRecoveryStore secrets;
  final StorageBudget? budget;

  /// Reconciles crashes that happened between renaming a verified assembled
  /// file into `received/` and recording terminal completion in SQLite, before
  /// running general startup state reconciliation.
  Future<void> reconcileAtStartup(DateTime now) async {
    for (final op in await operations.all()) {
      final publishedRel = op.publishedRel;
      if (publishedRel != null &&
          !terminalOperationStates.contains(op.state) &&
          op.state != 'confirmationPending') {
        var reconciled = false;
        try {
          final path = await storage.resolvePublished(publishedRel);
          final file = File(path);
          if (await file.exists() &&
              await file.length() == op.size &&
              await ChunkStore.hashFile(file) == op.sha256) {
            final terminal = op.direction == 'androidToWindows'
                ? 'completed'
                : 'confirmationPending';
            final created = DateTime.fromMillisecondsSinceEpoch(
              op.values['created_at'] as int,
              isUtc: true,
            );
            await history.upsert(
              TransferRecord(
                operationId: op.id,
                direction: op.direction,
                name: op.name,
                size: op.size,
                sha256: op.sha256,
                status: terminal,
                bytes: op.size,
                startedAt: created,
                finishedAt: now.toUtc(),
                localPath: file.path,
                error: null,
              ),
            );
            await operations.setState(op.id, terminal, now: now.toUtc());
            await chunks.cleanupWork(op.id);
            await secrets.delete(op.id);
            reconciled = true;
          }
        } catch (_) {}
        if (!reconciled) {
          await operations.update(op.id, {'published_rel': null});
        }
      }
    }
    await storage.reconcile(now.toUtc());
  }

  /// Validates recovery authorization, manifest integrity, host identity and
  /// revalidates surviving blocks/snapshot before resuming an operation.
  Future<
    ({
      StoredOperation operation,
      TransferManifest manifest,
      List<int> confirmedChunks,
    })
  >
  authorizeHostResume({
    required String operationId,
    required Uint8List credential,
    required String manifestDigest,
    required bool confirm,
    required DateTime now,
    String? expectedPeerFingerprint,
  }) async {
    if (!confirm) {
      throw const ProtocolError(400, 'invalid_request');
    }
    final op = await operations.get(operationId);
    if (op == null) {
      throw const ProtocolError(404, 'not_found');
    }
    if (terminalOperationStates.contains(op.state) ||
        op.state == 'confirmationPending' ||
        !now.toUtc().isBefore(op.expiresAt)) {
      throw const ProtocolError(410, 'operation_expired');
    }
    final rawManifest = op.manifest;
    if (rawManifest == null || op.manifestDigest != manifestDigest) {
      throw const ProtocolError(409, 'manifest_conflict');
    }
    final manifest = TransferManifest.fromJson(rawManifest);
    if (manifest.digest != manifestDigest) {
      throw const ProtocolError(409, 'manifest_conflict');
    }
    if (op.peerFingerprint != null &&
        expectedPeerFingerprint != null &&
        op.peerFingerprint != expectedPeerFingerprint) {
      throw const ProtocolError(409, 'tls_identity');
    }
    final validCredential = await operations.verifyCredential(
      operationId,
      credential,
      now: now.toUtc(),
      expectedPeerFingerprint: expectedPeerFingerprint,
    );
    if (!validCredential) {
      throw const ProtocolError(401, 'unauthorized');
    }
    final receiver = op.role == 'receiver';
    await budget?.reserve(operationId, op.size, receiver: receiver);
    final List<int> confirmed;
    if (receiver) {
      confirmed = await chunks.revalidateChunks(operationId, manifest);
    } else {
      final sourceRel = op.sourceRel;
      if (sourceRel == null) {
        throw const ProtocolError(410, 'operation_expired');
      }
      final sourcePath = await storage.resolve(sourceRel);
      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists() ||
          await sourceFile.length() != manifest.size ||
          await ChunkStore.hashFile(sourceFile) != manifest.sha256) {
        throw const ProtocolError(422, 'integrity_mismatch');
      }
      confirmed = const [];
    }
    await operations.update(operationId, {
      'state': 'transferring',
      'consent': 1,
      'updated_at': now.toUtc().millisecondsSinceEpoch,
    });
    return (
      operation: (await operations.get(operationId))!,
      manifest: manifest,
      confirmedChunks: confirmed,
    );
  }
}

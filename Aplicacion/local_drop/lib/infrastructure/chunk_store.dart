import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/app_failure.dart';
import '../domain/transfer.dart';
import '../protocol/v2/protocol_error.dart';
import '../protocol/v2/transfer_manifest.dart';
import 'managed_storage.dart';
import 'operation_store.dart';
import 'storage_budget.dart';

class _SingleDigestSink implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

class PreparedChunkedSource {
  PreparedChunkedSource({
    required this.operationId,
    required this.snapshotFile,
    required this.manifest,
    required this.storage,
  });

  final String operationId;
  final File snapshotFile;
  final TransferManifest manifest;
  final ManagedStorage storage;

  TransferMetadata get metadata => TransferMetadata(
    name: manifest.name,
    size: manifest.size,
    sha256: manifest.sha256,
    maxBytes: maximumV2FileBytes,
  );

  Stream<List<int>> readChunk(int index) {
    final len = manifest.expectedBlockLength(index);
    final start = index * manifest.blockSize;
    return snapshotFile.openRead(start, start + len);
  }

  Future<void> dispose() => storage.discard(operationId);
}

class ChunkStore {
  ChunkStore(this.storage, this.operations, {this.budget});

  final ManagedStorage storage;
  final OperationStore operations;
  final StorageBudget? budget;

  static Future<String> hashFile(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  Future<PreparedChunkedSource> prepareSource({
    required String operationId,
    required String direction,
    required String name,
    required Stream<List<int>> source,
    int blockSize = defaultV2BlockSize,
    int? declaredSize,
    int maxBytes = maximumV2FileBytes,
    DateTime? now,
    void Function(int bytesPrepared)? onProgress,
  }) async {
    if (!TransferMetadata.isValidName(name)) {
      throw ArgumentError.value(name, 'name', 'Unsafe file name');
    }
    if (!allowedV2BlockSizes.contains(blockSize)) {
      throw ArgumentError.value(blockSize, 'blockSize', 'Unsupported block');
    }
    if (declaredSize != null && (declaredSize < 0 || declaredSize > maxBytes)) {
      throw const AppFailure(
        'too_large',
        'El archivo supera el límite de 10 GiB.',
      );
    }
    final createdAt = (now ?? DateTime.now()).toUtc();
    if (await operations.get(operationId) == null) {
      await operations.create(
        id: operationId,
        direction: direction,
        role: 'sender',
        name: name,
        size: declaredSize != null && declaredSize >= 0
            ? declaredSize.clamp(0, maxBytes)
            : 0,
        sha256: emptySha256,
        now: createdAt,
        state: 'preparing',
      );
    }
    if (budget != null && declaredSize != null && declaredSize >= 0) {
      await budget!.reserve(operationId, declaredSize, receiver: false);
    }

    await storage.createArea(operationId, 'source');
    const sourceRel = 'source/snapshot';
    final fullRel = 'work-v2/$operationId/$sourceRel';
    final snapshotPath = await storage.resolve(fullRel);
    final snapshot = File(snapshotPath);
    final raf = await snapshot.open(mode: FileMode.write);

    final globalOutput = _SingleDigestSink();
    final globalHasher = sha256.startChunkedConversion(globalOutput);
    var blockOutput = _SingleDigestSink();
    var blockHasher = sha256.startChunkedConversion(blockOutput);
    var blockBytes = 0;
    var totalBytes = 0;
    final hashes = <String>[];

    try {
      await for (final chunk in source) {
        if (chunk.isEmpty) continue;
        totalBytes += chunk.length;
        if (totalBytes > maxBytes) {
          throw const AppFailure(
            'too_large',
            'El archivo supera el límite de 10 GiB.',
          );
        }
        await raf.writeFrom(chunk);
        globalHasher.add(chunk);
        var offset = 0;
        while (offset < chunk.length) {
          final remaining = blockSize - blockBytes;
          final take = (chunk.length - offset) < remaining
              ? (chunk.length - offset)
              : remaining;
          final slice = (offset == 0 && take == chunk.length)
              ? chunk
              : chunk.sublist(offset, offset + take);
          blockHasher.add(slice);
          blockBytes += take;
          offset += take;
          if (blockBytes == blockSize) {
            blockHasher.close();
            hashes.add(blockOutput.value.toString());
            blockOutput = _SingleDigestSink();
            blockHasher = sha256.startChunkedConversion(blockOutput);
            blockBytes = 0;
          }
        }
        onProgress?.call(totalBytes);
      }
      await raf.flush();
      await raf.close();
    } on FileSystemException catch (error) {
      try {
        await raf.close();
      } catch (_) {}
      await storage.discard(operationId);
      if (error.osError?.errorCode == 28 || error.osError?.errorCode == 112) {
        throw const AppFailure(
          'insufficient_storage',
          'No hay espacio suficiente en el disco. Libera almacenamiento e inténtalo de nuevo.',
        );
      }
      rethrow;
    } catch (_) {
      try {
        await raf.close();
      } catch (_) {}
      await storage.discard(operationId);
      rethrow;
    }

    if (blockBytes > 0) {
      blockHasher.close();
      hashes.add(blockOutput.value.toString());
    } else {
      blockHasher.close();
    }
    globalHasher.close();

    final manifest = TransferManifest(
      name: name,
      size: totalBytes,
      blockSize: blockSize,
      sha256: globalOutput.value.toString(),
      hashes: hashes,
    );
    if (budget != null) {
      await budget!.reserve(operationId, totalBytes, receiver: false);
    }
    await operations.update(operationId, {
      'size': manifest.size,
      'sha256': manifest.sha256,
      'manifest': manifestJson(manifest),
      'manifest_digest': manifest.digest,
      'source_rel': fullRel,
      'state': 'pending',
      'updated_at': (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch,
    });
    return PreparedChunkedSource(
      operationId: operationId,
      snapshotFile: snapshot,
      manifest: manifest,
      storage: storage,
    );
  }

  /// Moves a locally prepared snapshot from a temporary operation id to the
  /// host-assigned operation id before uploading manifest pages.
  Future<PreparedChunkedSource> rebindOperationId(
    PreparedChunkedSource source,
    String newOperationId, {
    DateTime? now,
  }) async {
    if (source.operationId == newOperationId) return source;
    final oldId = source.operationId;
    await storage.createArea(newOperationId, 'source');
    final newRel = 'work-v2/$newOperationId/source/snapshot';
    final newPath = await storage.resolve(newRel);
    final moved = await source.snapshotFile.rename(newPath);
    if (await operations.get(newOperationId) == null) {
      await operations.create(
        id: newOperationId,
        direction:
            (await operations.get(oldId))?.direction ?? 'androidToWindows',
        role: 'sender',
        name: source.manifest.name,
        size: source.manifest.size,
        sha256: source.manifest.sha256,
        now: (now ?? DateTime.now()).toUtc(),
        state: 'pending',
      );
    }
    await operations.update(newOperationId, {
      'manifest': manifestJson(source.manifest),
      'manifest_digest': source.manifest.digest,
      'source_rel': newRel,
      'updated_at': (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch,
    });
    await storage.discard(oldId);
    return PreparedChunkedSource(
      operationId: newOperationId,
      snapshotFile: moved,
      manifest: source.manifest,
      storage: storage,
    );
  }

  static String manifestJson(TransferManifest manifest) {
    final sb = StringBuffer()
      ..write('{"version":2,"name":')
      ..write(_jsonString(manifest.name))
      ..write(',"size":')
      ..write(manifest.size)
      ..write(',"blockSize":')
      ..write(manifest.blockSize)
      ..write(',"sha256":"')
      ..write(manifest.sha256)
      ..write('","hashes":[');
    for (var i = 0; i < manifest.hashes.length; i++) {
      if (i > 0) sb.write(',');
      sb.write('"${manifest.hashes[i]}"');
    }
    sb.write(']}');
    return sb.toString();
  }

  static String _jsonString(String value) {
    final out = StringBuffer('"');
    for (final rune in value.runes) {
      switch (rune) {
        case 0x22:
          out.write(r'\"');
        case 0x5c:
          out.write(r'\\');
        case 0x08:
          out.write(r'\b');
        case 0x0c:
          out.write(r'\f');
        case 0x0a:
          out.write(r'\n');
        case 0x0d:
          out.write(r'\r');
        case 0x09:
          out.write(r'\t');
        default:
          if (rune < 0x20) {
            out.write('\\u${rune.toRadixString(16).padLeft(4, '0')}');
          } else {
            out.writeCharCode(rune);
          }
      }
    }
    out.write('"');
    return out.toString();
  }

  /// Writes and verifies one chunk. Returns `true` if the block was already
  /// confirmed with identical length and SHA-256 (idempotent retry).
  Future<bool> writeChunk({
    required String operationId,
    required TransferManifest manifest,
    required int index,
    required Stream<List<int>> body,
    int? declaredLength,
    String? expectedSha256,
  }) async {
    if (index < 0 || index >= manifest.blockCount) {
      throw const ProtocolError(400, 'invalid_request');
    }
    final expectedLen = manifest.expectedBlockLength(index);
    final expectedHash = manifest.hashes[index];
    if ((declaredLength != null && declaredLength != expectedLen) ||
        (expectedSha256 != null && expectedSha256 != expectedHash)) {
      throw const ProtocolError(422, 'integrity_mismatch');
    }

    final existingRows = await operations.database.query(
      'SELECT size, sha256, path_rel FROM chunks WHERE operation_id=? AND idx=?',
      [operationId, index],
    );
    if (existingRows.isNotEmpty) {
      final rel = existingRows.single['path_rel'] as String;
      final existingPath = await storage.resolve(rel);
      final existingFile = File(existingPath);
      if (await existingFile.exists() &&
          await existingFile.length() == expectedLen &&
          await hashFile(existingFile) == expectedHash) {
        final (actualLen, actualHash) = await _hashStreamOnly(
          body,
          expectedLen,
        );
        if (actualLen == expectedLen && actualHash == expectedHash) {
          return true;
        }
        throw const ProtocolError(422, 'integrity_mismatch');
      }
      await operations.deleteChunk(operationId, index);
    }

    await storage.createArea(operationId, 'blocks');
    final tmpRel = 'work-v2/$operationId/blocks/$index.tmp';
    final finalRel = 'work-v2/$operationId/blocks/$index.chunk';
    final tmpPath = await storage.resolve(tmpRel);
    final finalPath = await storage.resolve(finalRel);
    final tmpFile = File(tmpPath);
    final raf = await tmpFile.open(mode: FileMode.write);
    final output = _SingleDigestSink();
    final hasher = sha256.startChunkedConversion(output);
    var count = 0;

    try {
      await for (final chunk in body) {
        if (chunk.isEmpty) continue;
        count += chunk.length;
        if (count > expectedLen) {
          throw const ProtocolError(422, 'integrity_mismatch');
        }
        await raf.writeFrom(chunk);
        hasher.add(chunk);
      }
      await raf.flush();
      await raf.close();
      hasher.close();
      if (count != expectedLen || output.value.toString() != expectedHash) {
        throw const ProtocolError(422, 'integrity_mismatch');
      }
      await tmpFile.rename(finalPath);
      await operations.recordChunk(
        operationId,
        index,
        count,
        expectedHash,
        finalRel,
      );
      return false;
    } on FileSystemException catch (error) {
      try {
        await raf.close();
      } catch (_) {}
      if (await tmpFile.exists()) await tmpFile.delete();
      if (error.osError?.errorCode == 28 || error.osError?.errorCode == 112) {
        throw const AppFailure(
          'insufficient_storage',
          'No hay espacio suficiente en el disco.',
        );
      }
      rethrow;
    } catch (_) {
      try {
        await raf.close();
      } catch (_) {}
      if (await tmpFile.exists()) await tmpFile.delete();
      rethrow;
    }
  }

  static Future<(int, String)> _hashStreamOnly(
    Stream<List<int>> body,
    int maxLength,
  ) async {
    final output = _SingleDigestSink();
    final hasher = sha256.startChunkedConversion(output);
    var count = 0;
    await for (final chunk in body) {
      count += chunk.length;
      if (count > maxLength) {
        hasher.close();
        throw const ProtocolError(422, 'integrity_mismatch');
      }
      hasher.add(chunk);
    }
    hasher.close();
    return (count, output.value.toString());
  }

  Future<List<int>> revalidateChunks(
    String operationId,
    TransferManifest manifest,
  ) async {
    final rows = await operations.chunks(operationId);
    final valid = <int>[];
    for (final row in rows) {
      final index = row['idx'] as int;
      final rel = row['path_rel'] as String;
      if (index < 0 ||
          index >= manifest.blockCount ||
          rel != 'work-v2/$operationId/blocks/$index.chunk') {
        await operations.deleteChunk(operationId, index);
        continue;
      }
      try {
        final path = await storage.resolve(rel);
        final file = File(path);
        if (!await file.exists() ||
            await file.length() != manifest.expectedBlockLength(index) ||
            await hashFile(file) != manifest.hashes[index]) {
          if (await file.exists()) await file.delete();
          await operations.deleteChunk(operationId, index);
          continue;
        }
        valid.add(index);
      } catch (_) {
        await operations.deleteChunk(operationId, index);
      }
    }
    valid.sort();
    return valid;
  }

  Future<File> finalizeAndPublish({
    required String operationId,
    required TransferManifest manifest,
    bool Function()? canPublish,
    DateTime? now,
  }) async {
    final confirmed = await revalidateChunks(operationId, manifest);
    if (confirmed.length != manifest.blockCount) {
      throw const ProtocolError(409, 'invalid_state');
    }
    await storage.createArea(operationId, 'assembly');
    final assembledPath = await storage.resolve(
      'work-v2/$operationId/assembly/assembled.bin',
    );
    final assembled = File(assembledPath);
    final raf = await assembled.open(mode: FileMode.write);
    final globalOutput = _SingleDigestSink();
    final globalHasher = sha256.startChunkedConversion(globalOutput);
    var totalBytes = 0;

    try {
      for (var i = 0; i < manifest.blockCount; i++) {
        final chunkPath = await storage.resolve(
          'work-v2/$operationId/blocks/$i.chunk',
        );
        await for (final slice in File(chunkPath).openRead()) {
          totalBytes += slice.length;
          await raf.writeFrom(slice);
          globalHasher.add(slice);
        }
      }
      await raf.flush();
      await raf.close();
      globalHasher.close();
    } on FileSystemException catch (error) {
      try {
        await raf.close();
      } catch (_) {}
      if (await assembled.exists()) await assembled.delete();
      if (error.osError?.errorCode == 28 || error.osError?.errorCode == 112) {
        throw const AppFailure(
          'insufficient_storage',
          'No hay espacio suficiente en el disco.',
        );
      }
      rethrow;
    } catch (_) {
      try {
        await raf.close();
      } catch (_) {}
      if (await assembled.exists()) await assembled.delete();
      rethrow;
    }

    if (totalBytes != manifest.size ||
        globalOutput.value.toString() != manifest.sha256) {
      if (await assembled.exists()) await assembled.delete();
      throw const ProtocolError(422, 'integrity_mismatch');
    }
    if (canPublish != null && !canPublish()) {
      if (await assembled.exists()) await assembled.delete();
      throw const ProtocolError(409, 'invalid_state');
    }

    final itemRelDir = 'received/item-$operationId';
    final publishedRel = '$itemRelDir/${manifest.name}';
    await operations.update(operationId, {
      'published_rel': publishedRel,
      'state': 'verifying',
      'updated_at': (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch,
    });

    final destDir = Directory(
      '${storage.root.path}${Platform.pathSeparator}received${Platform.pathSeparator}item-$operationId',
    );
    await destDir.create(recursive: true);
    final published = await assembled.rename(
      '${destDir.path}${Platform.pathSeparator}${manifest.name}',
    );
    return published;
  }

  /// Removes temporary source, block and assembly files/records without ever
  /// deleting any published file under `received/`.
  Future<void> cleanupWork(String operationId) async {
    for (final asset in await operations.assets()) {
      if (asset['operation_id'] != operationId) continue;
      final relative = asset['path_rel'] as String;
      final path = await storage.resolve(relative);
      final directory = Directory(path);
      if (await directory.exists()) await directory.delete(recursive: true);
      await operations.forgetAsset(relative);
    }
    await operations.database.execute(
      'DELETE FROM chunks WHERE operation_id=?',
      [operationId],
    );
  }
}

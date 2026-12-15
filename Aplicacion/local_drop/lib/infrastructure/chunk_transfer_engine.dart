import 'dart:async';
import 'dart:io';

import '../domain/app_failure.dart';
import '../protocol/v2/protocol_error.dart';
import '../protocol/v2/transfer_manifest.dart';
import 'chunk_store.dart';

class ChunkTransferEngine {
  ChunkTransferEngine({
    required this.openRequest,
    required this.fetchConfirmedChunks,
    required this.pauseRemote,
    required this.now,
    this.maxRetriesPerChunk = 3,
    this.retryDelay = const Duration(milliseconds: 250),
  });

  final Future<HttpClientRequest> Function(String method, String path)
  openRequest;
  final Future<Set<int>> Function(String operationId) fetchConfirmedChunks;
  final Future<void> Function(String operationId) pauseRemote;
  final DateTime Function() now;
  final int maxRetriesPerChunk;
  final Duration retryDelay;

  static bool isTransient(Object error) {
    if (error is SocketException ||
        error is TimeoutException ||
        error is HttpException ||
        error is HandshakeException) {
      return error is! HandshakeException;
    }
    if (error is ProtocolError) {
      return error.status == 408 || error.status >= 500;
    }
    return false;
  }

  Future<void> uploadChunks({
    required PreparedChunkedSource source,
    required void Function(int bytes, int total) onProgress,
    required bool Function() isCancelled,
    required bool Function() isPaused,
  }) async {
    final manifest = source.manifest;
    final confirmed = await fetchConfirmedChunks(source.operationId);
    var completedBytes = _sumConfirmedBytes(manifest, confirmed);
    onProgress(completedBytes, manifest.size);

    for (var i = 0; i < manifest.blockCount; i++) {
      if (confirmed.contains(i)) continue;
      if (isCancelled()) throw const ProtocolError(409, 'cancelled');
      if (isPaused()) {
        throw const AppFailure(
          'transfer_paused',
          'Transferencia pausada. Puedes reanudarla cuando estés listo.',
        );
      }
      await _runWithRetries(
        operationId: source.operationId,
        isCancelled: isCancelled,
        isPaused: isPaused,
        action: () => _uploadSingleChunk(
          source: source,
          index: i,
          isCancelled: isCancelled,
          isPaused: isPaused,
        ),
      );
      confirmed.add(i);
      completedBytes += manifest.expectedBlockLength(i);
      onProgress(completedBytes, manifest.size);
    }
  }

  Future<void> downloadChunks({
    required String operationId,
    required TransferManifest manifest,
    required ChunkStore chunkStore,
    required void Function(int bytes, int total) onProgress,
    required bool Function() isCancelled,
    required bool Function() isPaused,
  }) async {
    final confirmedList = await chunkStore.revalidateChunks(
      operationId,
      manifest,
    );
    final confirmed = confirmedList.toSet();
    var completedBytes = _sumConfirmedBytes(manifest, confirmed);
    onProgress(completedBytes, manifest.size);

    for (var i = 0; i < manifest.blockCount; i++) {
      if (confirmed.contains(i)) continue;
      if (isCancelled()) throw const ProtocolError(409, 'cancelled');
      if (isPaused()) {
        throw const AppFailure(
          'transfer_paused',
          'Transferencia pausada. Puedes reanudarla cuando estés listo.',
        );
      }
      await _runWithRetries(
        operationId: operationId,
        isCancelled: isCancelled,
        isPaused: isPaused,
        action: () => _downloadSingleChunk(
          operationId: operationId,
          manifest: manifest,
          chunkStore: chunkStore,
          index: i,
          isCancelled: isCancelled,
          isPaused: isPaused,
        ),
      );
      confirmed.add(i);
      completedBytes += manifest.expectedBlockLength(i);
      onProgress(completedBytes, manifest.size);
    }
  }

  Future<void> _runWithRetries({
    required String operationId,
    required bool Function() isCancelled,
    required bool Function() isPaused,
    required Future<void> Function() action,
  }) async {
    var attempt = 0;
    while (true) {
      if (isCancelled()) throw const ProtocolError(409, 'cancelled');
      if (isPaused()) {
        throw const AppFailure(
          'transfer_paused',
          'Transferencia pausada. Puedes reanudarla cuando estés listo.',
        );
      }
      try {
        await action();
        return;
      } catch (error) {
        if (isCancelled()) throw const ProtocolError(409, 'cancelled');
        if (isPaused()) {
          throw const AppFailure(
            'transfer_paused',
            'Transferencia pausada. Puedes reanudarla cuando estés listo.',
          );
        }
        if (!isTransient(error) || attempt >= maxRetriesPerChunk) {
          if (isTransient(error)) {
            try {
              await pauseRemote(operationId);
            } catch (_) {}
            throw const AppFailure(
              'transfer_paused',
              'La transferencia se pausó tras varios intentos fallidos. Puedes reanudarla manualmente.',
            );
          }
          rethrow;
        }
        attempt++;
        await Future<void>.delayed(retryDelay * attempt);
      }
    }
  }

  Future<void> _uploadSingleChunk({
    required PreparedChunkedSource source,
    required int index,
    required bool Function() isCancelled,
    required bool Function() isPaused,
  }) async {
    final manifest = source.manifest;
    final len = manifest.expectedBlockLength(index);
    final req = await openRequest(
      'PUT',
      '/localdrop/v2/transfers/${source.operationId}/chunks/$index',
    );
    req.headers.contentType = ContentType.binary;
    req.headers.set('X-Chunk-SHA256', manifest.hashes[index]);
    req.contentLength = len;
    var lastWrite = now();
    final watchdog = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isCancelled() ||
          isPaused() ||
          now().difference(lastWrite) >= const Duration(seconds: 30)) {
        req.abort(TimeoutException('Chunk inactivity'));
      }
    });
    try {
      await req.addStream(
        source.readChunk(index).map((slice) {
          if (isCancelled()) throw const ProtocolError(409, 'cancelled');
          if (isPaused()) {
            throw const AppFailure(
              'transfer_paused',
              'Transferencia pausada. Puedes reanudarla cuando estés listo.',
            );
          }
          lastWrite = now();
          return slice;
        }),
      );
    } finally {
      watchdog.cancel();
    }
    final response = await req.close().timeout(const Duration(seconds: 30));
    await response.drain<void>().timeout(const Duration(seconds: 30));
    if (response.statusCode != HttpStatus.noContent) {
      throw ProtocolError(
        response.statusCode,
        response.statusCode == 422 ? 'integrity_mismatch' : 'unavailable',
      );
    }
  }

  Future<void> _downloadSingleChunk({
    required String operationId,
    required TransferManifest manifest,
    required ChunkStore chunkStore,
    required int index,
    required bool Function() isCancelled,
    required bool Function() isPaused,
  }) async {
    final expectedLen = manifest.expectedBlockLength(index);
    final req = await openRequest(
      'GET',
      '/localdrop/v2/transfers/$operationId/chunks/$index',
    );
    final response = await req.close().timeout(const Duration(seconds: 30));
    if (response.statusCode != HttpStatus.ok ||
        response.contentLength != expectedLen) {
      await response.drain<void>().timeout(const Duration(seconds: 10));
      throw ProtocolError(
        response.statusCode == 200 ? 422 : response.statusCode,
        response.statusCode == 200 ? 'integrity_mismatch' : 'unavailable',
      );
    }
    await chunkStore.writeChunk(
      operationId: operationId,
      manifest: manifest,
      index: index,
      declaredLength: expectedLen,
      expectedSha256: manifest.hashes[index],
      body: response.timeout(const Duration(seconds: 30)).map((slice) {
        if (isCancelled()) throw const ProtocolError(409, 'cancelled');
        if (isPaused()) {
          throw const AppFailure(
            'transfer_paused',
            'Transferencia pausada. Puedes reanudarla cuando estés listo.',
          );
        }
        return slice;
      }),
    );
  }

  static int _sumConfirmedBytes(TransferManifest manifest, Set<int> confirmed) {
    var total = 0;
    for (final index in confirmed) {
      if (index >= 0 && index < manifest.blockCount) {
        total += manifest.expectedBlockLength(index);
      }
    }
    return total;
  }
}

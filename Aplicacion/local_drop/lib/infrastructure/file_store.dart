import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/app_failure.dart';
import '../domain/transfer.dart';
import 'operation_store.dart';

class PreparedFile {
  PreparedFile(this.file, this.metadata, this._directory, {this.onDispose});

  final File file;
  final TransferMetadata metadata;
  final Directory _directory;
  final Future<void> Function()? onDispose;

  Future<void> dispose() async {
    try {
      if (await _directory.exists()) await _directory.delete(recursive: true);
    } finally {
      await onDispose?.call();
    }
  }
}

class LocalFileStore {
  LocalFileStore(this.root, {this.operations});

  final Directory root;
  final OperationStore? operations;

  /// At launch no transfer is active. Remove only work directories created by
  /// this store; published files and unrelated entries are outside this scope.
  Future<void> cleanIncompleteAtStartup() async {
    final tempRoot = Directory('${root.path}${Platform.pathSeparator}temp');
    if (!await tempRoot.exists()) return;
    await for (final entry in tempRoot.list(followLinks: false)) {
      final name = entry.path.split(Platform.pathSeparator).last;
      if (entry is Directory &&
          (name.startsWith('source-') || name.startsWith('receive-'))) {
        await entry.delete(recursive: true);
      }
    }
  }

  Future<PreparedFile> prepareSource(
    String name,
    Stream<List<int>> source,
  ) async {
    // Validate the name before creating private files.
    TransferMetadata(name: name, size: 0, sha256: '0' * 64);
    final tempRoot = Directory('${root.path}${Platform.pathSeparator}temp');
    await tempRoot.create(recursive: true);
    final work = await tempRoot.createTemp('source-');
    final rel = 'temp/${work.path.split(Platform.pathSeparator).last}';
    await operations?.recordAsset(rel, 'temp_source');
    final snapshot = File('${work.path}${Platform.pathSeparator}snapshot');
    try {
      final size = await _writeLimited(snapshot, source);
      final hash = await sha256.bind(snapshot.openRead()).first;
      return PreparedFile(
        snapshot,
        TransferMetadata(name: name, size: size, sha256: '$hash'),
        work,
        onDispose: operations == null
            ? null
            : () => operations!.forgetAsset(rel),
      );
    } catch (_) {
      if (await work.exists()) await work.delete(recursive: true);
      await operations?.forgetAsset(rel);
      rethrow;
    }
  }

  Future<File> receive(
    Stream<List<int>> source,
    TransferMetadata metadata, {
    bool Function()? canPublish,
  }) async {
    final tempRoot = Directory('${root.path}${Platform.pathSeparator}temp');
    await tempRoot.create(recursive: true);
    final work = await tempRoot.createTemp('receive-');
    final rel = 'temp/${work.path.split(Platform.pathSeparator).last}';
    await operations?.recordAsset(rel, 'temp_receive');
    final temporary = File('${work.path}${Platform.pathSeparator}content');
    Directory? finalDirectory;
    try {
      final count = await _writeLimited(temporary, source);
      if (count != metadata.size) {
        throw StateError('Actual length differs from offer');
      }
      final actual = await sha256.bind(temporary.openRead()).first;
      if ('$actual' != metadata.sha256) {
        throw StateError('SHA-256 differs from offer');
      }
      if (canPublish != null && !canPublish()) {
        throw StateError('Operation no longer authorized');
      }
      final receivedRoot = Directory(
        '${root.path}${Platform.pathSeparator}received',
      );
      await receivedRoot.create(recursive: true);
      finalDirectory = await receivedRoot.createTemp('item-');
      final saved = await temporary.rename(
        '${finalDirectory.path}${Platform.pathSeparator}${metadata.name}',
      );
      await work.delete(recursive: true);
      await operations?.forgetAsset(rel);
      return saved;
    } catch (_) {
      if (finalDirectory != null && await finalDirectory.exists()) {
        await finalDirectory.delete(recursive: true);
      }
      if (await work.exists()) await work.delete(recursive: true);
      await operations?.forgetAsset(rel);
      rethrow;
    }
  }

  Future<int> _writeLimited(File destination, Stream<List<int>> source) async {
    var count = 0;
    final sink = destination.openWrite();
    try {
      await sink.addStream(
        source.map((chunk) {
          count += chunk.length;
          if (count > maximumFileBytes) throw StateError('File exceeds 50 MiB');
          return chunk;
        }),
      );
      await sink.flush();
      await sink.close();
      return count;
    } on FileSystemException catch (error) {
      try {
        await sink.close();
      } catch (_) {}
      if (error.osError?.errorCode == 28 || error.osError?.errorCode == 112) {
        throw const AppFailure(
          'insufficient_storage',
          'No hay espacio suficiente en el disco. Libera almacenamiento e inténtalo de nuevo.',
        );
      }
      rethrow;
    } catch (_) {
      try {
        await sink.close();
      } catch (_) {
        // Keep the original stream or cancellation error.
      }
      rethrow;
    }
  }
}

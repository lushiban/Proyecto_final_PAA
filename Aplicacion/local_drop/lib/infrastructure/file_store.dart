import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/transfer.dart';

class PreparedFile {
  PreparedFile(this.file, this.metadata, this._directory);

  final File file;
  final TransferMetadata metadata;
  final Directory _directory;

  Future<void> dispose() async {
    if (await _directory.exists()) await _directory.delete(recursive: true);
  }
}

class LocalFileStore {
  LocalFileStore(this.root);

  final Directory root;

  Future<PreparedFile> prepareSource(
    String name,
    Stream<List<int>> source,
  ) async {
    // Validate the name before creating private files.
    TransferMetadata(name: name, size: 0, sha256: '0' * 64);
    final tempRoot = Directory('${root.path}${Platform.pathSeparator}temp');
    await tempRoot.create(recursive: true);
    final work = await tempRoot.createTemp('source-');
    final snapshot = File('${work.path}${Platform.pathSeparator}snapshot');
    try {
      final size = await _writeLimited(snapshot, source);
      final hash = await sha256.bind(snapshot.openRead()).first;
      return PreparedFile(
        snapshot,
        TransferMetadata(name: name, size: size, sha256: '$hash'),
        work,
      );
    } catch (_) {
      await work.delete(recursive: true);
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
      return saved;
    } catch (_) {
      if (finalDirectory != null && await finalDirectory.exists()) {
        await finalDirectory.delete(recursive: true);
      }
      if (await work.exists()) await work.delete(recursive: true);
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

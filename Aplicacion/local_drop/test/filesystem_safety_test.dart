// L-AC-08: collision, path traversal and a failing destination.
//
// Every test uses its own isolated temporary root and synthetic bytes only.
// The failure case does not touch filesystem permissions or ACLs: it makes
// the store's private work directory unusable by occupying `root/temp` with
// a regular file owned by the test, so the first `create` the store performs
// after validation fails with a real `FileSystemException`. That is
// deterministic on Windows and Linux and runs as an ordinary user or root.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/file_store.dart';

String sha256Of(List<int> bytes) {
  // Small local copy of the known SHA-256 of [1, 2, 3]; for other payloads
  // the store's own snapshot is used as the oracle.
  if (bytes.length == 3 && bytes[0] == 1 && bytes[1] == 2 && bytes[2] == 3) {
    return '039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81';
  }
  throw ArgumentError('Unsupported fixture');
}

String _under(Directory directory, String name) =>
    '${directory.path}${Platform.pathSeparator}$name';

void main() {
  late Directory root;
  setUp(
    () async => root = await Directory.systemTemp.createTemp('ld-ac08-test-'),
  );
  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('same name received twice: both files kept with exact bytes', () async {
    final store = LocalFileStore(root);
    final first = await store.prepareSource(
      'same.bin',
      Stream.value([1, 2, 3]),
    );
    final second = await store.prepareSource(
      'same.bin',
      Stream.value([4, 5, 6]),
    );
    final savedFirst = await store.receive(
      first.file.openRead(),
      first.metadata,
    );
    final savedSecond = await store.receive(
      second.file.openRead(),
      second.metadata,
    );

    expect(savedFirst.path, isNot(savedSecond.path));
    expect(await savedFirst.readAsBytes(), [1, 2, 3]);
    expect(await savedSecond.readAsBytes(), [4, 5, 6]);
    expect(savedFirst.parent.path, isNot(savedSecond.parent.path));

    await first.dispose();
    await second.dispose();
  });

  test('traversal and reserved names are rejected on both stores', () async {
    final store = LocalFileStore(root);
    final badNames = [
      '..${Platform.pathSeparator}escape.bin',
      'a${Platform.pathSeparator}..${Platform.pathSeparator}..'
          '${Platform.pathSeparator}b',
      '${Platform.pathSeparator}abs.bin',
      r'a\b',
      '..',
      'CON.txt',
      'name.',
      ' padded.bin',
    ];
    for (final name in badNames) {
      // Sending side: no private snapshot is created.
      await expectLater(
        store.prepareSource(name, Stream.value([1])),
        throwsArgumentError,
        reason: 'prepareSource accepted $name',
      );
      // Receiving side: metadata constructor rejects it before any write.
      expect(
        () =>
            TransferMetadata(name: name, size: 3, sha256: sha256Of([1, 2, 3])),
        throwsArgumentError,
        reason: 'TransferMetadata accepted $name',
      );
    }
    expect(await Directory(_under(root, 'temp')).exists(), isFalse);
    expect(
      await File('${root.parent.path}${Platform.pathSeparator}escape.bin')
          .exists(),
      isFalse,
    );
  });

  test(
    'failing storage does not publish, keeps prior files, cleans work',
    () async {
      final store = LocalFileStore(root);

      // A previously saved valid file must survive the later failure untouched.
      final priorSource = await store.prepareSource(
        'prior.bin',
        Stream.value([1, 2, 3]),
      );
      final priorSaved = await store.receive(
        priorSource.file.openRead(),
        priorSource.metadata,
      );
      expect(await priorSaved.readAsBytes(), [1, 2, 3]);

      // The confirmed file and the failing receive share the same store.
      await priorSource.dispose();
      await Directory(_under(root, 'temp')).delete(recursive: true);
      final blocker = File(_under(root, 'temp'));
      await blocker.writeAsBytes([0], flush: true);

      Object? caught;
      File? result;
      try {
        result = await store.receive(
          Stream.value([1, 2, 3]),
          TransferMetadata(
            name: 'denied.bin',
            size: 3,
            sha256: sha256Of([1, 2, 3]),
          ),
        );
      } catch (error) {
        caught = error;
      }

      // The store must report a real storage failure, not throw something else
      // and not (silently or otherwise) publish the file.
      expect(caught, isA<FileSystemException>());
      expect(result, isNull);

      // Only the earlier confirmed item remains in the affected store.
      final receivedDir = Directory(_under(root, 'received'));
      final published = await receivedDir.list().toList();
      expect(published, hasLength(1));
      expect(published.single.path, priorSaved.parent.path);

      // The blocker is still the regular file the test created (no work dir).
      expect(FileSystemEntity.isFileSync(blocker.path), isTrue);

      // The previously saved valid file is intact.
      expect(await priorSaved.readAsBytes(), [1, 2, 3]);
    },
  );
}

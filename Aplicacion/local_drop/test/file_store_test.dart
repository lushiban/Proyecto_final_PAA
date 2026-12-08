import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/file_store.dart';

void main() {
  late Directory root;
  setUp(
    () async => root = await Directory.systemTemp.createTemp('ld-file-test-'),
  );
  tearDown(() async => root.delete(recursive: true));

  test('L-AC-06/07: snapshot and verified save, including empty', () async {
    final store = LocalFileStore(root);
    final prepared = await store.prepareSource(
      'demo.bin',
      Stream.value([1, 2, 3]),
    );
    expect(prepared.metadata.size, 3);
    expect(
      prepared.metadata.sha256,
      '039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81',
    );
    final saved = await store.receive(
      prepared.file.openRead(),
      prepared.metadata,
    );
    expect(await saved.exists(), isTrue);
    expect(await saved.readAsBytes(), [1, 2, 3]);
    await prepared.dispose();

    final empty = await store.prepareSource(
      'empty.bin',
      const Stream<List<int>>.empty(),
    );
    final savedEmpty = await store.receive(
      empty.file.openRead(),
      empty.metadata,
    );
    expect(await savedEmpty.length(), 0);
    await empty.dispose();
  });

  test('L-AC-07/08: bad digest is not published', () async {
    final store = LocalFileStore(root);
    final metadata = TransferMetadata(
      name: 'demo.bin',
      size: 3,
      sha256:
          '039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81',
    );
    await expectLater(
      store.receive(Stream.value([3, 2, 1]), metadata),
      throwsStateError,
    );
    final received = Directory('${root.path}${Platform.pathSeparator}received');
    expect(await received.exists(), isFalse);
  });
}

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/app_runtime.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_host.dart';

import 'support/tls_fixtures.dart';

void main() {
  test(
    'F1 separated controllers transfer, review and record in both directions',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'localdrop-controllers-',
      );
      final fixture = generateSelfSignedLoopbackFixture();
      final paths = fixture.writeTo(root);
      final winRoot = await Directory('${root.path}/win').create();
      final files = LocalFileStore(winRoot);
      final store = HistoryStore('${winRoot.path}/history.db');
      await store.initialize();
      final host = LiteHost(files, store);
      final runtime = await AppRuntime.open(
        root: Directory('${root.path}/android'),
        isWindows: false,
      );
      try {
        await host.start(
          address: InternetAddress.loopbackIPv4,
          port: 0,
          certificatePath: paths.certificatePath,
          keyPath: paths.keyPath,
        );
        runtime.connection.trustedCertificate = fixture.certificatePem;
        runtime.connection.setCompatibility(true);
        runtime.connection.confirmFingerprint(true);
        await runtime.connection.connect('127.0.0.1', host.port!, host.token!);
        await runtime.transfers.prepare('review.bin', Stream.value([1, 2, 3]));
        expect(
          host.coordinator.id,
          isNull,
          reason: 'Preparation never sends an offer',
        );
        final sending = runtime.transfers.send();
        final deadline = DateTime.now().add(const Duration(seconds: 5));
        while (host.coordinator.state != TransferState.pending) {
          if (DateTime.now().isAfter(deadline)) throw TimeoutException('offer');
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(await store.recent(), isEmpty);
        host.acceptCurrent();
        await sending;
        expect(runtime.transfers.busy, isFalse);
        expect(runtime.transfers.prepared, isNull);
        expect(runtime.history.records.single.status, 'completed');
        final received = File((await store.recent()).single.localPath!);
        expect(await received.readAsBytes(), [1, 2, 3]);

        await host.offerDownload(
          await files.prepareSource('reverse.bin', Stream.value([4, 5])),
        );
        await runtime.transfers.checkOffer();
        expect(runtime.transfers.remoteOffer!.metadata.name, 'reverse.bin');
        await runtime.transfers.acceptDownload();
        expect(runtime.history.records, hasLength(2));
        final local = runtime.history.records.first;
        expect(await File(local.localPath!).readAsBytes(), [4, 5]);
        expect(runtime.transfers.status, 'Archivo verificado y guardado');
      } finally {
        runtime.dispose();
        await host.stop();
        await root.delete(recursive: true);
      }
    },
  );
}

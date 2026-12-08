// L-AC-03/04/05 representative local HTTPS + SQLite + file flow.
// Uses ephemeral PEM fixtures provided outside Git by the runner.
import 'dart:async';
import 'dart:io';

import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_client.dart';
import 'package:local_drop/infrastructure/lite_host.dart';

Future<void> waitFor(bool Function() predicate) async {
  final deadline = DateTime.now().add(const Duration(seconds: 8));
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      throw TimeoutException('State wait failed');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    throw ArgumentError('Private fixture directory required');
  }
  final fixture = Directory(args.single);
  final root = await Directory.systemTemp.createTemp('ld-flow-');
  final win = LocalFileStore(
    Directory('${root.path}${Platform.pathSeparator}windows'),
  );
  final android = LocalFileStore(
    Directory('${root.path}${Platform.pathSeparator}android'),
  );
  await win.root.create();
  await android.root.create();
  final winDb = HistoryStore(
    '${win.root.path}${Platform.pathSeparator}history.db',
  );
  final androidDb = HistoryStore(
    '${android.root.path}${Platform.pathSeparator}history.db',
  );
  await winDb.initialize();
  await androidDb.initialize();
  final host = LiteHost(win, winDb);
  LiteClient? client;
  try {
    await host.start(
      address: InternetAddress.loopbackIPv4,
      port: 0,
      certificatePath: '${fixture.path}${Platform.pathSeparator}expected.crt',
      keyPath: '${fixture.path}${Platform.pathSeparator}expected.key',
    );
    client = LiteClient(
      host: '127.0.0.1',
      port: host.port!,
      trustedCertificate: await File(
        '${fixture.path}${Platform.pathSeparator}expected.crt',
      ).readAsBytes(),
      token: host.token!,
      files: android,
      history: androidDb,
    );
    await client.checkSession();

    final source = await android.prepareSource(
      'from-android.bin',
      Stream.value(List<int>.generate(128 * 1024, (i) => i % 251)),
    );
    try {
      final sending = client.send(source, (_, _) {});
      await waitFor(() => host.coordinator.state == TransferState.pending);
      if (host.coordinator.direction != TransferDirection.androidToWindows) {
        throw StateError('Wrong upload direction');
      }
      final context = SecurityContext(withTrustedRoots: false)
        ..setTrustedCertificatesBytes(
          await File('${fixture.path}${Platform.pathSeparator}expected.crt')
              .readAsBytes(),
        );
      final direct = HttpClient(context: context);
      direct.findProxy = (_) => 'DIRECT';
      try {
        final bad = await direct.getUrl(
          Uri.parse('https://127.0.0.1:${host.port}/lite/v1/session'),
        );
        bad.headers.set(HttpHeaders.authorizationHeader, 'Bearer wrong');
        final denied = await bad.close();
        await denied.drain<void>();
        if (denied.statusCode != HttpStatus.unauthorized) {
          throw StateError('Wrong token was accepted');
        }
        final premature = await direct.openUrl(
          'PUT',
          Uri.parse(
            'https://127.0.0.1:${host.port}/lite/v1/transfers/${host.coordinator.id}/content',
          ),
        );
        premature.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer ${host.token}',
        );
        premature.contentLength = 0;
        final blocked = await premature.close();
        await blocked.drain<void>();
        if (blocked.statusCode != HttpStatus.conflict) {
          throw StateError('Content was accepted before consent');
        }
      } finally {
        direct.close(force: true);
      }
      stdout.writeln('wrong_token_401=PASS preconsent_content_409=PASS');
      host.acceptCurrent();
      await sending;
      final rows = await winDb.recent();
      if (rows.length != 1 ||
          rows.single.status != 'completed' ||
          rows.single.localPath == null ||
          !await File(rows.single.localPath!).exists()) {
        throw StateError('Windows did not publish and record upload');
      }
      stdout.writeln('android_to_windows_https_sqlite_file=PASS');
    } finally {
      await source.dispose();
    }

    final back = await win.prepareSource(
      'from-windows.bin',
      Stream.value([4, 5, 6]),
    );
    await host.offerDownload(back);
    final offer = await client.current();
    if (offer == null ||
        offer.direction != TransferDirection.windowsToAndroid) {
      throw StateError('Android did not see download offer');
    }
    final received = await client.download(offer, (_, _) {});
    if (!await received.exists() ||
        (await received.readAsBytes()).join(',') != '4,5,6') {
      throw StateError('Android did not receive exact bytes');
    }
    final windowsRows = await winDb.recent();
    final androidRows = await androidDb.recent();
    if (windowsRows.first.direction !=
            TransferDirection.windowsToAndroid.name ||
        windowsRows.first.status != 'completed' ||
        androidRows.first.direction !=
            TransferDirection.windowsToAndroid.name ||
        androidRows.first.status != 'completed') {
      throw StateError('Download receipt/history mismatch');
    }
    stdout.writeln('windows_to_android_https_sqlite_file=PASS');

    final cancelledSource = await win.prepareSource(
      'cancelled.bin',
      Stream.value(List<int>.generate(2 * 1024 * 1024, (i) => i % 251)),
    );
    await host.offerDownload(cancelledSource);
    final cancelledOffer = await client.current();
    if (cancelledOffer == null) throw StateError('Cancel offer missing');
    var cancellationRequested = false;
    try {
      await client.download(cancelledOffer, (_, _) {
        if (!cancellationRequested) {
          cancellationRequested = true;
          unawaited(client!.cancel(cancelledOffer.id));
        }
      });
      throw StateError('Cancelled download was published');
    } on StateError catch (error) {
      if (error.message == 'Cancelled download was published') rethrow;
    }
    final cancelledRows = await androidDb.recent();
    if (!cancellationRequested ||
        cancelledRows.first.operationId != cancelledOffer.id ||
        cancelledRows.first.status != 'cancelled' ||
        cancelledRows.first.localPath != null) {
      throw StateError('Cancelled download was recorded as complete');
    }
    stdout.writeln('cancelled_download_not_published=PASS');
  } finally {
    client?.close();
    await host.stop();
    await root.delete(recursive: true);
  }
}

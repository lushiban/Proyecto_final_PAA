import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/app.dart';
import 'package:local_drop/app_runtime.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_host.dart';

import 'support/tls_fixtures.dart';

// Flutter widget tests normally replace every HttpClient with an HTTP 400
// implementation. This override uses Dart's real transport for loopback only.
class RealLoopbackHttp extends HttpOverrides {}

void main() {
  testWidgets(
    'F2 automatic request is visible and requires explicit UI consent',
    (tester) async {
      late Directory root;
      late LiteHost host;
      late AppRuntime runtime;
      await tester.runAsync(
        () => HttpOverrides.runWithHttpOverrides(() async {
          root = await Directory.systemTemp.createTemp('localdrop-offer-ui-');
          final fixture = generateSelfSignedLoopbackFixture();
          final identity = fixture.writeTo(root);
          final history = HistoryStore('${root.path}/host.db');
          await history.initialize();
          host = LiteHost(LocalFileStore(root), history);
          await host.start(
            address: InternetAddress.loopbackIPv4,
            port: 0,
            certificatePath: identity.certificatePath,
            keyPath: identity.keyPath,
          );
          runtime = await AppRuntime.open(
            root: Directory('${root.path}/client'),
            isWindows: false,
            freeBytes: () async => 10 * 1024 * 1024 * 1024,
          );
          runtime.connection.trustedCertificate = fixture.certificatePem;
          runtime.connection.confirmFingerprint(true);
          await runtime.connection.connect(
            '127.0.0.1',
            host.port!,
            host.token!,
          );
          await host.v2!.offerDownload(
            await host.files.prepareSource('visible.bin', Stream.value([7, 8])),
          );
          final deadline = DateTime.now().add(const Duration(seconds: 5));
          while (runtime.transfers.remoteOffer == null) {
            if (DateTime.now().isAfter(deadline)) {
              throw TimeoutException('UI offer');
            }
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        }, RealLoopbackHttp()),
      );
      addTearDown(() async {
        await tester.runAsync(() async {
          await runtime.close();
          await host.stop();
          await DatabaseWorker.closePath('${root.path}/host.db');
          await root.delete(recursive: true);
        });
      });
      tester.view.physicalSize = const Size(360, 1000);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(LocalDropApp(runtime: runtime));
      await tester.pumpAndSettle();
      expect(find.text('Revisar solicitud'), findsOneWidget);
      expect(host.v2!.current!.state, TransferState.pending);
      expect(host.v2!.current!.bytes, 0);
      await tester.tap(find.text('Revisar solicitud'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('visible.bin'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('visible.bin'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Aceptar y guardar'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Aceptar y guardar'));
        final deadline = DateTime.now().add(const Duration(seconds: 8));
        while (runtime.transfers.busy ||
            host.v2!.current!.state != TransferState.completed) {
          if (DateTime.now().isAfter(deadline)) {
            throw TimeoutException('UI download');
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await runtime.history.reload();
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(runtime.history.records.single.status, 'completed');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

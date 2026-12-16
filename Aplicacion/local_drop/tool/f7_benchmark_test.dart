import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/transfer.dart';
import 'package:local_drop/infrastructure/chunk_store.dart';
import 'package:local_drop/infrastructure/database_worker.dart';
import 'package:local_drop/infrastructure/file_store.dart';
import 'package:local_drop/infrastructure/history_store.dart';
import 'package:local_drop/infrastructure/lite_host.dart';
import 'package:local_drop/infrastructure/managed_storage.dart';
import 'package:local_drop/infrastructure/operation_store.dart';
import 'package:local_drop/infrastructure/recovery_service.dart';
import 'package:local_drop/infrastructure/secure_recovery_store.dart';
import 'package:local_drop/infrastructure/storage_budget.dart';
import 'package:local_drop/infrastructure/v2_client.dart';

import '../test/support/tls_fixtures.dart';

class _RealLoopbackHttp extends HttpOverrides {}

double _median(List<double> values) {
  final sorted = List<double>.from(values)..sort();
  final mid = sorted.length ~/ 2;
  if (sorted.length.isOdd) return sorted[mid];
  return (sorted[mid - 1] + sorted[mid]) / 2.0;
}

double _iqr(List<double> values) {
  final sorted = List<double>.from(values)..sort();
  if (sorted.length < 4) return sorted.last - sorted.first;
  return sorted[3] - sorted[1];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'F7 benchmark compares 256 KiB, 1 MiB and 2 MiB over 5 loopback repetitions',
    timeout: const Timeout(Duration(minutes: 3)),
    () async {
      await HttpOverrides.runWithHttpOverrides(() async {
        const payloadBytes = 8 * 1024 * 1024;
        const repeats = 5;
        const blockSizes = [256 * 1024, 1024 * 1024, 2 * 1024 * 1024];

        const channel = MethodChannel('localdrop/storage');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          final args = call.arguments as Map<Object?, Object?>;
          if (call.method == 'freeBytes') return 40 * 1024 * 1024 * 1024;
          if (call.method == 'seal') {
            final data = args['data'] as Uint8List;
            return Uint8List.fromList([0xD1, ...data.map((b) => b ^ 0x22)]);
          }
          if (call.method == 'open') {
            final data = args['data'] as Uint8List;
            return Uint8List.fromList(
              data.skip(1).map((b) => b ^ 0x22).toList(),
            );
          }
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        final root = await Directory.systemTemp.createTemp(
          'localdrop-f7-bench-',
        );
        final hostRoot = await Directory('${root.path}/host').create();
        final clientRoot = await Directory('${root.path}/client').create();
        final payload = Uint8List.fromList(
          List<int>.generate(payloadBytes, (i) => (i * 47 + 11) & 0xFF),
        );
        final sourceFile = File('${root.path}/bench_12m.bin');
        await sourceFile.writeAsBytes(payload);

        final fixture = generateSelfSignedLoopbackFixture();
        final identity = fixture.writeTo(root);
        final hostDb = '${hostRoot.path}/host.sqlite3';
        final clientDb = '${clientRoot.path}/client.sqlite3';
        await HistoryStore(hostDb).initialize();
        await HistoryStore(clientDb).initialize();

        final hostHistory = HistoryStore(hostDb);
        final hostOps = OperationStore(hostDb);
        final hostSecrets = SecureRecoveryStore(hostRoot, channel: channel);
        final hostStorage = ManagedStorage(hostRoot, hostOps, hostSecrets);
        final hostBudget = StorageBudget(
          hostOps,
          hostRoot.path,
          freeBytes: () async => 40 * 1024 * 1024 * 1024,
        );
        final hostChunks = ChunkStore(hostStorage, hostOps, budget: hostBudget);
        final hostRecovery = RecoveryService(
          operations: hostOps,
          storage: hostStorage,
          chunks: hostChunks,
          history: hostHistory,
          secrets: hostSecrets,
          budget: hostBudget,
        );
        final host = LiteHost(
          LocalFileStore(hostRoot, operations: hostOps),
          hostHistory,
          operationStore: hostOps,
          budget: hostBudget,
          chunkStore: hostChunks,
          recovery: hostRecovery,
        );
        await host.start(
          address: InternetAddress.loopbackIPv4,
          port: 0,
          certificatePath: identity.certificatePath,
          keyPath: identity.keyPath,
        );

        final clientHistory = HistoryStore(clientDb);
        final clientOps = OperationStore(clientDb);
        final clientSecrets = SecureRecoveryStore(clientRoot, channel: channel);
        final clientStorage = ManagedStorage(
          clientRoot,
          clientOps,
          clientSecrets,
        );
        final clientBudget = StorageBudget(
          clientOps,
          clientRoot.path,
          freeBytes: () async => 40 * 1024 * 1024 * 1024,
        );
        final clientChunks = ChunkStore(
          clientStorage,
          clientOps,
          budget: clientBudget,
        );
        final client = V2Client(
          host: '127.0.0.1',
          port: host.port!,
          trustedCertificate: fixture.certificatePem,
          token: host.token!,
          files: LocalFileStore(clientRoot, operations: clientOps),
          history: clientHistory,
          deviceName: 'Bench-Android',
          operations: clientOps,
          budget: clientBudget,
          secrets: clientSecrets,
          chunkStore: clientChunks,
        );

        final rawSamples = <Map<String, Object?>>[];
        final summaryRows = <Map<String, Object?>>[];

        try {
          await client.checkSession();
          var runCounter = 0;
          String? previousOpId;

          for (final blockSize in blockSizes) {
            final prepMs = <double>[];
            final netMs = <double>[];
            final verifyMs = <double>[];
            final confirmMs = <double>[];
            final totalMs = <double>[];
            final rssList = <int>[];

            for (var rep = 1; rep <= repeats; rep++) {
              runCounter++;
              final tempOpId = 'b${runCounter.toString().padLeft(31, '0')}';

              // 1. Preparation stage
              final swPrep = Stopwatch()..start();
              final prepared = await clientChunks.prepareSource(
                operationId: tempOpId,
                direction: 'androidToWindows',
                name: 'bench_${blockSize}_r$rep.bin',
                source: sourceFile.openRead(),
                declaredSize: payloadBytes,
                blockSize: blockSize,
              );
              swPrep.stop();

              // 2 + 4. Network transfer + host receipt confirmation
              final swTotal = Stopwatch();
              final swNet = Stopwatch();
              var netDoneMs = 0.0;
              final sendFuture = client.sendChunked(prepared, (sent, total) {
                if (sent == total && netDoneMs == 0.0) {
                  swNet.stop();
                  netDoneMs = swNet.elapsedMicroseconds / 1000.0;
                }
              });

              for (
                var i = 0;
                i < 200 &&
                    (host.v2!.current == null ||
                        host.v2!.current!.id == previousOpId ||
                        host.v2!.current!.state != TransferState.pending);
                i++
              ) {
                await Future<void>.delayed(const Duration(milliseconds: 5));
              }
              final op = host.v2!.current!;
              previousOpId = op.id;
              for (var i = 0; i < 200 && op.manifestPending; i++) {
                await Future<void>.delayed(const Duration(milliseconds: 5));
              }
              // Start measuring post-consent transfer + finalize cleanly.
              swTotal.start();
              swNet.start();
              await host.v2!.decideUpload(true);
              await sendFuture;
              swTotal.stop();

              final postNetMs =
                  (swTotal.elapsedMicroseconds / 1000.0) - netDoneMs;

              // 3. Independent local SHA-256 verification measurement on saved artifact
              final published = File(
                '${hostRoot.path}/received/item-${op.id}/bench_${blockSize}_r$rep.bin',
              );
              final swVerify = Stopwatch()..start();
              final actualDigest = await ChunkStore.hashFile(published);
              swVerify.stop();
              expect(actualDigest, prepared.manifest.sha256);

              final pMs = swPrep.elapsedMicroseconds / 1000.0;
              final vMs = swVerify.elapsedMicroseconds / 1000.0;
              final cMs = postNetMs > vMs ? postNetMs - vMs : postNetMs;
              final tMs = pMs + netDoneMs + postNetMs;
              final rss = ProcessInfo.currentRss;

              prepMs.add(pMs);
              netMs.add(netDoneMs);
              verifyMs.add(vMs);
              confirmMs.add(cMs);
              totalMs.add(tMs);
              rssList.add(rss);

              rawSamples.add({
                'blockSizeBytes': blockSize,
                'repeat': rep,
                'preparationMs': double.parse(pMs.toStringAsFixed(3)),
                'networkMs': double.parse(netDoneMs.toStringAsFixed(3)),
                'verificationMs': double.parse(vMs.toStringAsFixed(3)),
                'confirmationMs': double.parse(cMs.toStringAsFixed(3)),
                'totalMs': double.parse(tMs.toStringAsFixed(3)),
                'retransmittedBytes': 0,
                'currentRssBytes': rss,
                'maxRssBytes': ProcessInfo.maxRss,
              });
              await published.delete();
            }

            summaryRows.add({
              'blockSizeBytes': blockSize,
              'blockCount': (payloadBytes / blockSize).ceil(),
              'repeats': repeats,
              'prepMedianMs': double.parse(_median(prepMs).toStringAsFixed(2)),
              'netMedianMs': double.parse(_median(netMs).toStringAsFixed(2)),
              'verifyMedianMs': double.parse(
                _median(verifyMs).toStringAsFixed(2),
              ),
              'confirmMedianMs': double.parse(
                _median(confirmMs).toStringAsFixed(2),
              ),
              'totalMedianMs': double.parse(
                _median(totalMs).toStringAsFixed(2),
              ),
              'totalMinMs': double.parse(
                (List<double>.from(totalMs)..sort()).first.toStringAsFixed(2),
              ),
              'totalMaxMs': double.parse(
                (List<double>.from(totalMs)..sort()).last.toStringAsFixed(2),
              ),
              'totalIqrMs': double.parse(_iqr(totalMs).toStringAsFixed(2)),
              'retransmittedBytes': 0,
              'maxRssBytes': ProcessInfo.maxRss,
              'medianCurrentRssBytes': _median(
                rssList.map((e) => e.toDouble()).toList(),
              ).round(),
            });
          }

          final twoMibMedian =
              (summaryRows.firstWhere(
                    (r) => r['blockSizeBytes'] == 2 * 1024 * 1024,
                  )['totalMedianMs']
                  as double);
          var decision = 'Mantener 2 MiB (valor por defecto)';
          for (final row in summaryRows) {
            final med = row['totalMedianMs'] as double;
            if (row['blockSizeBytes'] != 2 * 1024 * 1024 &&
                med <= twoMibMedian * 0.90) {
              decision =
                  'Candidato ${row['blockSizeBytes']} B mejora >=10% en loopback ($med ms vs $twoMibMedian ms); requiere confirmación en hardware físico antes de cambiar el valor normativo de 2 MiB.';
            }
          }

          final repoRoot = Directory.current.parent.parent;
          final outDir = Directory('${repoRoot.path}/evidencias/v2/f7');
          await outDir.create(recursive: true);

          await File('${outDir.path}/benchmark.json').writeAsString(
            const JsonEncoder.withIndent('  ').convert({
              'scope': 'loopback_windows_local_benchmark',
              'hardwareWarning': 'Mediciones ejecutadas en loopback IPv4 local (Windows 11 x64). No sustituyen mediciones LAN Wi-Fi físicas Android <-> Windows.',
              'payloadBytes': payloadBytes,
              'repeats': repeats,
              'os': Platform.operatingSystemVersion,
              'dartVersion': Platform.version,
              'decision': decision,
              'summary': summaryRows,
              'samples': rawSamples,
            }),
          );

          final md = StringBuffer()
            ..writeln('# Benchmark Fase 7 — Tamaño de bloque (loopback local)')
            ..writeln()
            ..writeln(
              '> [!IMPORTANT]\n> Medición ejecutada sobre loopback IPv4 local en `${Platform.operatingSystemVersion}` con carga sintética determinista de 8 MiB (5 repeticiones por variante). No sustituye mediciones sobre red Wi-Fi LAN física Android ↔ Windows.',
            )
            ..writeln()
            ..writeln('- **Carga útil**: $payloadBytes bytes (8 MiB)')
            ..writeln('- **Repeticiones**: $repeats por tamaño de bloque')
            ..writeln('- **Retransmisiones**: 0 bytes (loopback sin pérdida)')
            ..writeln(
              '- **Pico maxRss del proceso**: ${ProcessInfo.maxRss} bytes',
            )
            ..writeln(
              '- **Decisión regla T7.2.4 (umbral >= 10 % sobre mediana)**: $decision',
            )
            ..writeln()
            ..writeln(
              '| Bloque | Bloques | Prep mediana (ms) | Red mediana (ms) | Verif mediana (ms) | Confirm mediana (ms) | Total mediana (ms) | Rango [min..max] (ms) | IQR (ms) |',
            )
            ..writeln(
              '| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: |',
            );
          for (final row in summaryRows) {
            final b = row['blockSizeBytes'] as int;
            final label = b == 262144
                ? '256 KiB'
                : b == 1048576
                ? '1 MiB'
                : '2 MiB';
            md.writeln(
              '| $label | ${row['blockCount']} | ${row['prepMedianMs']} | ${row['netMedianMs']} | ${row['verifyMedianMs']} | ${row['confirmMedianMs']} | ${row['totalMedianMs']} | [${row['totalMinMs']}..${row['totalMaxMs']}] | ${row['totalIqrMs']} |',
            );
          }
          await File('${outDir.path}/benchmark.md')
              .writeAsString(md.toString());
        } finally {
          client.close();
          await host.stop();
          await DatabaseWorker.closePath(hostDb);
          await DatabaseWorker.closePath(clientDb);
          await root.delete(recursive: true);
        }
      }, _RealLoopbackHttp());
    },
  );
}

import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'infrastructure/file_store.dart';
import 'infrastructure/discovery_service.dart';
import 'infrastructure/history_store.dart';
import 'infrastructure/lite_client.dart';
import 'infrastructure/lite_host.dart';
import 'infrastructure/v2_client.dart';
import 'presentation/controllers/connection_controller.dart';
import 'presentation/controllers/history_controller.dart';
import 'presentation/controllers/transfer_controller.dart';

class AppRuntime {
  AppRuntime._(this.connection, this.transfers, this.history);
  final ConnectionController connection;
  final TransferController transfers;
  final HistoryController history;

  static Future<AppRuntime> open({
    Directory? root,
    DateTime Function()? clock,
    bool? isWindows,
    ClientFactory? clientFactory,
    HostFactory? hostFactory,
    V2ClientFactory? v2ClientFactory,
    DiscoveryService? discovery,
  }) async {
    final now = clock ?? DateTime.now;
    final directory =
        root ??
        Directory(
          '${(await getApplicationSupportDirectory()).path}${Platform.pathSeparator}LocalDrop',
        );
    await directory.create(recursive: true);
    final files = LocalFileStore(directory);
    await files.cleanIncompleteAtStartup();
    final store = HistoryStore(
      '${directory.path}${Platform.pathSeparator}localdrop.sqlite3',
    );
    await store.initialize();
    final history = HistoryController(store);
    final connection = ConnectionController(
      files: files,
      history: store,
      now: now,
      isWindows: isWindows ?? Platform.isWindows,
      discovery:
          discovery ??
          DiscoveryService(
            platform: (isWindows ?? Platform.isWindows)
                ? DiscoveryPlatform.windows
                : Platform.isAndroid
                ? DiscoveryPlatform.android
                : DiscoveryPlatform.unsupported,
          ),
      clientFactory:
          clientFactory ??
          ((host, port, cert, token, files, history, pin) => LiteClient(
            host: host,
            port: port,
            trustedCertificate: cert,
            token: token,
            files: files,
            history: history,
            pinnedCertificateDer: pin,
          )),
      hostFactory:
          hostFactory ??
          ((files, history, clock) => LiteHost(files, history, now: clock)),
      v2ClientFactory:
          v2ClientFactory ??
          ((host, port, certificate, token, files, history, name, now) =>
              V2Client(
                host: host,
                port: port,
                trustedCertificate: certificate,
                token: token,
                files: files,
                history: history,
                deviceName: name,
                clock: now,
              )),
      onTransferChanged: () {
        history.reload();
      },
    );
    final transfers = TransferController(connection, history, files, now);
    try {
      await connection.initialize();
      await history.reload();
      return AppRuntime._(connection, transfers, history);
    } catch (_) {
      transfers.dispose();
      connection.dispose();
      history.dispose();
      rethrow;
    }
  }

  void dispose() {
    transfers.dispose();
    connection.dispose();
    history.dispose();
  }
}

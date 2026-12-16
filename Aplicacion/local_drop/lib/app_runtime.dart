import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'infrastructure/chunk_store.dart';
import 'infrastructure/database_worker.dart';
import 'infrastructure/discovery_service.dart';
import 'infrastructure/file_store.dart';
import 'infrastructure/history_store.dart';
import 'infrastructure/lite_client.dart';
import 'infrastructure/lite_host.dart';
import 'infrastructure/managed_storage.dart';
import 'infrastructure/operation_store.dart';
import 'infrastructure/os_integration_bridge.dart';
import 'infrastructure/recovery_service.dart';
import 'infrastructure/secure_recovery_store.dart';
import 'infrastructure/selection_inbox.dart';
import 'infrastructure/storage_budget.dart';
import 'infrastructure/transfer_queue.dart';
import 'infrastructure/trusted_device_store.dart';
import 'infrastructure/v2_client.dart';
import 'presentation/controllers/connection_controller.dart';
import 'presentation/controllers/history_controller.dart';
import 'presentation/controllers/transfer_controller.dart';

class AppRuntime {
  AppRuntime._(
    this.connection,
    this.transfers,
    this.history,
    this.operations,
    this.storage,
    this.budget,
    this.secrets,
    this.chunkStore,
    this.recovery,
    this.trustedDevices,
    this._dbPath,
  );
  final ConnectionController connection;
  final TransferController transfers;
  final HistoryController history;
  final OperationStore operations;
  final ManagedStorage storage;
  final StorageBudget budget;
  final SecureRecoveryStore secrets;
  final ChunkStore chunkStore;
  final RecoveryService recovery;
  final TrustedDeviceStore trustedDevices;
  final String _dbPath;

  static Future<AppRuntime> open({
    Directory? root,
    DateTime Function()? clock,
    bool? isWindows,
    ClientFactory? clientFactory,
    HostFactory? hostFactory,
    V2ClientFactory? v2ClientFactory,
    DiscoveryService? discovery,
    Future<int> Function()? freeBytes,
    MethodChannel? storageChannel,
    MethodChannel? shareChannel,
    EventChannel? shareEvents,
    MethodChannel? shellChannel,
  }) async {
    final now = clock ?? DateTime.now;
    final directory =
        root ??
        Directory(
          '${(await getApplicationSupportDirectory()).path}${Platform.pathSeparator}LocalDrop',
        );
    await directory.create(recursive: true);
    final dbPath =
        '${directory.path}${Platform.pathSeparator}localdrop.sqlite3';
    final store = HistoryStore(dbPath);
    await store.initialize();
    final operations = OperationStore(dbPath);
    final secrets = SecureRecoveryStore(directory, channel: storageChannel);
    final trustedDevices = TrustedDeviceStore(dbPath, secrets: secrets);
    final storage = ManagedStorage(directory, operations, secrets);
    final budget = StorageBudget(
      operations,
      directory.path,
      freeBytes: freeBytes,
    );
    final chunkStore = ChunkStore(storage, operations, budget: budget);
    final recovery = RecoveryService(
      operations: operations,
      storage: storage,
      chunks: chunkStore,
      history: store,
      secrets: secrets,
      budget: budget,
    );
    await recovery.reconcileAtStartup(now().toUtc());
    final files = LocalFileStore(directory, operations: operations);
    final windowsMode = isWindows ?? Platform.isWindows;
    final androidMode = !windowsMode && Platform.isAndroid;
    final inbox = SelectionInbox();
    final queue = TransferQueue(operations);
    final osBridge = OsIntegrationBridge(
      isWindows: windowsMode,
      isAndroid: androidMode,
      inbox: inbox,
      shareChannel: shareChannel,
      shareEvents: shareEvents,
      shellChannel: shellChannel,
    );
    final history = HistoryController(store, osBridge: osBridge);
    final connection = ConnectionController(
      files: files,
      history: store,
      now: now,
      isWindows: isWindows ?? Platform.isWindows,
      trustedStore: trustedDevices,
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
          ((files, history, clock) => LiteHost(
            files,
            history,
            now: clock,
            operationStore: operations,
            budget: budget,
            trustedDevices: trustedDevices,
            chunkStore: chunkStore,
            recovery: recovery,
          )),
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
                operations: operations,
                budget: budget,
                secrets: secrets,
                chunkStore: chunkStore,
              )),
      onTransferChanged: () {
        history.reload();
      },
    );
    final transfers = TransferController(
      connection,
      history,
      files,
      now,
      storage: storage,
      operations: operations,
      secrets: secrets,
      chunkStore: chunkStore,
      inbox: inbox,
      queue: queue,
      osBridge: osBridge,
    );
    try {
      await connection.initialize();
      await history.reload();
      await transfers.refreshManagedOperations();
      await transfers.refreshQueue();
      await osBridge.start(
        onSelection: (selection) => unawaited(
          transfers.importSelection(selection).catchError((Object _) {}),
        ),
        onInterruptedImport: () {
          transfers.interruptedShareImport = true;
        },
      );
      return AppRuntime._(
        connection,
        transfers,
        history,
        operations,
        storage,
        budget,
        secrets,
        chunkStore,
        recovery,
        trustedDevices,
        dbPath,
      );
    } catch (_) {
      transfers.dispose();
      connection.dispose();
      history.dispose();
      unawaited(DatabaseWorker.closePath(dbPath));
      rethrow;
    }
  }

  Future<void> close() async {
    await transfers.close();
    transfers.dispose();
    await connection.close();
    connection.dispose();
    history.dispose();
    await DatabaseWorker.closePath(_dbPath);
  }

  void dispose() {
    final runningHost = connection.host;
    transfers.dispose();
    connection.dispose();
    history.dispose();
    if (runningHost == null) {
      unawaited(DatabaseWorker.closePath(_dbPath));
    } else {
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 50))
            .then((_) => DatabaseWorker.closePath(_dbPath)),
      );
    }
  }
}

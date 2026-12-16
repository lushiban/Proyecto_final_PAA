import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../domain/app_failure.dart';
import '../../domain/incoming_selection.dart';
import '../../domain/transfer.dart';
import '../../infrastructure/chunk_store.dart';
import '../../infrastructure/file_store.dart';
import '../../infrastructure/lite_client.dart';
import '../../infrastructure/managed_storage.dart';
import '../../infrastructure/operation_store.dart';
import '../../infrastructure/os_integration_bridge.dart';
import '../../infrastructure/secure_recovery_store.dart';
import '../../infrastructure/selection_inbox.dart';
import '../../infrastructure/session_service.dart';
import '../../infrastructure/transfer_queue.dart';
import '../../infrastructure/v2_client.dart';
import '../../protocol/v2/protocol_error.dart';
import 'connection_controller.dart';
import 'history_controller.dart';

class TransferController extends ChangeNotifier {
  TransferController(
    this.connection,
    this.history,
    this.files,
    this.now, {
    this.storage,
    this.operations,
    this.secrets,
    this.chunkStore,
    this.inbox,
    this.queue,
    this.osBridge,
  }) {
    connection.addListener(_changed);
  }
  final ConnectionController connection;
  final HistoryController history;
  final LocalFileStore files;
  final DateTime Function() now;
  final ManagedStorage? storage;
  final OperationStore? operations;
  final SecureRecoveryStore? secrets;
  final ChunkStore? chunkStore;
  final SelectionInbox? inbox;
  final TransferQueue? queue;
  final OsIntegrationBridge? osBridge;
  PreparedFile? prepared;
  PreparedChunkedSource? preparedChunked;
  RemoteOffer? remoteOffer;
  String status = 'Selecciona un archivo para revisar antes de enviarlo';
  bool busy = false;
  bool preparing = false;
  bool _disposed = false;
  bool _closed = false;
  int progressBytes = 0;
  int progressTotal = 0;
  int prepareProgressBytes = 0;
  DateTime? _started;
  int _samples = 0;
  int managedBytes = 0;
  List<StoredOperation> recoverableOperations = const [];
  List<QueuedItem> queueItems = const [];
  bool sendToRegistered = false;
  bool interruptedShareImport = false;
  String? _activeQueueId;
  Future<void>? _refreshingOps;
  Future<void>? _refreshingQueue;
  (String?, TransferState?)? _lastHostOpSnapshot;

  bool get queueNeedsConfirmation => queueItems.any((e) => e.needsConfirmation);

  TransferMetadata? get preparedMetadata =>
      preparedChunked?.metadata ?? prepared?.metadata;
  bool get hasPrepared => prepared != null || preparedChunked != null;

  bool get occupied => busy || preparing || connection.hostBusy;
  double? get bytesPerSecond {
    final started = _started;
    if (!busy || started == null || _samples < 2) return null;
    final seconds = now().difference(started).inMilliseconds / 1000;
    return seconds < 1 || progressBytes == 0 ? null : progressBytes / seconds;
  }

  Duration? get remaining {
    final rate = bytesPerSecond;
    return rate == null
        ? null
        : Duration(seconds: ((progressTotal - progressBytes) / rate).ceil());
  }

  void _changed() {
    final client = connection.client;
    if (client is V2Client) remoteOffer = client.offeredDownload;
    if (client == null) remoteOffer = null;
    if (connection.isWindows && !_disposed) {
      final snapshot = (connection.host?.v2?.current?.id, connection.hostState);
      if (snapshot != _lastHostOpSnapshot) {
        _lastHostOpSnapshot = snapshot;
        unawaited(refreshManagedOperations());
      }
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> prepare(
    String name,
    Stream<List<int>> bytes, {
    int? declaredSize,
  }) async {
    if (occupied) {
      throw const AppFailure(
        'busy',
        'Termina la operación activa antes de elegir otro archivo.',
      );
    }
    preparing = true;
    prepareProgressBytes = 0;
    status = 'Preparando copia privada y verificando integridad';
    _changed();
    try {
      if (!connection.compatibilityMode && chunkStore != null) {
        final result = await chunkStore!.prepareSource(
          operationId: randomHex(16),
          direction: connection.isWindows
              ? 'windowsToAndroid'
              : 'androidToWindows',
          name: name,
          source: bytes,
          declaredSize: declaredSize,
          now: now(),
          onProgress: (preparedBytes) {
            prepareProgressBytes = preparedBytes;
            _changed();
          },
        );
        if (_disposed) {
          await result.dispose();
          return;
        }
        await prepared?.dispose();
        await preparedChunked?.dispose();
        prepared = null;
        if (_disposed) {
          await result.dispose();
          return;
        }
        preparedChunked = result;
        status = 'Revisa el archivo antes de ofrecerlo al otro equipo';
        await refreshManagedOperations();
      } else {
        final result = await files.prepareSource(name, bytes);
        if (_disposed) {
          await result.dispose();
          return;
        }
        await prepared?.dispose();
        await preparedChunked?.dispose();
        preparedChunked = null;
        if (_disposed) {
          await result.dispose();
          return;
        }
        prepared = result;
        status = 'Revisa el archivo antes de ofrecerlo al otro equipo';
      }
    } catch (error) {
      status = AppFailure.from(error).message;
      rethrow;
    } finally {
      preparing = false;
      _changed();
    }
  }

  Future<void> pickSource() async {
    final chosen = await FilePicker.pickFile(dialogTitle: 'Elegir un archivo');
    if (chosen == null || _disposed) return;
    final length = chosen.lengthSync() ?? await chosen.length();
    final limit = connection.compatibilityMode
        ? maximumFileBytes
        : maximumV2FileBytes;
    if (length != null && length > limit) {
      throw AppFailure(
        'file_too_large',
        connection.compatibilityMode
            ? 'El modo compatible admite archivos de hasta 50 MiB.'
            : 'LocalDrop admite archivos de hasta 10 GiB.',
      );
    }
    await prepare(chosen.name, chosen.readAsByteStream(), declaredSize: length);
  }

  Future<void> discard() async {
    if (occupied) return;
    final source = prepared;
    final chunked = preparedChunked;
    prepared = null;
    preparedChunked = null;
    await source?.dispose();
    await chunked?.dispose();
    await refreshManagedOperations();
    status = 'Selección descartada';
    _changed();
  }

  void _progress(int bytes, int total) {
    _started ??= now();
    _samples++;
    progressBytes = bytes;
    progressTotal = total;
    status = bytes == total
        ? 'Verificando y esperando confirmación'
        : 'Transfiriendo archivo';
    _changed();
  }

  void _begin(int total) {
    busy = true;
    progressBytes = 0;
    progressTotal = total;
    _started = null;
    _samples = 0;
    _changed();
  }

  Future<void> refreshQueue() {
    final q = queue;
    if (q == null || _disposed) return Future.value();
    return _refreshingQueue ??= () async {
      try {
        final items = await q.all();
        if (_disposed) return;
        queueItems = List.unmodifiable(items);
        if (osBridge != null && osBridge!.isWindows) {
          sendToRegistered = await osBridge!.isSendToRegistered();
        }
        _changed();
      } catch (_) {}
    }().whenComplete(() => _refreshingQueue = null);
  }

  Future<void> importSelection(IncomingSelection raw) async {
    final box = inbox;
    final q = queue;
    if (box == null || q == null || _disposed) return;
    final limit = connection.compatibilityMode
        ? maximumFileBytes
        : maximumV2FileBytes;
    final validated = box.validateSelection(raw, maxFileBytes: limit);
    if (validated.items.isEmpty) return;
    await q.enqueueSelection(validated);
    status = 'Elementos añadidos a la cola. Revísalos antes de ofrecer cada archivo.';
    await refreshQueue();
  }

  Future<void> pickMultipleToQueue() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Añadir archivos a la cola',
    );
    if (picked.isEmpty || _disposed) return;
    final importId = randomHex(16);
    final items = <IncomingItem>[];
    for (var i = 0; i < picked.length; i++) {
      final f = picked[i];
      final path = f.path;
      if (path == null) {
        items.add(
          IncomingItem(
            id: '${importId}_$i',
            reference: f.name,
            displayName: f.name,
            valid: false,
            error: 'Este selector no proporcionó una ruta directa; usa "Elegir un archivo" individual.',
          ),
        );
      } else {
        items.add(
          IncomingItem(
            id: '${importId}_$i',
            reference: path,
            displayName: f.name,
            size: f.lengthSync(),
          ),
        );
      }
    }
    await importSelection(
      IncomingSelection(
        importId: importId,
        origin: SelectionOrigin.picker,
        items: items,
      ),
    );
  }

  Future<void> prepareNextFromQueue() async {
    final q = queue;
    if (q == null || occupied || hasPrepared) return;
    if (queueNeedsConfirmation) {
      throw const AppFailure(
        'queue_needs_confirmation',
        'Confirma la continuación de la cola tras el reinicio antes de preparar el siguiente archivo.',
      );
    }
    final next = await q.nextPending();
    if (next == null) return;
    final path = next.stagedPath ?? next.reference;
    final file = File(path);
    if (!await file.exists()) {
      await q.markStatus(
        next.id,
        'invalid',
        error: 'El archivo ya no está disponible.',
      );
      await refreshQueue();
      throw const AppFailure(
        'file_missing',
        'El siguiente archivo de la cola ya no existe.',
      );
    }
    await q.markStatus(next.id, 'preparing');
    _activeQueueId = next.id;
    try {
      await prepare(
        next.displayName,
        file.openRead(),
        declaredSize: await file.length(),
      );
      await q.remove(next.id);
      _activeQueueId = null;
      await refreshQueue();
    } catch (error) {
      _activeQueueId = null;
      await q.markStatus(
        next.id,
        'invalid',
        error: AppFailure.from(error).message,
      );
      await refreshQueue();
      rethrow;
    }
  }

  Future<void> removeQueueItem(String id) async {
    if (queue == null) return;
    await queue!.remove(id);
    await refreshQueue();
  }

  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    if (queue == null) return;
    await queue!.reorder(oldIndex, newIndex);
    await refreshQueue();
  }

  Future<void> confirmQueueContinuation() async {
    if (queue == null) return;
    await queue!.confirmRestartContinuation();
    status = 'Cola confirmada; prepara y envía un archivo a la vez.';
    await refreshQueue();
  }

  Future<void> toggleSendTo(bool register) async {
    if (osBridge == null || !osBridge!.isWindows) return;
    final ok = register
        ? await osBridge!.registerSendTo()
        : await osBridge!.unregisterSendTo();
    if (!ok) {
      throw const AppFailure(
        'shell_error',
        'No se pudo actualizar el acceso directo en Enviar a.',
      );
    }
    sendToRegistered = register;
    status = register
        ? 'Acceso directo añadido a Enviar a del usuario.'
        : 'Acceso directo eliminado de Enviar a sin borrar tus archivos.';
    _changed();
  }

  void dismissInterruptedImportNotice() {
    interruptedShareImport = false;
    _changed();
  }

  Future<void> refreshManagedOperations() {
    final ops = operations;
    final store = storage;
    if (ops == null || store == null || _disposed) return Future.value();
    return _refreshingOps ??= () async {
      try {
        final list = await ops.recoverable();
        final bytes = await store.occupiedBytes();
        if (_disposed) return;
        recoverableOperations = List.unmodifiable(list);
        managedBytes = bytes;
        _changed();
      } catch (_) {}
    }().whenComplete(() => _refreshingOps = null);
  }

  Future<void> discardOperation(String id) async {
    final store = storage;
    if (store == null || occupied) return;
    await store.discard(id);
    status = 'Operación pendiente descartada';
    await refreshManagedOperations();
  }

  Future<void> confirmResume(String id) async {
    final ops = operations;
    if (ops == null) return;
    final op = await ops.get(id);
    if (op == null ||
        terminalOperationStates.contains(op.state) ||
        !now().toUtc().isBefore(op.expiresAt)) {
      throw const AppFailure(
        'operation_expired',
        'La operación ya no está disponible para reanudarse.',
      );
    }
    if (!connection.isWindows && connection.paired && !connection.connected) {
      // Session is still valid; force an immediate channel reconnect instead
      // of waiting for the backoff timer or asking the user to re-pair.
      connection.retryConnection();
      final deadline = DateTime.now().add(const Duration(seconds: 4));
      while (connection.paired &&
          !connection.connected &&
          DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      if (connection.paired && !connection.connected) {
        throw const AppFailure(
          'network_unavailable',
          'Reconectando con Windows. Espera unos segundos a que vuelva la conexión e intenta reanudar de nuevo.',
        );
      }
    }
    final paired = connection.isWindows
        ? connection.host != null &&
              connection.peerName != null &&
              connection.peerConnected
        : connection.connected;
    if (!paired) {
      throw const AppFailure(
        'pairing_required',
        'Vuelve a emparejar los equipos antes de confirmar la reanudación.',
      );
    }
    final client = connection.client;
    if (client is V2Client) {
      status = 'Reanudando operación';
      _begin(op.size);
      try {
        await client.resume(op, _progress);
        status = op.direction == 'androidToWindows'
            ? 'Guardado confirmado por Windows'
            : 'Archivo verificado y guardado';
      } catch (error) {
        final failure = _mapError(error);
        status = failure.message;
        rethrow;
      } finally {
        busy = false;
        await history.reload();
        await refreshManagedOperations();
        _changed();
      }
      return;
    }
    if (connection.isWindows) {
      throw const AppFailure(
        'recovery_client_initiated',
        'El equipo Android emparejado inicia la reanudación con su credencial protegida.',
      );
    }
    throw const AppFailure(
      'recovery_unavailable',
      'La conexión actual no admite reanudación v2.',
    );
  }

  AppFailure _mapError(Object error) {
    if (error is ProtocolError && error.code == 'insufficient_storage') {
      return const AppFailure(
        'insufficient_storage',
        'El otro equipo no tiene espacio suficiente para guardar el archivo.',
      );
    }
    return AppFailure.from(error);
  }

  Future<void> send() async {
    final source = prepared;
    final chunked = preparedChunked;
    final client = connection.client;
    if ((source == null && chunked == null) || client == null || occupied) {
      throw const AppFailure(
        'not_ready',
        'Conecta con el anfitrión y elige un archivo.',
      );
    }
    status = 'Esperando aceptación del anfitrión';
    _begin(chunked?.manifest.size ?? source!.metadata.size);
    var keepForRecovery = false;
    try {
      if (chunked != null && client is V2Client && client.supportsChunks) {
        await client.sendChunked(chunked, _progress);
      } else if (source != null) {
        await client.send(source, _progress);
      } else {
        throw const AppFailure(
          'chunks_unavailable',
          'La conexión actual no admite transferencias por bloques.',
        );
      }
      status = 'Guardado confirmado por Windows';
    } catch (error) {
      final failure = _mapError(error);
      status = failure.message;
      if (chunked != null &&
          (failure.code == 'transfer_paused' ||
              error is! ProtocolError ||
              error.status >= 500)) {
        keepForRecovery = true;
      }
      if (error is ProtocolError && error.code == 'insufficient_storage') {
        throw failure;
      }
      rethrow;
    } finally {
      await source?.dispose();
      prepared = null;
      if (!keepForRecovery) {
        preparedChunked = null;
      }
      busy = false;
      await history.reload();
      await refreshManagedOperations();
      _changed();
    }
  }

  Future<void> offerDownload() async {
    final source = prepared;
    final chunked = preparedChunked;
    final host = connection.host;
    if ((source == null && chunked == null) || host == null || occupied) {
      throw const AppFailure(
        'not_ready',
        'Inicia el anfitrión y elige un archivo.',
      );
    }
    if (connection.compatibilityMode) {
      await host.offerDownload(source!);
      prepared = null;
    } else if (chunked != null && host.v2!.chunkStore != null) {
      await host.v2!.offerChunkedDownload(chunked);
      preparedChunked = null;
    } else {
      await host.v2!.offerDownload(source!);
      prepared = null;
    }
    status = 'Esperando aceptación de Android';
    await refreshManagedOperations();
    _changed();
  }

  Future<void> pauseCurrent() async {
    final client = connection.client;
    final id = client?.activeId;
    if (client is V2Client && id != null) {
      await client.pause(id);
      status = 'Pausa solicitada; podrás reanudar la transferencia.';
      await refreshManagedOperations();
      _changed();
    }
  }

  Future<void> acceptUpload() async {
    if (connection.host!.v2!.current?.state == TransferState.pending) {
      await connection.host!.v2!.decideUpload(true);
    } else {
      connection.host!.acceptCurrent();
    }
    await refreshManagedOperations();
  }

  Future<void> rejectUpload() async {
    if (connection.host!.v2!.current?.state == TransferState.pending) {
      await connection.host!.v2!.decideUpload(false);
    } else {
      connection.host!.rejectCurrent();
    }
    await refreshManagedOperations();
  }

  Future<void> checkOffer() async {
    if (connection.client == null) return;
    remoteOffer = await connection.client!.current();
    status = remoteOffer == null
        ? 'No hay ofertas pendientes'
        : 'Revisa la solicitud recibida';
    _changed();
  }

  Future<void> acceptDownload() async {
    final offer = remoteOffer;
    final client = connection.client;
    if (offer == null || client == null || occupied) return;
    status = 'Recibiendo archivo';
    _begin(offer.metadata.size);
    try {
      await client.download(offer, _progress);
      status = 'Archivo verificado y guardado';
      remoteOffer = null;
    } catch (error) {
      final failure = _mapError(error);
      status = failure.message;
      if (error is ProtocolError && error.code == 'insufficient_storage') {
        throw failure;
      }
      rethrow;
    } finally {
      busy = false;
      await history.reload();
      await refreshManagedOperations();
      _changed();
    }
  }

  Future<void> rejectDownload() async {
    final offer = remoteOffer;
    if (offer == null || connection.client == null) return;
    await connection.client!.decideDownload(offer.id, false);
    remoteOffer = null;
    status = 'Solicitud rechazada';
    _changed();
  }

  Future<void> cancelCurrent() async {
    final client = connection.client;
    final id = client?.activeId ?? remoteOffer?.id;
    if (client != null && id != null) await client.cancel(id);
    final op = connection.host?.v2?.current;
    if (op != null && op.busy) await connection.host!.v2!.cancel(op);
    status = 'Cancelación solicitada; comprueba el resultado en Historial';
    _changed();
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _disposed = true;
    connection.removeListener(_changed);
    osBridge?.dispose();
    if (!busy && prepared != null) await prepared!.dispose();
    if (!busy && preparedChunked != null) await preparedChunked!.dispose();
    if (_activeQueueId != null && queue != null) {
      await queue!.markStatus(_activeQueueId!, 'needsConfirmation');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (!_closed) {
      _closed = true;
      connection.removeListener(_changed);
      if (!busy && prepared != null) unawaited(prepared!.dispose());
      if (!busy && preparedChunked != null) {
        unawaited(preparedChunked!.dispose());
      }
      osBridge?.dispose();
      if (_activeQueueId != null && queue != null) {
        unawaited(queue!.markStatus(_activeQueueId!, 'needsConfirmation'));
      }
    }
    super.dispose();
  }
}

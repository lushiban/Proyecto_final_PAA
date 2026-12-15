import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../domain/app_failure.dart';
import '../../domain/transfer.dart';
import '../../infrastructure/file_store.dart';
import '../../infrastructure/lite_client.dart';
import '../../infrastructure/managed_storage.dart';
import '../../infrastructure/operation_store.dart';
import '../../infrastructure/secure_recovery_store.dart';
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
  PreparedFile? prepared;
  RemoteOffer? remoteOffer;
  String status = 'Selecciona un archivo para revisar antes de enviarlo';
  bool busy = false;
  bool preparing = false;
  bool _disposed = false;
  int progressBytes = 0;
  int progressTotal = 0;
  DateTime? _started;
  int _samples = 0;
  int managedBytes = 0;
  List<StoredOperation> recoverableOperations = const [];
  Future<void>? _refreshingOps;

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
    if (!_disposed) notifyListeners();
  }

  Future<void> prepare(String name, Stream<List<int>> bytes) async {
    if (occupied) {
      throw const AppFailure(
        'busy',
        'Termina la operación activa antes de elegir otro archivo.',
      );
    }
    preparing = true;
    status = 'Preparando copia privada y verificando integridad';
    _changed();
    try {
      final result = await files.prepareSource(name, bytes);
      if (_disposed) {
        await result.dispose();
        return;
      }
      await prepared?.dispose();
      if (_disposed) {
        await result.dispose();
        return;
      }
      prepared = result;
      status = 'Revisa el archivo antes de ofrecerlo al otro equipo';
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
    if (length != null && length > maximumFileBytes) {
      throw const AppFailure(
        'file_too_large',
        'El modo actual admite archivos de hasta 50 MiB.',
      );
    }
    await prepare(chosen.name, chosen.readAsByteStream());
  }

  Future<void> discard() async {
    if (occupied) return;
    final source = prepared;
    prepared = null;
    await source?.dispose();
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
    final paired = connection.isWindows
        ? connection.host != null && connection.peerName != null
        : connection.connected;
    if (!paired) {
      throw const AppFailure(
        'pairing_required',
        'Vuelve a emparejar los equipos antes de confirmar la reanudación.',
      );
    }
    if (!connection.isWindows && secrets != null) {
      final cred = await secrets!.read(id);
      if (cred == null) {
        throw const AppFailure(
          'credential_unavailable',
          'Falta la credencial protegida para reanudar esta operación.',
        );
      }
      cred.fillRange(0, cred.length, 0);
      if (op.peerFingerprint != null &&
          connection.certificateFingerprint != null &&
          op.peerFingerprint != connection.certificateFingerprint) {
        throw const AppFailure(
          'tls_identity',
          'El certificado del anfitrión cambió. Escanea un QR nuevo antes de reanudar.',
        );
      }
    }
    throw const AppFailure(
      'recovery_pending',
      'Emparejamiento y credencial verificados; la reanudación de bloques se activará en F5.',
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
    final client = connection.client;
    if (source == null || client == null || occupied) {
      throw const AppFailure(
        'not_ready',
        'Conecta con el anfitrión y elige un archivo.',
      );
    }
    status = 'Esperando aceptación del anfitrión';
    _begin(source.metadata.size);
    try {
      await client.send(source, _progress);
      status = 'Guardado confirmado por Windows';
    } catch (error) {
      final failure = _mapError(error);
      status = failure.message;
      if (error is ProtocolError && error.code == 'insufficient_storage') {
        throw failure;
      }
      rethrow;
    } finally {
      await source.dispose();
      prepared = null;
      busy = false;
      await history.reload();
      await refreshManagedOperations();
      _changed();
    }
  }

  Future<void> offerDownload() async {
    final source = prepared;
    final host = connection.host;
    if (source == null || host == null || occupied) {
      throw const AppFailure(
        'not_ready',
        'Inicia el anfitrión y elige un archivo.',
      );
    }
    if (connection.compatibilityMode) {
      await host.offerDownload(source);
    } else {
      await host.v2!.offerDownload(source);
    }
    prepared = null;
    status = 'Esperando aceptación de Android';
    await refreshManagedOperations();
    _changed();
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

  @override
  void dispose() {
    _disposed = true;
    connection.removeListener(_changed);
    if (!busy && prepared != null) unawaited(prepared!.dispose());
    super.dispose();
  }
}

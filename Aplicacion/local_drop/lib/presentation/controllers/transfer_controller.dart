import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../domain/app_failure.dart';
import '../../domain/transfer.dart';
import '../../infrastructure/file_store.dart';
import '../../infrastructure/lite_client.dart';
import '../../infrastructure/v2_client.dart';
import 'connection_controller.dart';
import 'history_controller.dart';

class TransferController extends ChangeNotifier {
  TransferController(this.connection, this.history, this.files, this.now) {
    connection.addListener(_changed);
  }
  final ConnectionController connection;
  final HistoryController history;
  final LocalFileStore files;
  final DateTime Function() now;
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
      status = AppFailure.from(error).message;
      rethrow;
    } finally {
      await source.dispose();
      prepared = null;
      busy = false;
      await history.reload();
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
    _changed();
  }

  void acceptUpload() {
    if (connection.host!.v2!.current?.state == TransferState.pending) {
      connection.host!.v2!.decideUpload(true);
    } else {
      connection.host!.acceptCurrent();
    }
  }

  void rejectUpload() {
    if (connection.host!.v2!.current?.state == TransferState.pending) {
      connection.host!.v2!.decideUpload(false);
    } else {
      connection.host!.rejectCurrent();
    }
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
      status = AppFailure.from(error).message;
      rethrow;
    } finally {
      busy = false;
      await history.reload();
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

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/transfer.dart';
import '../infrastructure/file_store.dart';
import '../infrastructure/history_store.dart';
import '../infrastructure/lite_client.dart';
import '../infrastructure/lite_host.dart';

class LocalDropController extends ChangeNotifier {
  LocalDropController();

  final isWindows = Platform.isWindows;
  late final LocalFileStore files;
  late final HistoryStore history;
  LocalSettings? settings;
  List<TransferRecord> records = [];
  List<InternetAddress> addresses = [];
  InternetAddress? selectedAddress;
  LiteHost? host;
  LiteClient? client;
  PreparedFile? prepared;
  RemoteOffer? remoteOffer;
  StreamSubscription<void>? _hostEvents;
  String? hostCertificatePath;
  String? hostKeyPath;
  List<int>? trustedCertificate;
  String? certificateFingerprint;
  bool fingerprintConfirmed = false;
  String status = 'Iniciando';
  int progressBytes = 0;
  int progressTotal = 0;
  bool busy = false;

  bool get connected => client != null;
  String? get token => host?.token;
  TransferState? get hostState => host?.coordinator.state;
  TransferMetadata? get hostMetadata => host?.coordinator.metadata;
  TransferDirection? get hostDirection => host?.coordinator.direction;

  Future<void> initialize() async {
    try {
      final root = await getApplicationSupportDirectory();
      files = LocalFileStore(
        Directory('${root.path}${Platform.pathSeparator}LocalDrop'),
      );
      await files.root.create(recursive: true);
      await files.cleanIncompleteAtStartup();
      history = HistoryStore(
        '${files.root.path}${Platform.pathSeparator}localdrop.sqlite3',
      );
      await history.initialize();
      settings = await history.settings();
      await reloadHistory();
      if (isWindows) {
        final interfaces = await NetworkInterface.list(
          type: InternetAddressType.IPv4,
          includeLoopback: false,
          includeLinkLocal: false,
        );
        addresses = interfaces.expand((i) => i.addresses).toList();
        if (addresses.isNotEmpty) selectedAddress = addresses.first;
      }
      status = 'Listo';
    } catch (error) {
      status = 'Inicio falló: ${error.runtimeType}';
    }
    notifyListeners();
  }

  Future<void> reloadHistory() async {
    records = await history.recent();
    notifyListeners();
  }

  Future<void> rename(String value) async {
    await history.setDisplayName(value);
    settings = await history.settings();
    notifyListeners();
  }

  void chooseAddress(InternetAddress address) {
    selectedAddress = address;
    notifyListeners();
  }

  String _fingerprint(List<int> pem) {
    final text = utf8.decode(pem);
    final body = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && !line.startsWith('-----'))
        .join();
    final der = base64.decode(body);
    return sha256.convert(der).toString();
  }

  Future<void> chooseHostCertificate() async {
    final chosen = await FilePicker.pickFile(
      dialogTitle: 'Certificado público PEM',
    );
    if (chosen == null) return;
    if (chosen.path == null) {
      throw StateError('El certificado necesita una ruta local');
    }
    final bytes = await chosen.readAsBytes();
    if (bytes.length > 8192) throw StateError('Certificado demasiado grande');
    hostCertificatePath = chosen.path;
    certificateFingerprint = _fingerprint(bytes);
    notifyListeners();
  }

  Future<void> chooseHostKey() async {
    final chosen = await FilePicker.pickFile(
      dialogTitle: 'Clave privada local',
    );
    if (chosen == null) return;
    if (chosen.path == null) {
      throw StateError('La clave necesita una ruta local');
    }
    hostKeyPath = chosen.path;
    notifyListeners();
  }

  Future<void> chooseTrustedCertificate() async {
    final chosen = await FilePicker.pickFile(
      dialogTitle: 'Certificado público del anfitrión',
    );
    if (chosen == null) return;
    // Android returns content URIs, so read through the picker, not File(path).
    final bytes = await chosen.readAsBytes();
    if (bytes.length > 8192) throw StateError('Certificado demasiado grande');
    trustedCertificate = bytes;
    certificateFingerprint = _fingerprint(bytes);
    fingerprintConfirmed = false;
    notifyListeners();
  }

  void confirmFingerprint(bool confirmed) {
    fingerprintConfirmed = confirmed;
    notifyListeners();
  }

  Future<void> startHost(int port) async {
    final address = selectedAddress;
    if (address == null || hostCertificatePath == null || hostKeyPath == null) {
      throw StateError('Elige IP, certificado y clave');
    }
    final service = LiteHost(files, history);
    await service.start(
      address: address,
      port: port,
      certificatePath: hostCertificatePath!,
      keyPath: hostKeyPath!,
    );
    host = service;
    _hostEvents = service.changes.listen((_) {
      notifyListeners();
      if (service.coordinator.state == TransferState.completed) {
        unawaited(reloadHistory());
      }
    });
    status = 'Anfitrión HTTPS activo';
    notifyListeners();
  }

  Future<void> stopHost() async {
    await _hostEvents?.cancel();
    await host?.stop();
    host = null;
    status = 'Anfitrión detenido';
    notifyListeners();
  }

  Future<void> connect(String ip, int port, String token) async {
    if (trustedCertificate == null || !fingerprintConfirmed) {
      throw StateError('Importa y comprueba la huella pública primero');
    }
    final connection = LiteClient(
      host: ip,
      port: port,
      trustedCertificate: trustedCertificate!,
      token: token,
      files: files,
      history: history,
    );
    try {
      await connection.checkSession();
    } catch (_) {
      connection.close();
      rethrow;
    }
    client?.close();
    client = connection;
    status = 'Sesión HTTPS verificada';
    notifyListeners();
  }

  void disconnect() {
    client?.close();
    client = null;
    remoteOffer = null;
    status = 'Desconectado';
    notifyListeners();
  }

  Future<void> pickSource() async {
    final chosen = await FilePicker.pickFile(dialogTitle: 'Elegir un archivo');
    if (chosen == null) return;
    final length = chosen.lengthSync() ?? await chosen.length();
    if (length == null || length > maximumFileBytes) {
      throw StateError('Archivo inaccesible o mayor de 50 MiB');
    }
    await prepared?.dispose();
    prepared = await files.prepareSource(
      chosen.name,
      chosen.readAsByteStream(),
    );
    status = 'Archivo preparado: ${prepared!.metadata.name}';
    notifyListeners();
  }

  Future<void> send() async {
    final source = prepared;
    final connection = client;
    if (source == null || connection == null) {
      throw StateError('Elige archivo y conecta');
    }
    busy = true;
    progressBytes = 0;
    progressTotal = source.metadata.size;
    status = 'Esperando consentimiento';
    notifyListeners();
    try {
      await connection.send(source, (bytes, total) {
        progressBytes = bytes;
        progressTotal = total;
        status = 'Enviando';
        notifyListeners();
      });
      status = 'Guardado confirmado por Windows';
      await reloadHistory();
    } catch (error) {
      status = 'Envío no confirmado: ${error.runtimeType}';
      await reloadHistory();
      rethrow;
    } finally {
      await source.dispose();
      prepared = null;
      busy = false;
      notifyListeners();
    }
  }

  Future<void> offerDownload() async {
    final source = prepared;
    if (source == null || host == null) {
      throw StateError('Elige archivo e inicia anfitrión');
    }
    await host!.offerDownload(source);
    prepared = null;
    status = 'Oferta de descarga pendiente';
    notifyListeners();
  }

  void acceptUpload() => host!.acceptCurrent();
  void rejectUpload() => host!.rejectCurrent();

  Future<void> checkOffer() async {
    final connection = client;
    if (connection == null) throw StateError('Conecta primero');
    remoteOffer = await connection.current();
    status = remoteOffer == null ? 'Sin oferta pendiente' : 'Oferta recibida';
    notifyListeners();
  }

  Future<void> acceptDownload() async {
    final offer = remoteOffer;
    final connection = client;
    if (offer == null || connection == null) throw StateError('Sin oferta');
    busy = true;
    progressBytes = 0;
    progressTotal = offer.metadata.size;
    status = 'Descargando';
    notifyListeners();
    try {
      final saved = await connection.download(offer, (bytes, total) {
        progressBytes = bytes;
        progressTotal = total;
        notifyListeners();
      });
      status = 'Guardado en ${saved.path}';
      remoteOffer = null;
      await reloadHistory();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> rejectDownload() async {
    final offer = remoteOffer;
    if (offer == null || client == null) return;
    await client!.decideDownload(offer.id, false);
    remoteOffer = null;
    status = 'Oferta rechazada';
    notifyListeners();
  }

  Future<void> cancelCurrent() async {
    final id = remoteOffer?.id ?? client?.activeId;
    if (id != null && client != null) await client!.cancel(id);
    status = 'Cancelación local; resultado remoto sin confirmar';
    notifyListeners();
  }

  Future<Uri?> export(TransferRecord record) async {
    final path = record.localPath;
    if (path == null) throw StateError('Sin archivo local');
    final source = File(path);
    if (!await source.exists()) throw StateError('Archivo ya no disponible');
    if (!FilePicker.supportsSaveFileFromStream) {
      throw StateError(
        'Exportación por stream no disponible en esta plataforma',
      );
    }
    final result = await FilePicker.saveFileFromStream(
      fileName: record.name,
      data: source.openRead().map((chunk) => Uint8List.fromList(chunk)),
    );
    status = result == null ? 'Exportación cancelada' : 'Exportado a $result';
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    unawaited(_hostEvents?.cancel());
    if (host != null) unawaited(host!.stop());
    client?.close();
    if (prepared != null) unawaited(prepared!.dispose());
    super.dispose();
  }
}

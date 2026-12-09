import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/pairing_code.dart' as pairing;
import '../domain/transfer.dart';
import '../infrastructure/file_store.dart';
import '../infrastructure/history_store.dart';
import '../infrastructure/lite_client.dart';
import '../infrastructure/lite_host.dart';
import '../infrastructure/windows_pairing.dart';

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
  Timer? _networkTimer;
  Future<void>? _networkCheck;
  String? _hostNetworkProfiles;
  Uint8List? _hostCertificate;
  DateTime? _hostCertificateExpiry;
  bool hostNetworkChanged = false;
  bool changingHost = false;
  bool connecting = false;
  bool _disposed = false;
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
  String? get token => host?.canPair == true ? host?.token : null;
  TransferState? get hostState => host?.coordinator.state;
  TransferMetadata? get hostMetadata => host?.coordinator.metadata;
  TransferDirection? get hostDirection => host?.coordinator.direction;
  bool get canShowHostQr =>
      host?.canPair == true &&
      _hostNetworkProfiles != null &&
      !hostNetworkChanged &&
      _hostCertificateExpiry?.isAfter(DateTime.now()) == true;

  Future<void> refreshAddresses() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
      includeLinkLocal: false,
    );
    if (_disposed) return;
    final previous = selectedAddress?.address;
    addresses = {
      for (final interface in interfaces)
        for (final address in interface.addresses) address.address: address,
    }.values.toList();
    selectedAddress =
        addresses.where((ip) => ip.address == previous).firstOrNull ??
        addresses.firstOrNull;
  }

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
      if (isWindows) await refreshAddresses();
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
    if (host != null || changingHost) return;
    selectedAddress = address;
    notifyListeners();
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
    final der = pairing.publicCertificateDer(bytes);
    hostCertificatePath = chosen.path;
    certificateFingerprint = pairing.certificateFingerprint(der);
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
    final der = pairing.publicCertificateDer(bytes);
    trustedCertificate = bytes;
    certificateFingerprint = pairing.certificateFingerprint(der);
    fingerprintConfirmed = false;
    notifyListeners();
  }

  void confirmFingerprint(bool confirmed) {
    fingerprintConfirmed = confirmed;
    notifyListeners();
  }

  Future<HostIdentity> _manualIdentity(InternetAddress address) async {
    final path = hostCertificatePath;
    final key = hostKeyPath;
    if (path == null || key == null) {
      throw StateError('Elige el certificado público y la clave privada');
    }
    final bytes = await File(path).readAsBytes();
    final der = pairing.publicCertificateDer(bytes);
    return (
      context: SecurityContext()
        ..useCertificateChainBytes(bytes)
        ..usePrivateKey(key),
      certificateDer: der,
      expires: await WindowsPairing.certificateExpiry(address, der),
    );
  }

  Future<void> startHost(int port, {bool manual = false}) async {
    if (changingHost || host != null || _disposed) return;
    if (settings == null) throw StateError('LocalDrop aún no está listo');
    if (port < 1 || port > 65535) throw StateError('Puerto HTTPS inválido');
    final requestedIp = selectedAddress?.address;
    changingHost = true;
    notifyListeners();
    try {
      await refreshAddresses();
      final address = selectedAddress;
      if (address == null) throw StateError('No hay una IPv4 LAN disponible');
      if (requestedIp != null && requestedIp != address.address) {
        throw StateError(
          'La IPv4 cambió. Revisa la selección e inicia de nuevo.',
        );
      }
      final profiles = await WindowsPairing.connectedProfiles();
      final HostIdentity identity;
      if (manual) {
        identity = await _manualIdentity(address);
      } else {
        try {
          identity = await WindowsPairing.autoIdentity(address);
        } catch (_) {
          throw StateError(
            'Windows no pudo preparar el certificado. Puedes usar la configuración manual.',
          );
        }
      }
      if (_disposed) return;
      final service = LiteHost(files, history);
      await service.startWithContext(
        address: address,
        port: port,
        context: identity.context,
      );
      if (_disposed) {
        await service.stop();
        return;
      }
      host = service;
      _hostNetworkProfiles = profiles;
      _hostCertificate = identity.certificateDer;
      _hostCertificateExpiry = identity.expires;
      hostNetworkChanged = false;
      certificateFingerprint = pairing.certificateFingerprint(
        identity.certificateDer,
      );
      _hostEvents = service.changes.listen((_) {
        if (_disposed || host != service) return;
        notifyListeners();
        if (service.coordinator.state == TransferState.completed) {
          unawaited(reloadHistory());
        }
      });
      status = 'Anfitrión HTTPS activo';
      _networkTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        unawaited(checkHostNetwork());
      });
      await checkHostNetwork();
    } finally {
      changingHost = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> checkHostNetwork() {
    final service = host;
    if (service == null || hostNetworkChanged || _disposed) {
      return Future.value();
    }
    return _networkCheck ??= _checkHostNetwork(service).whenComplete(() {
      _networkCheck = null;
    });
  }

  Future<void> _checkHostNetwork(LiteHost service) async {
    final String? profiles;
    try {
      await refreshAddresses();
      profiles = await WindowsPairing.connectedProfiles();
    } on SocketException {
      if (!_disposed && host == service) _invalidateHostNetwork(service);
      return;
    }
    if (_disposed || host != service) return;
    final ip = service.address?.address;
    if (!addresses.any((address) => address.address == ip) ||
        (_hostNetworkProfiles != null && profiles != _hostNetworkProfiles)) {
      _invalidateHostNetwork(service);
    } else if (!canShowHostQr || !service.canPair) {
      notifyListeners();
    }
  }

  void _invalidateHostNetwork(LiteHost service) {
    hostNetworkChanged = true;
    service.suspendPairing();
    notifyListeners();
  }

  Future<String> hostQr() async {
    final service = host;
    await checkHostNetwork();
    if (service == null || host != service || !canShowHostQr) {
      throw StateError(
        'El QR no está disponible. Revisa la red y reinicia el anfitrión o usa la conexión manual.',
      );
    }
    final tokenExpiry = service.expires!;
    final certExpiry = _hostCertificateExpiry!;
    return pairing.PairingCode.encodeSession(
      ip: service.address!.address,
      port: service.port!,
      token: service.token!,
      expires: certExpiry.isBefore(tokenExpiry) ? certExpiry : tokenExpiry,
      certificateDer: _hostCertificate!,
      now: DateTime.now(),
    );
  }

  Future<void> saveHostCertificate() async {
    final der = _hostCertificate;
    if (der == null) throw StateError('Inicia el anfitrión');
    final pem = pairing.pemCertificate(der);
    await FilePicker.saveFileFromStream(
      fileName: 'localdrop-publico.pem',
      data: Stream.value(pem),
    );
  }

  Future<void> stopHost({bool interrupt = false}) async {
    final service = host;
    if (service == null || changingHost) return;
    if (service.coordinator.busy && !interrupt) {
      throw StateError('Hay una transferencia en curso');
    }
    changingHost = true;
    service.suspendPairing();
    _networkTimer?.cancel();
    notifyListeners();
    try {
      await _hostEvents?.cancel();
      await service.stop();
      status = 'Anfitrión detenido';
    } finally {
      host = null;
      _hostCertificate = null;
      _hostCertificateExpiry = null;
      _hostNetworkProfiles = null;
      hostNetworkChanged = false;
      certificateFingerprint = null;
      changingHost = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> connect(String ip, int port, String token) async {
    if (trustedCertificate == null || !fingerprintConfirmed) {
      throw StateError('Importa y comprueba la huella pública primero');
    }
    await _connect(ip, port, token, trustedCertificate!);
  }

  Future<void> connectWithQr(pairing.PairingCode code) async {
    if (!DateTime.now().isBefore(code.expires)) {
      throw const FormatException(
        'El QR ha caducado. Escanea un código vigente.',
      );
    }
    await _connect(
      code.ip,
      code.port,
      code.token,
      pairing.pemCertificate(code.certificateDer),
      pin: code.certificateDer,
    );
  }

  Future<void> _connect(
    String ip,
    int port,
    String token,
    List<int> certificate, {
    List<int>? pin,
  }) async {
    if (connecting || client != null || _disposed) return;
    if (settings == null) throw StateError('LocalDrop aún no está listo');
    LiteClient? connection;
    connecting = true;
    notifyListeners();
    try {
      connection = LiteClient(
        host: ip,
        port: port,
        trustedCertificate: certificate,
        pinnedCertificateDer: pin,
        token: token,
        files: files,
        history: history,
      );
      await connection.checkSession();
      if (_disposed) {
        connection.close();
        return;
      }
      client = connection;
      status = 'Sesión HTTPS verificada';
    } catch (_) {
      connection?.close();
      rethrow;
    } finally {
      connecting = false;
      if (!_disposed) notifyListeners();
    }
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
    _disposed = true;
    _networkTimer?.cancel();
    unawaited(_hostEvents?.cancel());
    if (host != null) unawaited(host!.stop());
    client?.close();
    if (prepared != null) unawaited(prepared!.dispose());
    super.dispose();
  }
}

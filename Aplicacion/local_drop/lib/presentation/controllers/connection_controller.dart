import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../domain/pairing_code.dart' as pairing;
import '../../domain/transfer.dart';
import '../../infrastructure/file_store.dart';
import '../../infrastructure/discovery_service.dart';
import '../../infrastructure/history_store.dart';
import '../../infrastructure/lite_client.dart';
import '../../infrastructure/lite_host.dart';
import '../../infrastructure/v2_client.dart';
import '../../infrastructure/windows_pairing.dart';

typedef ClientFactory = LiteClient Function(
  String host,
  int port,
  List<int> certificate,
  String token,
  LocalFileStore files,
  HistoryStore history,
  List<int>? pin,
);
typedef HostFactory = LiteHost Function(
  LocalFileStore files,
  HistoryStore history,
  DateTime Function() now,
);

typedef V2ClientFactory = V2Client Function(
  String host,
  int port,
  List<int> certificate,
  String token,
  LocalFileStore files,
  HistoryStore history,
  String name,
  DateTime Function() now,
);

class ConnectionController extends ChangeNotifier {
  ConnectionController({
    required this.files,
    required this.history,
    required this.now,
    required this.clientFactory,
    required this.hostFactory,
    required this.v2ClientFactory,
    required this.onTransferChanged,
    required this.isWindows,
    required this.discovery,
    this.v1ProbeInterval = const Duration(seconds: 5),
    this.listAddresses,
  });
  final DiscoveryService discovery;
  final Duration v1ProbeInterval;
  final Future<List<InternetAddress>> Function()? listAddresses;
  final DateTime Function() now;
  final ClientFactory clientFactory;
  final HostFactory hostFactory;
  final V2ClientFactory v2ClientFactory;
  final VoidCallback onTransferChanged;

  final bool isWindows;
  final LocalFileStore files;
  final HistoryStore history;
  LocalSettings? settings;

  List<InternetAddress> addresses = [];
  InternetAddress? selectedAddress;
  LiteHost? host;
  LiteClient? client;

  StreamSubscription<void>? _hostEvents;
  StreamSubscription<void>? _clientEvents;
  Timer? _v1ProbeTimer;
  bool _probingV1 = false;
  bool _v1Connected = false;
  bool _v1SessionExpired = false;
  bool compatibilityMode = false;
  bool get peerConnected => compatibilityMode
      ? host?.canPair == true
      : (host?.v2?.sessions.current != null && host?.v2?.peerConnected == true);
  bool get canOffer =>
      compatibilityMode ? host?.canPair == true : peerConnected;
  bool get hostBusy => host?.busy == true;
  bool get hostManifestPending => host?.v2?.current?.manifestPending == true;
  int get hostBytes => host?.v2?.current?.bytes ?? host?.receivedBytes ?? 0;
  String? get peerName => host?.v2?.sessions.current?.deviceName;
  void setCompatibility(bool value) {
    if (host != null || client != null || connecting || changingHost) return;
    compatibilityMode = value;
    _emit();
  }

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

  bool get paired =>
      client != null &&
      (client is V2Client
          ? !(client as V2Client).sessionExpired
          : !_v1SessionExpired);

  bool get connected =>
      paired &&
      (client is V2Client
          ? (client as V2Client).events?.connected == true
          : _v1Connected);
  String? get token => host?.canPair == true ? host?.token : null;
  TransferState? get hostState =>
      host?.v2?.current?.state ?? host?.coordinator.state;
  TransferMetadata? get hostMetadata =>
      host?.v2?.current?.metadata ?? host?.coordinator.metadata;
  TransferDirection? get hostDirection =>
      host?.v2?.current?.direction ?? host?.coordinator.direction;
  bool get canShowHostQr =>
      host?.canPair == true &&
      _hostNetworkProfiles != null &&
      !hostNetworkChanged &&
      _hostCertificateExpiry?.isAfter(now()) == true;

  Future<void> refreshAddresses() async {
    final List<InternetAddress> found;
    if (listAddresses != null) {
      found = await listAddresses!();
    } else {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      );
      found = [
        for (final interface in interfaces)
          for (final address in interface.addresses) address,
      ];
    }
    if (_disposed) return;
    final previous = selectedAddress?.address;
    addresses = {for (final address in found) address.address: address}.values
        .toList();
    selectedAddress =
        addresses.where((ip) => ip.address == previous).firstOrNull ??
        addresses.firstOrNull;
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> initialize() async {
    discovery.addListener(_emit);
    settings = await history.settings();
    if (isWindows) await refreshAddresses();
    status = 'Listo para conectar';
    if (!_disposed) _emit();
    unawaited(discovery.start());
  }

  void selectDiscovered(DiscoveredHost device) {
    if (paired || connecting) return;
    if (client != null) {
      disconnect();
    }
    trustedCertificate = null;
    certificateFingerprint = null;
    fingerprintConfirmed = false;
    status =
        'Verifica ${device.name} con su QR o importa su certificado público.';
    _emit();
  }

  Future<void> rename(String value) async {
    await history.setDisplayName(value);
    settings = await history.settings();
    _emit();
  }

  void chooseAddress(InternetAddress address) {
    if (host != null || changingHost) return;
    selectedAddress = address;
    _emit();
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
    _emit();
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
    _emit();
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
    _emit();
  }

  void confirmFingerprint(bool confirmed) {
    fingerprintConfirmed = confirmed;
    _emit();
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
    _emit();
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
      final service = hostFactory(files, history, now);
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
      service.v2?.hostFingerprint = certificateFingerprint;
      _hostEvents = service.changes.listen((_) {
        if (_disposed || host != service) return;
        _emit();
        if (hostState == TransferState.completed ||
            hostState == TransferState.unconfirmed) {
          onTransferChanged();
        }
      });
      status = 'Anfitrión HTTPS activo';
      _networkTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        unawaited(checkHostNetwork());
      });
      await checkHostNetwork();
      if (!_disposed &&
          host == service &&
          !hostNetworkChanged &&
          !compatibilityMode) {
        await discovery.publish(
          ip: address.address,
          port: service.port!,
          name: settings!.displayName,
        );
        if (_disposed || hostNetworkChanged || host != service) {
          await discovery.withdraw();
        }
      }
    } finally {
      changingHost = false;
      if (!_disposed) _emit();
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
      _emit();
    }
  }

  void _invalidateHostNetwork(LiteHost service) {
    hostNetworkChanged = true;
    service.suspendPairing();
    unawaited(discovery.withdraw());
    _emit();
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
      now: now(),
      version: compatibilityMode ? 1 : 2,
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
    if (service.busy && !interrupt) {
      throw StateError('Hay una transferencia en curso');
    }
    changingHost = true;
    service.suspendPairing();
    _networkTimer?.cancel();
    _emit();
    try {
      await _hostEvents?.cancel();
      await discovery.withdraw();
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
      if (!_disposed) _emit();
    }
  }

  Future<void> connect(String ip, int port, String token) async {
    if (trustedCertificate == null || !fingerprintConfirmed) {
      throw StateError('Importa y comprueba la huella pública primero');
    }
    await _connect(ip, port, token, trustedCertificate!);
  }

  Future<void> connectWithQr(pairing.PairingCode code) async {
    if (!now().isBefore(code.expires)) {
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
      useV2: code.version == 2,
    );
  }

  Future<void> _connect(
    String ip,
    int port,
    String token,
    List<int> certificate, {
    List<int>? pin,
    bool? useV2,
  }) async {
    if (connecting || _disposed) return;
    if (client != null) {
      if (paired) return;
      disconnect();
    }
    if (settings == null) throw StateError('LocalDrop aún no está listo');
    LiteClient? connection;
    connecting = true;
    _emit();
    try {
      await discovery.ensurePermission();
      if (_disposed) return;
      connection = (useV2 ?? !compatibilityMode)
          ? v2ClientFactory(
              ip,
              port,
              certificate,
              token,
              files,
              history,
              settings!.displayName,
              now,
            )
          : clientFactory(ip, port, certificate, token, files, history, pin);
      await connection.checkSession();
      if (_disposed) {
        connection.close();
        return;
      }
      client = connection;
      compatibilityMode = connection is! V2Client;
      _v1SessionExpired = false;
      if (connection is V2Client) {
        _v1Connected = false;
        final eventConnection = connection;
        var historyRevision = connection.historyRevision;
        _clientEvents = eventConnection.changes.listen((_) {
          if (_disposed || client != eventConnection) return;
          status = _v2Status(eventConnection);
          _emit();
          if (historyRevision != eventConnection.historyRevision) {
            historyRevision = eventConnection.historyRevision;
            onTransferChanged();
          }
        });
        status = _v2Status(eventConnection);
      } else {
        _v1Connected = true;
        status = 'Conectado en modo compatible';
        _startV1Probe(connection);
      }
    } catch (_) {
      connection?.close();
      rethrow;
    } finally {
      connecting = false;
      if (!_disposed) _emit();
    }
  }

  String _v2Status(V2Client eventConnection) {
    if (eventConnection.sessionExpired) {
      return 'La sesión caducó o el anfitrión se reinició. Desconecta y vuelve a emparejar.';
    }
    if (eventConnection.events?.connected == true) {
      return 'Conectado en línea · solicitudes automáticas';
    }
    return 'Vinculado · sin conexión con el anfitrión (reintentando...)';
  }

  void _startV1Probe(LiteClient connection) {
    _v1ProbeTimer?.cancel();
    _v1ProbeTimer = Timer.periodic(v1ProbeInterval, (_) {
      if (_disposed ||
          client != connection ||
          _probingV1 ||
          _v1SessionExpired) {
        return;
      }
      _probingV1 = true;
      unawaited(
        connection
            .checkSession()
            .timeout(const Duration(seconds: 4))
            .then((_) {
              if (_disposed || client != connection) return;
              if (!_v1Connected) {
                _v1Connected = true;
                status = 'Conectado en modo compatible';
                _emit();
              }
            })
            .catchError((Object error) {
              if (_disposed || client != connection) return;
              final unauthorized =
                  error is StateError && error.message.contains('(401)');
              if (unauthorized) {
                _v1SessionExpired = true;
                _v1Connected = false;
                _v1ProbeTimer?.cancel();
                status = 'La sesión caducó o el anfitrión se reinició. Desconecta y vuelve a emparejar.';
                _emit();
              } else if (_v1Connected) {
                _v1Connected = false;
                status = 'Vinculado · sin conexión con el anfitrión (reintentando...)';
                _emit();
              }
            })
            .whenComplete(() => _probingV1 = false),
      );
    });
  }

  void disconnect() {
    _v1ProbeTimer?.cancel();
    _v1ProbeTimer = null;
    _v1Connected = false;
    _v1SessionExpired = false;
    unawaited(_clientEvents?.cancel());
    client?.close();
    client = null;

    status = 'Desconectado';
    _emit();
  }

  @override
  void dispose() {
    _disposed = true;
    discovery.removeListener(_emit);
    unawaited(discovery.withdraw());
    discovery.dispose();
    _networkTimer?.cancel();
    _v1ProbeTimer?.cancel();
    unawaited(_hostEvents?.cancel());
    unawaited(_clientEvents?.cancel());
    if (host != null) unawaited(host!.stop());
    client?.close();

    super.dispose();
  }
}

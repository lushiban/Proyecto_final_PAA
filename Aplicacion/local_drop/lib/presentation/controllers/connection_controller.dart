import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../domain/app_failure.dart';
import '../../domain/pairing_code.dart' as pairing;
import '../../domain/transfer.dart';
import '../../infrastructure/connection_diagnostics.dart';
import '../../infrastructure/file_store.dart';
import '../../infrastructure/discovery_service.dart';
import '../../infrastructure/history_store.dart';
import '../../infrastructure/lite_client.dart';
import '../../infrastructure/lite_host.dart';
import '../../infrastructure/trusted_device_store.dart';
import '../../infrastructure/v2_client.dart';
import '../../infrastructure/v2_host.dart';
import '../../infrastructure/windows_pairing.dart';
import '../../protocol/v2/protocol_error.dart';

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
    this.trustedStore,
    this.v1ProbeInterval = const Duration(seconds: 5),
    this.v1ProbeTimeout = const Duration(seconds: 4),
    this.listAddresses,
  });
  final DiscoveryService discovery;
  final TrustedDeviceStore? trustedStore;
  final Duration v1ProbeInterval;
  final Duration v1ProbeTimeout;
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
  Map<String, String> addressNames = {};
  InternetAddress? selectedAddress;
  String? get selectedAddressLabel {
    final address = selectedAddress;
    if (address == null) return null;
    final name = addressNames[address.address];
    return name == null || name.isEmpty
        ? address.address
        : '${address.address} ($name)';
  }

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
  List<TrustedDevice> trustedDevices = [];
  List<TrustedHost> trustedHosts = [];
  InteractivePairingHandle? pendingClientPairing;
  LiteClient? _pendingConnection;
  VoidCallback? _cancelPendingProbe;
  int _connectOpId = 0;
  bool _cancellingClientPairing = false;
  PendingPairRequest? get pendingPairRequest => host?.v2?.pendingPairRequest;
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

  static int _interfaceScore(String name, InternetAddress address) {
    final raw = address.rawAddress;
    final b0 = raw[0];
    final b1 = raw[1];
    final b2 = raw[2];
    final lower = name.toLowerCase();
    final isRfc1918 =
        (b0 == 192 && b1 == 168) ||
        b0 == 10 ||
        (b0 == 172 && b1 >= 16 && b1 <= 31);
    final isCgnat = b0 == 100 && b1 >= 64 && b1 <= 127;
    final isVirtualBoxDefault = b0 == 192 && b1 == 168 && b2 == 56;
    const virtualKeywords = [
      'vethernet',
      'wsl',
      'hyper-v',
      'virtualbox',
      'vmware',
      'docker',
      'tailscale',
      'zerotier',
      'wireguard',
      'tap',
      'tun',
      'bluetooth',
      'loopback',
      'vpn',
    ];
    final isVirtual =
        isVirtualBoxDefault || isCgnat || virtualKeywords.any(lower.contains);
    var score = 0;
    if (isRfc1918) score += 100;
    if (!isVirtual) score += 200;
    if (lower.contains('wi-fi') ||
        lower.contains('wifi') ||
        lower.contains('wlan')) {
      score += 40;
    } else if (lower.contains('ethernet')) {
      score += 30;
    }
    return score;
  }

  static List<({String name, InternetAddress address})> prioritizeInterfaces(
    List<({String name, InternetAddress address})> entries,
  ) {
    final indexed = entries.indexed.toList();
    indexed.sort((a, b) {
      final scoreDiff = _interfaceScore(
        b.$2.name,
        b.$2.address,
      ).compareTo(_interfaceScore(a.$2.name, a.$2.address));
      return scoreDiff != 0 ? scoreDiff : a.$1.compareTo(b.$1);
    });
    return indexed.map((entry) => entry.$2).toList();
  }

  Future<void> refreshAddresses() async {
    final List<({String name, InternetAddress address})> found;
    if (listAddresses != null) {
      found = [
        for (final address in await listAddresses!())
          (name: '', address: address),
      ];
    } else {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      );
      found = prioritizeInterfaces([
        for (final interface in interfaces)
          for (final address in interface.addresses)
            (name: interface.name, address: address),
      ]);
    }
    if (_disposed) return;
    final previous = selectedAddress?.address;
    final unique = <String, ({String name, InternetAddress address})>{};
    for (final entry in found) {
      unique.putIfAbsent(entry.address.address, () => entry);
    }
    addresses = unique.values.map((entry) => entry.address).toList();
    addressNames = {
      for (final entry in unique.values)
        if (entry.name.isNotEmpty) entry.address.address: entry.name,
    };
    selectedAddress =
        addresses.where((ip) => ip.address == previous).firstOrNull ??
        addresses.firstOrNull;
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void _onDiscoveryChanged() {
    if (_disposed) return;
    _emit();
    if (!isWindows &&
        paired &&
        !connected &&
        (discovery.status == DiscoveryStatus.available ||
            discovery.status == DiscoveryStatus.searching)) {
      retryConnection();
    }
  }

  Future<void> refreshTrustedPeers() async {
    final store = trustedStore;
    if (store == null || _disposed) return;
    if (isWindows) {
      trustedDevices = await store.listTrustedDevices();
    } else {
      trustedHosts = await store.listTrustedHosts();
    }
    _emit();
  }

  Future<void> initialize() async {
    discovery.addListener(_onDiscoveryChanged);
    settings = await history.settings();
    if (isWindows) await refreshAddresses();
    await refreshTrustedPeers();
    status = 'Listo para conectar';
    if (!_disposed) _emit();
    unawaited(discovery.start());
  }

  TrustedHost? matchedTrustedHost(DiscoveredHost device) {
    for (final item in trustedHosts) {
      if (item.lastIp == device.ip && item.lastPort == device.port) {
        return item;
      }
    }
    final lower = device.name.toLowerCase();
    for (final item in trustedHosts) {
      if (item.hostName.toLowerCase() == lower) {
        return item;
      }
    }
    return null;
  }

  Future<void> connectToDiscovered(DiscoveredHost device) async {
    if (paired || connecting || pendingClientPairing != null || _disposed) {
      return;
    }
    if (compatibilityMode) {
      selectDiscovered(device);
      return;
    }
    final matched = matchedTrustedHost(device);
    if (matched != null) {
      try {
        await connectTrustedHost(
          matched,
          overrideIp: device.ip,
          overridePort: device.port,
          overrideName: device.name,
        );
        return;
      } on ProtocolError catch (error) {
        if (error.status != 401) rethrow;
        // Host revoked this phone; drop local trust entry and start fresh SAS verification.
        await trustedStore?.removeTrustedHost(matched.hostFingerprint);
        await refreshTrustedPeers();
      }
    }
    await startInteractivePairing(
      device.ip,
      device.port,
      fallbackName: device.name,
    );
  }

  Future<void> startInteractivePairing(
    String ip,
    int port, {
    String? fallbackName,
  }) async {
    if (connecting || pendingClientPairing != null || _disposed) return;
    if (client != null) {
      if (paired) return;
      disconnect();
    }
    if (settings == null) throw StateError('LocalDrop aún no está listo');
    final opId = ++_connectOpId;
    InteractivePairingHandle? handle;
    V2Client? connection;
    _cancellingClientPairing = false;
    connecting = true;
    status = 'Conectando con ${fallbackName ?? ip}...';
    _emit();
    try {
      await discovery.ensurePermission();
      if (_disposed || _connectOpId != opId) return;
      handle = await V2Client.startInteractivePairing(
        host: ip,
        port: port,
        deviceName: settings!.displayName,
        clock: now,
        registerCancel: (cancel) {
          if (_connectOpId == opId) {
            _cancelPendingProbe = cancel;
          } else {
            cancel();
          }
        },
      );
      _cancelPendingProbe = null;
      if (_disposed || _connectOpId != opId) {
        unawaited(handle.cancel());
        return;
      }
      pendingClientPairing = handle;
      connecting = false;
      status =
          'Confirma el código ${handle.verificationCode} en ${handle.hostName}';
      _emit();
      final result = await handle.waitForApproval();
      try {
        if (_disposed || _connectOpId != opId) return;
        pendingClientPairing = null;
        connecting = true;
        status = 'Identidad verificada · conectando...';
        _emit();
        final store = trustedStore;
        if (store != null &&
            result.deviceId != null &&
            result.deviceToken != null) {
          await store.saveTrustedHost(
            certificateDer: result.certificateDer,
            deviceId: result.deviceId!,
            deviceToken: result.deviceToken!,
            hostName: result.hostName,
            ip: result.host,
            port: result.port,
            now: now(),
          );
          await refreshTrustedPeers();
        }
        if (_disposed || _connectOpId != opId) return;
        connection = v2ClientFactory(
          result.host,
          result.port,
          pairing.pemCertificate(result.certificateDer),
          'v2-preauthenticated-session',
          files,
          history,
          settings!.displayName,
          now,
        );
        _pendingConnection = connection;
        try {
          await connection.attachPreauthenticatedSession(
            sessionId: result.sessionId,
            sessionToken: result.sessionToken,
            capabilities: result.capabilities,
          );
          if (_disposed || _connectOpId != opId) {
            connection.close();
            return;
          }
          _pendingConnection = null;
          _attachClient(connection);
        } catch (_) {
          if (_pendingConnection == connection) _pendingConnection = null;
          connection.close();
          rethrow;
        }
      } finally {
        result.clearSecrets();
      }
    } catch (error) {
      if (_connectOpId != opId || _cancellingClientPairing) {
        status = 'Verificación cancelada';
        return;
      }
      if (error is AppFailure && error.code == 'pair_cancelled') {
        status = 'Verificación cancelada';
        return;
      }
      status = AppFailure.from(error).message;
      rethrow;
    } finally {
      if (_connectOpId == opId) _cancelPendingProbe = null;
      if (_pendingConnection == connection) _pendingConnection = null;
      if (pendingClientPairing == handle) {
        pendingClientPairing = null;
      }
      if (_connectOpId == opId) {
        _cancellingClientPairing = false;
        connecting = false;
      }
      if (!_disposed) _emit();
    }
  }

  Future<void> cancelInteractivePairing() async {
    final handle = pendingClientPairing;
    if (handle == null) return;
    _connectOpId++;
    _cancellingClientPairing = true;
    pendingClientPairing = null;
    connecting = false;
    status = 'Verificación cancelada';
    _emit();
    await handle.cancel();
  }

  Future<void> cancelConnection() async {
    _connectOpId++;
    final cancelProbe = _cancelPendingProbe;
    _cancelPendingProbe = null;
    final pendingHandle = pendingClientPairing;
    pendingClientPairing = null;
    _cancellingClientPairing = true;
    final pendingConn = _pendingConnection;
    _pendingConnection = null;
    connecting = false;
    status = 'Conexión cancelada';
    _emit();
    cancelProbe?.call();
    pendingConn?.close();
    if (pendingHandle != null) {
      await pendingHandle.cancel();
    }
  }

  Future<void> connectTrustedHost(
    TrustedHost hostEntry, {
    String? overrideIp,
    int? overridePort,
    String? overrideName,
  }) async {
    if (connecting || pendingClientPairing != null || _disposed) return;
    if (client != null) {
      if (paired) return;
      disconnect();
    }
    if (settings == null || trustedStore == null) {
      throw const AppFailure('not_ready', 'LocalDrop aún no está listo.');
    }
    final tokenBytes = await trustedStore!.readDeviceToken(hostEntry.deviceId);
    if (tokenBytes == null) {
      await trustedStore!.removeTrustedHost(hostEntry.hostFingerprint);
      await refreshTrustedPeers();
      throw AppFailure(
        'credential_unavailable',
        'No se encontró la credencial protegida para ${hostEntry.hostName}. Toca el dispositivo para verificarlo de nuevo.',
      );
    }
    final opId = ++_connectOpId;
    final targetIp = overrideIp ?? hostEntry.lastIp;
    final targetPort = overridePort ?? hostEntry.lastPort;
    V2Client? connection;
    connecting = true;
    status = 'Conectando con ${overrideName ?? hostEntry.hostName}...';
    _emit();
    try {
      await discovery.ensurePermission();
      if (_disposed || _connectOpId != opId) return;
      connection = v2ClientFactory(
        targetIp,
        targetPort,
        pairing.pemCertificate(hostEntry.certificateDer),
        'v2-trusted-handshake',
        files,
        history,
        settings!.displayName,
        now,
      );
      _pendingConnection = connection;
      final remoteName = await connection.authenticateTrusted(
        deviceId: hostEntry.deviceId,
        deviceToken: tokenBytes,
      );
      if (_disposed || _connectOpId != opId) {
        connection.close();
        return;
      }
      await trustedStore!.updateHostEndpoint(
        hostFingerprint: hostEntry.hostFingerprint,
        ip: targetIp,
        port: targetPort,
        hostName: remoteName ?? overrideName,
        now: now(),
      );
      await refreshTrustedPeers();
      if (_disposed || _connectOpId != opId) {
        connection.close();
        return;
      }
      _pendingConnection = null;
      _attachClient(connection);
    } catch (error) {
      if (_pendingConnection == connection) _pendingConnection = null;
      connection?.close();
      if (_connectOpId != opId) {
        return;
      }
      status = AppFailure.from(error).message;
      rethrow;
    } finally {
      tokenBytes.fillRange(0, tokenBytes.length, 0);
      if (_pendingConnection == connection) _pendingConnection = null;
      if (_connectOpId == opId) {
        connecting = false;
      }
      if (!_disposed) _emit();
    }
  }

  Future<void> decidePairRequest(bool approve) async {
    final v2 = host?.v2;
    if (v2 == null || _disposed) return;
    await v2.decidePairRequest(approve);
    await refreshTrustedPeers();
    _emit();
  }

  Future<void> forgetTrustedDevice(
    String deviceId, {
    bool interrupt = false,
  }) async {
    if (_disposed) return;
    final activeForDevice =
        host?.v2?.sessions.current?.trustedDeviceId == deviceId;
    if (activeForDevice && hostBusy && !interrupt) {
      throw const AppFailure(
        'host_busy',
        'Hay una transferencia en curso con este dispositivo. Confirma si deseas interrumpirla antes de olvidarlo.',
      );
    }
    if (host?.v2 != null) {
      await host!.v2!.revokeTrustedDevice(deviceId);
    } else {
      await trustedStore?.removeTrustedDevice(deviceId);
    }
    await refreshTrustedPeers();
    _emit();
  }

  Future<void> forgetTrustedHost(String hostFingerprint) async {
    if (_disposed) return;
    final active = client;
    if (active is V2Client && active.peerFingerprint == hostFingerprint) {
      disconnect();
    }
    await trustedStore?.removeTrustedHost(hostFingerprint);
    await refreshTrustedPeers();
    _emit();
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
    if (settings == null) {
      throw const AppFailure('not_ready', 'LocalDrop aún no está listo.');
    }
    if (port < 1 || port > 65535) {
      throw const AppFailure(
        'invalid_port',
        'El puerto HTTPS debe ser un número entre 1 y 65535.',
      );
    }
    final requestedIp = selectedAddress?.address;
    changingHost = true;
    _emit();
    try {
      await refreshAddresses();
      final address = selectedAddress;
      if (address == null) {
        throw const AppFailure(
          'no_lan_ip',
          'No hay una dirección IPv4 de red local disponible. Conecta tu PC a Wi-Fi o Ethernet.',
        );
      }
      if (requestedIp != null && requestedIp != address.address) {
        throw const AppFailure(
          'ip_changed',
          'La dirección IPv4 cambió. Revisa la selección e inicia de nuevo.',
        );
      }
      final profiles = await WindowsPairing.connectedProfiles(address: address);
      final HostIdentity identity;
      if (manual) {
        identity = await _manualIdentity(address);
      } else {
        try {
          identity = await WindowsPairing.autoIdentity(address);
        } catch (_) {
          throw const AppFailure(
            'cert_prepare_failed',
            'Windows no pudo preparar el certificado automático. Puedes usar la identidad PEM manual.',
          );
        }
      }
      if (_disposed) return;
      final fingerprint = pairing.certificateFingerprint(
        identity.certificateDer,
      );
      final service = hostFactory(files, history, now);
      await service.startWithContext(
        address: address,
        port: port,
        context: identity.context,
        hostFingerprint: fingerprint,
        hostCertificateDer: identity.certificateDer,
        hostDisplayName: () => settings?.displayName ?? 'LocalDrop',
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
      certificateFingerprint = fingerprint;
      service.v2?.hostFingerprint = fingerprint;
      var lastSeenSessionId = service.v2?.sessions.current?.id;
      _hostEvents = service.changes.listen((_) {
        if (_disposed || host != service) return;
        final currentSessionId = service.v2?.sessions.current?.id;
        if (currentSessionId != lastSeenSessionId) {
          lastSeenSessionId = currentSessionId;
          unawaited(refreshTrustedPeers());
        }
        _emit();
        if (hostState == TransferState.completed ||
            hostState == TransferState.unconfirmed) {
          onTransferChanged();
        }
      });
      status = 'Anfitrión HTTPS activo';
      ConnectionDiagnostics.shared.record(
        component: 'ConnectionController',
        operation: 'start_host',
        code: 'ok',
        fromState: 'stopped',
        toState: 'host_active',
        detail: 'port=${service.port}',
      );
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
      profiles = await WindowsPairing.connectedProfiles(
        address: service.address,
      );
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
      throw const AppFailure(
        'qr_unavailable',
        'El QR no está disponible. Genera un nuevo emparejamiento, revisa la red o reinicia el anfitrión.',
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

  Future<void> resetPairing({bool interrupt = false}) async {
    final service = host;
    if (service == null || changingHost || _disposed) return;
    if (hostNetworkChanged) {
      throw const AppFailure(
        'network_changed',
        'La red del anfitrión cambió. Detén e inicia el anfitrión para actualizar su dirección.',
      );
    }
    changingHost = true;
    _emit();
    try {
      await service.resetPairing(interrupt: interrupt);
      status = 'Anfitrión HTTPS activo · listo para nuevo emparejamiento';
    } finally {
      changingHost = false;
      if (!_disposed) _emit();
    }
  }

  Future<void> stopHost({bool interrupt = false}) async {
    final service = host;
    if (service == null || changingHost) return;
    if (service.busy && !interrupt) {
      throw const AppFailure(
        'host_busy',
        'Hay una transferencia en curso. Confirma si deseas interrumpirla antes de detener el anfitrión.',
      );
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
      throw const AppFailure(
        'fingerprint_required',
        'Importa el certificado público y confirma su huella antes de conectar.',
      );
    }
    await _connect(ip, port, token, trustedCertificate!);
  }

  Future<void> connectWithQr(pairing.PairingCode code) async {
    if (!now().isBefore(code.expires)) {
      throw const AppFailure(
        'qr_expired',
        'El código QR ha caducado. Genera y escanea un QR vigente en Windows.',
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
    final opId = ++_connectOpId;
    LiteClient? connection;
    connecting = true;
    status = 'Conectando con $ip...';
    _emit();
    try {
      await discovery.ensurePermission();
      if (_disposed || _connectOpId != opId) return;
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
      _pendingConnection = connection;
      if (connection is V2Client) {
        await connection.checkSession(remember: trustedStore != null);
      } else {
        await connection.checkSession();
      }
      if (_disposed || _connectOpId != opId) {
        connection.close();
        return;
      }
      if (connection is V2Client && trustedStore != null) {
        final trust = connection.consumePairedTrust();
        if (trust != null) {
          try {
            final certDer = pin ?? pairing.publicCertificateDer(certificate);
            await trustedStore!.saveTrustedHost(
              certificateDer: Uint8List.fromList(certDer),
              deviceId: trust.deviceId,
              deviceToken: trust.deviceToken,
              hostName: trust.hostName,
              ip: ip,
              port: port,
              now: now(),
            );
            await refreshTrustedPeers();
          } catch (error) {
            // Keep the active QR-verified session even if secure storage is unavailable.
            ConnectionDiagnostics.shared.record(
              component: 'ConnectionController',
              operation: 'save_trusted_host',
              code: AppFailure.from(error).code,
            );
          } finally {
            trust.deviceToken.fillRange(0, trust.deviceToken.length, 0);
          }
        }
      }
      if (_disposed || _connectOpId != opId) {
        connection.close();
        return;
      }
      _pendingConnection = null;
      _attachClient(connection);
    } catch (error) {
      if (_pendingConnection == connection) _pendingConnection = null;
      connection?.close();
      if (_connectOpId != opId) return;
      status = AppFailure.from(error).message;
      rethrow;
    } finally {
      if (_connectOpId == opId) _cancelPendingProbe = null;
      if (_pendingConnection == connection) _pendingConnection = null;
      if (_connectOpId == opId) {
        connecting = false;
      }
      if (!_disposed) _emit();
    }
  }

  void _attachClient(LiteClient connection) {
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
  }

  String _v2Status(V2Client eventConnection) {
    if (eventConnection.sessionExpired) {
      return 'La sesión caducó o el anfitrión se reinició. Desconecta y vuelve a emparejar.';
    }
    if (eventConnection.events?.connected == true) {
      return 'Conectado en línea · solicitudes automáticas';
    }
    if (eventConnection.initialChannelFailed) {
      final code = eventConnection.lastConnectionFailure?.code ?? 'unavailable';
      return 'Sesión creada, pero falló el canal de eventos ($code). Reintentando...';
    }
    return 'Vinculado · sin conexión con el anfitrión (reintentando...)';
  }

  void retryConnection() {
    final current = client;
    if (_disposed || current == null || !paired) return;
    if (current is V2Client) {
      current.events?.poke();
    } else if (!_probingV1 && !_v1SessionExpired) {
      _runV1ProbeOnce(current);
    }
  }

  /// Called when the Flutter app returns to foreground (AppLifecycleState.resumed).
  void onAppResumed() {
    if (_disposed) return;
    ConnectionDiagnostics.shared.record(
      component: 'ConnectionController',
      operation: 'app_resumed',
      code: 'ok',
      fromState: isWindows
          ? (host != null ? 'host_active' : 'host_idle')
          : (paired ? (connected ? 'online' : 'offline') : 'unpaired'),
    );
    if (isWindows) {
      if (host != null) unawaited(checkHostNetwork());
      return;
    }
    if (paired) {
      retryConnection();
    } else if (discovery.platform == DiscoveryPlatform.android &&
        discovery.status != DiscoveryStatus.searching) {
      unawaited(discovery.start());
    }
  }

  void _startV1Probe(LiteClient connection) {
    _v1ProbeTimer?.cancel();
    _v1ProbeTimer = Timer.periodic(v1ProbeInterval, (_) {
      _runV1ProbeOnce(connection);
    });
  }

  void _runV1ProbeOnce(LiteClient connection) {
    if (_disposed || client != connection || _probingV1 || _v1SessionExpired) {
      return;
    }
    _probingV1 = true;
    unawaited(
      connection
          .checkSession()
          .timeout(v1ProbeTimeout)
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
              status =
                  'Vinculado · sin conexión con el anfitrión (reintentando...)';
              _emit();
            }
          })
          .whenComplete(() => _probingV1 = false),
    );
  }

  void disconnect() {
    _connectOpId++;
    connecting = false;
    _cancelPendingProbe?.call();
    _cancelPendingProbe = null;
    _pendingConnection?.close();
    _pendingConnection = null;
    final pendingHandle = pendingClientPairing;
    pendingClientPairing = null;
    if (pendingHandle != null) unawaited(pendingHandle.cancel());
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

  Future<void> close() async {
    _disposed = true;
    _connectOpId++;
    discovery.removeListener(_onDiscoveryChanged);
    _pendingConnection?.close();
    _pendingConnection = null;
    pendingClientPairing?.close();
    pendingClientPairing = null;
    _networkTimer?.cancel();
    _v1ProbeTimer?.cancel();
    await _hostEvents?.cancel();
    await _clientEvents?.cancel();
    final activeHost = host;
    host = null;
    if (activeHost != null) {
      await activeHost.stop();
    }
    await discovery.withdraw();
    await discovery.stop();
    client?.close();
    client = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _connectOpId++;
    discovery.removeListener(_onDiscoveryChanged);
    _pendingConnection?.close();
    _pendingConnection = null;
    pendingClientPairing?.close();
    pendingClientPairing = null;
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
